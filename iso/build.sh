#!/usr/bin/env bash
# Build Rivet Mixtape, a minimal CachyOS-based live ISO that boots straight into the Rivet
# desktop: Softcore + Rivet Shell + the essential Rivet applications.
#
# Everything Rivet, Softcore and Rivet Greeter included, comes from Rivet's
# signed pacman repository (never AppImages or Flatpaks). Rivet Manager is
# deliberately not installed: keep the image simple.
#
# Run as a normal user; only mkarchiso and the keyring setup are invoked
# through sudo. Nothing is installed on the host.
set -euo pipefail

ISO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_PROFILE="$ISO_DIR/profile"
OUT_DIR="${ISO_OUT_DIR:-$ISO_DIR/out}"
WORK_DIR="${ISO_WORK_DIR:-/tmp/opencode/rivet-mixtape-work}"
# Work on a copy: generated pacman.conf / mirrorlists never touch the source.
PROFILE="$WORK_DIR/profile"

RIVET_REPO_URL="${RIVET_REPO_URL:-https://github.com/rivetsoft/apps/releases/download/arch}"
RIVET_KEY_URL="${RIVET_KEY_URL:-https://rivetsoft.org/rivet.asc}"
RIVET_FINGERPRINT="${RIVET_FINGERPRINT:-9D6850C37B9F5792F8B95E9FE72BA066C6912598}"

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
SUDO=(); (( EUID == 0 )) || SUDO=(sudo)

for tool in mkarchiso limine curl; do
  command -v "$tool" >/dev/null || { echo "$tool not found" >&2; exit 1; }
done

mkdir -p "$OUT_DIR"
# mkarchiso uses _run_once markers in the work dir; reuse would silently skip
# changed profile files. This directory is build-only scratch space.
"${SUDO[@]}" rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"
cp -a "$SOURCE_PROFILE" "$PROFILE"
rm -f "$OUT_DIR"/*.iso

# The system's name, from brand.env, in every text file of the profile that names it.
# shellcheck source=profile/brand.env
. "$PROFILE/brand.env"
grep -rlIZ -e '@OS_NAME@' -e '@OS_BASE@' -e '@OS_HOSTNAME@' "$PROFILE" |
  xargs -0 -r sed -i -e "s|@OS_NAME@|$OS_NAME|g" -e "s|@OS_BASE@|$OS_BASE|g" -e "s|@OS_HOSTNAME@|$OS_HOSTNAME|g"
if grep -rqI -e '@OS_NAME@' -e '@OS_BASE@' -e '@OS_HOSTNAME@' "$PROFILE"; then
  echo "build.sh: brand.env left a name unfilled" >&2; exit 1
fi

# ---------------------------------------------------------------------------
# 1. Fetch the Rivet signing key and import it into a private keyring used
#    only while building, so the host's keyring is never modified. The live
#    image gets the key from the rivet-keyring package.
# ---------------------------------------------------------------------------
log "Fetching Rivet's signing key"
curl -fsSL -o "$WORK_DIR/rivet.asc" "$RIVET_KEY_URL"
"${SUDO[@]}" mkdir -p "$WORK_DIR/gnupg"
"${SUDO[@]}" pacman-key --gpgdir "$WORK_DIR/gnupg" --init >/dev/null
"${SUDO[@]}" pacman-key --gpgdir "$WORK_DIR/gnupg" --populate archlinux cachyos >/dev/null
"${SUDO[@]}" pacman-key --gpgdir "$WORK_DIR/gnupg" --add "$WORK_DIR/rivet.asc" >/dev/null
"${SUDO[@]}" pacman-key --gpgdir "$WORK_DIR/gnupg" --lsign-key "$RIVET_FINGERPRINT" >/dev/null

# ---------------------------------------------------------------------------
# 2. Generate pacman configs: the build one uses a private keyring; both use
#    the signed Rivet repo.
# ---------------------------------------------------------------------------
filter_pacman_conf() {
  sed -E \
    -e '/^DownloadUser[[:space:]]*=/d' \
    -e '/^IgnorePkg[[:space:]]*=/d' \
    -e '/^HoldPkg[[:space:]]*=/d' \
    -e '/^ILoveCandy$/d' \
    -e '/^Color$/d' \
    -e '/^VerbosePkgLists$/d' \
    "$1" |
    # A [rivet] the build machine already has: the one below takes its place.
    awk '/^\[/ { skip = ($1 == "[rivet]") } !skip'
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

# Rivet's signed repository.
[rivet]
SigLevel = Required DatabaseRequired
Server = $RIVET_REPO_URL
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

# The installed system's pacman.conf (CachyOS's Calamares copies /etc/pacman-more.conf
# there): CachyOS's repositories as the profile has them, and Rivet's.
cat >>"$PROFILE/airootfs/etc/pacman-more.conf" <<EOF

# Rivet's signed repository: the Rivet desktop, updated with the rest of the system.
[rivet]
SigLevel = Required DatabaseRequired
Server = $RIVET_REPO_URL
EOF

# The installer's slide: the live session, as the README shows it.
cp "$ISO_DIR/../docs/live-session.jpg" "$PROFILE/airootfs/usr/share/calamares/branding/rivet-mixtape/"

# ---------------------------------------------------------------------------
# 3. Build the ISO.
# ---------------------------------------------------------------------------
log "Running mkarchiso (work: $WORK_DIR, output: $OUT_DIR)"
"${SUDO[@]}" env "PATH=$PATH" mkarchiso -v -w "$WORK_DIR" -o "$OUT_DIR" "$PROFILE"

# ---------------------------------------------------------------------------
# 4. Make the image isohybrid-bootable from USB on BIOS firmware. mkarchiso
#    embeds Limine's BIOS/UEFI El Torito images; this writes its MBR stage.
# ---------------------------------------------------------------------------
iso="$(find "$OUT_DIR" -maxdepth 1 -name '*.iso' -print -quit)"
[[ -n "$iso" ]] || { echo "mkarchiso produced no ISO in $OUT_DIR" >&2; exit 1; }
log "Installing Limine BIOS stage into $(basename "$iso")"
"${SUDO[@]}" limine bios-install "$iso"

echo
log "Finished. ISO files:"
ls -lh "$OUT_DIR"/*.iso
