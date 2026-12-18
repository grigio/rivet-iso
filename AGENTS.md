# AGENTS.md

## What this is

Rivet Mixtape: a minimal CachyOS-based live ISO that boots straight into the Rivet desktop:
Softcore (compositor, spawns Rivet Shell), Rivet Shell and every released Rivet
app but Rivet Manager, all through the `rivet-desktop` package. Rivet Greeter is the login screen after logout; greetd autologins
`liveuser` into Softcore. Install Rivet Mixtape (first in the dock) installs CachyOS with
`rivet-desktop` through CachyOS's Calamares.

## Rules

- Apps are installed with pacman from Rivet's signed `[rivet]` repository.
  No AppImages, no Flatpaks, and no Rivet Manager — keep the image minimal.
- Beside the Rivet desktop, the ISO carries Firefox (the browser in `/etc/xdg/mimeapps.list`
  and the dock) and a few everyday basics from CachyOS's repositories, under "everyday basics" in
  `packages.x86_64`: add one only for a gap the Rivet apps and Rivet Shell leave, and add it to
  `install-target`'s list too, so installed systems get it. fish is the login shell with
  CachyOS's `cachyos-fish-config`; `usr/local/lib/rivet-mixtape/config.fish` greets with Rivet
  Fetch in place of fastfetch, put in skel by `customize_airootfs.sh` and `install-target`,
  because the package owns that skel file.
- `iso/profile/` is the mkarchiso profile and `packages.x86_64` is the list of
  what ships. Builds run on a copy in a scratch directory: edit the profile,
  not generated files. `iso/out/`, `iso/run/` and `iso/test-results/` are
  generated and gitignored.
- The system's name is in `iso/profile/brand.env`, and nowhere else: profile files
  write `@OS_NAME@`, `@OS_BASE@` or `@OS_HOSTNAME@` and `build.sh` fills them in.
  os-release keeps `ID=cachyos` and `ID_LIKE=arch`.
- The look matches the desktop in rivetsoft/apps' README: Dusk, the colors matugen
  makes from it (`skel/.config/rivet/colors.css`) and the Retro style. Dusk comes from
  the `rivet-wallpapers` package (`/usr/share/backgrounds/rivet/dusk.png`). Brand
  pictures come from the site's masters (Rivet Mixtape's own in `public/brand/rivet-mixtape`,
  as PNGs, since its full SVGs draw their wear with filters); the mascot
  stays off the desktop, the boot menu and the login screen.
- Session behaviour lives in the airootfs overlay (greetd config, Softcore
  settings, skel files), not in post-install scripts.
- The installer is CachyOS's own Calamares (`cachyos-calamares`), never one of our own and
  never a fork of its config. `customize_airootfs.sh` makes `/etc/calamares/settings.conf`
  from CachyOS's `settings_online.conf` by changing a few lines (no desktop page, Rivet's
  two `shellprocess` steps, the `rivet-mixtape` branding) and stops the build if those lines
  move. Our side is only `airootfs/etc/calamares/modules/shellprocess_rivet_*.conf`,
  `airootfs/usr/local/lib/rivet-mixtape/install-target` (what the steps run),
  `airootfs/etc/pacman-more.conf` (the installed system's pacman.conf, `[rivet]` added by
  `build.sh`), the branding and the launcher (`usr/local/bin/rivet-mixtape-install`).
  The installed system is plain CachyOS: its os-release, host name and boot entries stay
  CachyOS's, and nothing live-only (liveuser, autologin, passwordless sudo, the motd)
  reaches it. Skel lines marked "Live session only" are left out of new accounts.
- `.github/workflows/iso.yml` builds the ISO on `v*` tags and attaches it to
  the release as `rivet-mixtape-<date>-x86_64.iso` (`iso_name` in `profiledef.sh`); the tag must match `VERSION`. When the tag is
  the latest release, it then rewrites README.md's `<!-- latest-iso -->` blocks with the
  ISO's file name and tag (`.github/scripts/readme-iso.py`) and pushes that to main.
- `.github/workflows/new-rivet-packages.yml` runs daily: when the `[rivet]`
  packages the profile installs change (`rivet-desktop` and every `[rivet]`
  package it depends on), it bumps `VERSION`'s patch number,
  tags it, makes the release with the versions in its notes and
  `rivet-packages.txt`, and starts `iso.yml` for the tag.

## Commands

```sh
./build.sh   # build the ISO
./run.sh     # boot it in an interactive QEMU window
./test.sh    # unattended QEMU smoke test
```
