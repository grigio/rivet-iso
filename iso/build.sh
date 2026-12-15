#!/usr/bin/env bash
# Build a minimal CachyOS-based live ISO that boots straight into the Rivet
# desktop: Softcore + Rivet Shell + the essential Rivet applications.
#
# The applications come from Rivet's signed pacman repository. Softcore and
# Rivet Greeter have no Arch package upstream yet, so they are turned into
# regular pacman packages from their release tarballs (plain .tar.gz — never
# AppImages or Flatpaks) and served from a local repository. Rivet Manager is
# deliberately not installed: keep the image simple.
#
# Run as a normal user (makepkg refuses to run as root); only mkarchiso and the
# keyring setup are invoked through sudo. Nothing is installed on the host.
set -euo pipefail

ISO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$(cd -- "$ISO_DIR/.." && pwd)"
SOURCE_PROFILE="$ISO_DIR/profile"
REPO_DIR="${ISO_REPO_DIR:-$ISO_DIR/local-repo}"
OUT_DIR="${ISO_OUT_DIR:-$ISO_DIR/out}"
WORK_DIR="${ISO_WORK_DIR:-/tmp/opencode/rivet-iso-work}"
# Work on a copy: generated pacman.conf / mirrorlists never touch the source.
PROFILE="$WORK_DIR/profile"

RIVET_REPO_URL="${RIVET_REPO_URL:-https://github.com/rivetsoft/apps/releases/download/arch}"
RIVET_KEY_URL="${RIVET_KEY_URL:-https://rivetsoft.org/rivet.asc}"
RIVET_FINGERPRINT="${RIVET_FINGERPRINT:-9D6850C37B9F5792F8B95E9FE72BA066C6912598}"

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
SUDO=(); (( EUID == 0 )) || SUDO=(sudo)

for tool in makepkg repo-add mkarchiso limine curl tar; do
  command -v "$tool" >/dev/null || { echo "$tool not found" >&2; exit 1; }
done

mkdir -p "$REPO_DIR" "$OUT_DIR"
# mkarchiso uses _run_once markers in the work dir; reuse would silently skip
# changed profile files. This directory is build-only scratch space.
"${SUDO[@]}" rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"
cp -a "$SOURCE_PROFILE" "$PROFILE"
rm -f "$OUT_DIR"/*.iso

# ---------------------------------------------------------------------------
# 1. Fetch the Rivet signing key. A copy goes into the live image; another
#    copy is imported into a private keyring used only while building, so the
#    host's keyring is never modified.
# ---------------------------------------------------------------------------
log "Fetching Rivet's signing key"
curl -fsSL -o "$PROFILE/airootfs/root/rivet.asc" "$RIVET_KEY_URL"
"${SUDO[@]}" mkdir -p "$WORK_DIR/gnupg"
"${SUDO[@]}" pacman-key --gpgdir "$WORK_DIR/gnupg" --init >/dev/null
"${SUDO[@]}" pacman-key --gpgdir "$WORK_DIR/gnupg" --populate archlinux cachyos >/dev/null
"${SUDO[@]}" pacman-key --gpgdir "$WORK_DIR/gnupg" --add "$PROFILE/airootfs/root/rivet.asc" >/dev/null
"${SUDO[@]}" pacman-key --gpgdir "$WORK_DIR/gnupg" --lsign-key "$RIVET_FINGERPRINT" >/dev/null

# ---------------------------------------------------------------------------
# 2. Build softcore and rivet-greeter into the local repository.
# ---------------------------------------------------------------------------
for pkg in softcore rivet-greeter; do
  if compgen -G "$REPO_DIR/$pkg-*.pkg.tar.zst" >/dev/null 2>&1; then
    log "Rebuilding $pkg from packages/$pkg"
  fi
  (
    cd "$SRC_DIR/packages/$pkg"
    # Runtime deps are installed into the image by pacstrap, not on the build
    # host (which need not have a desktop stack installed).
    PKGDEST="$REPO_DIR" makepkg --noconfirm --force --needed --nodeps
  )
done

# ---------------------------------------------------------------------------
# 3. Generate pacman configs: the build one uses a private keyring and the
#    local repo; the one shipped in the image uses the signed Rivet repo.
# ---------------------------------------------------------------------------
filter_pacman_conf() {
  sed -E \
    -e '/^DownloadUser[[:space:]]*=/d' \
    -e '/^IgnorePkg[[:space:]]*=/d' \
    -e '/^HoldPkg[[:space:]]*=/d' \
    -e '/^ILoveCandy$/d' \
    -e '/^Color$/d' \
    -e '/^VerbosePkgLists$/d' \
    "$1"
}

# No docs/manuals/translations in the live image (saves a lot of installed
# space). These directives must be inside [options]: at the end of the file
# they land in the last repository section, where pacman ignores them.
add_options() {
  local gpgdir="$1" infile="$2" outfile="$3"
  awk -v gpgdir="$gpgdir" '
    /^\[options\][[:space:]]*$/ {
      print
      if (gpgdir != "") print "GPGDir = " gpgdir
      print "NoExtract = usr/share/locale/*"
      print "NoExtract = usr/share/man/*"
      print "NoExtract = usr/share/doc/*"
      print "NoExtract = usr/share/help/*"
      print "NoExtract = usr/share/gtk-doc/*"
      next
    }
    { print }
  ' "$infile" >"$outfile"
}

filter_pacman_conf /etc/pacman.conf >"$PROFILE/pacman.conf.raw"
add_options "$WORK_DIR/gnupg" "$PROFILE/pacman.conf.raw" "$PROFILE/pacman.conf"
grep -q '^NoExtract = usr/share/locale/\*$' "$PROFILE/pacman.conf" || {
  echo "build.sh: failed to add NoExtract to [options]" >&2; exit 1;
}
cat >>"$PROFILE/pacman.conf" <<EOF

# Rivet's signed repository and the packages built by this script.
[rivet]
SigLevel = Required DatabaseRequired
Server = $RIVET_REPO_URL

[rivet-local]
SigLevel = Optional TrustAll
Server = file://$REPO_DIR
EOF
rm -f "$PROFILE/pacman.conf.raw"

filter_pacman_conf /etc/pacman.conf >"$PROFILE/airootfs/etc/pacman.conf.raw"
add_options "" "$PROFILE/airootfs/etc/pacman.conf.raw" "$PROFILE/airootfs/etc/pacman.conf"
rm -f "$PROFILE/airootfs/etc/pacman.conf.raw"
mkdir -p "$PROFILE/airootfs/etc/pacman.d"
cp -f /etc/pacman.d/*mirrorlist "$PROFILE/airootfs/etc/pacman.d/" 2>/dev/null || true
cat >>"$PROFILE/airootfs/etc/pacman.conf" <<EOF

# Rivet applications, updated with the rest of the system.
[rivet]
SigLevel = Required DatabaseRequired
Server = $RIVET_REPO_URL
EOF

# ---------------------------------------------------------------------------
# 4. Index the local repo. repo-add indexes every package in the directory,
#    so keep only the newest build of each name.
# ---------------------------------------------------------------------------
prune_local_repo() {
  local f name newest
  for f in "$REPO_DIR"/*.pkg.tar.zst; do
    [[ -e $f ]] || continue
    name=$(basename "$f" .pkg.tar.zst | sed -E 's/-[0-9]+:.*$//; s/-[0-9][^-]*-[^-]+-[^-]+$//')
    newest=$(find "$REPO_DIR" -maxdepth 1 -name "${name}-*.pkg.tar.zst" \
      -printf '%T@ %p\n' | sort -rn | head -1 | cut -d' ' -f2-)
    if [[ -n $newest && $f != "$newest" ]]; then
      log "Pruning $(basename "$f") (keeping $(basename "$newest"))"
      rm -f "$f"
    fi
  done
}
prune_local_repo
rm -f "$REPO_DIR/rivet-local.db.tar.gz" "$REPO_DIR/rivet-local.files.tar.gz"
repo-add "$REPO_DIR/rivet-local.db.tar.gz" "$REPO_DIR"/*.pkg.tar.zst >/dev/null
log "Local repository ready:"
find "$REPO_DIR" -maxdepth 1 -name '*.pkg.tar.zst' -printf '    %f\n' | sort

# ---------------------------------------------------------------------------
# 5. Build the ISO.
# ---------------------------------------------------------------------------
log "Running mkarchiso (work: $WORK_DIR, output: $OUT_DIR)"
"${SUDO[@]}" env "PATH=$PATH" mkarchiso -v -w "$WORK_DIR" -o "$OUT_DIR" "$PROFILE"

# ---------------------------------------------------------------------------
# 6. Make the image isohybrid-bootable from USB on BIOS firmware. mkarchiso
#    embeds Limine's BIOS/UEFI El Torito images; this writes its MBR stage.
# ---------------------------------------------------------------------------
iso="$(find "$OUT_DIR" -maxdepth 1 -name '*.iso' -print -quit)"
[[ -n "$iso" ]] || { echo "mkarchiso produced no ISO in $OUT_DIR" >&2; exit 1; }
log "Installing Limine BIOS stage into $(basename "$iso")"
"${SUDO[@]}" limine bios-install "$iso"

echo
log "Finished. ISO files:"
ls -lh "$OUT_DIR"/*.iso
