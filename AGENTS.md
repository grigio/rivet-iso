# AGENTS.md

## What this project is

A minimal CachyOS-based live ISO that boots straight into the Rivet desktop.
It follows the design of `~/Code/cosmalia-session/iso` (archiso profile, Limine
on UEFI and BIOS, greetd autologin) but ships Rivet software instead.

The desktop is **Softcore** (compositor, starts Rivet Shell via `spawn=`),
**Rivet Shell** (panel, dock, launcher) and the everyday Rivet apps. Rivet
Greeter is the login screen shown after logging out. greetd autologins
`liveuser` into Softcore.

## Where the packages come from

- Most apps are installed from Rivet's signed pacman repository:
  `[rivet] Server = https://github.com/rivetsoft/apps/releases/download/arch`.
  The key is fetched from rivetsoft.org and trusted both at build time (a
  private keyring under the work dir) and inside the image.
- **Softcore and Rivet Greeter have no Arch package upstream** (they are
  released as plain `.tar.gz` archives, not AppImages). `packages/` contains
  PKGBUILDs that turn those official tarballs into normal pacman packages,
  built by `iso/build.sh` into `iso/local-repo/` and served as `[rivet-local]`.
  Never substitute AppImages or Flatpaks.
- **Rivet Manager is deliberately not installed.** Keep the image minimal.

## Invariants

- No AppImage, no Flatpak, no Rivet Manager.
- `iso/profile/` is the mkarchiso profile; `iso/build.sh` works on a copy in
  `/tmp/opencode/rivet-iso-work` so generated configs never touch the source.
- The profile's `packages.x86_64` is the single list of what ships in the ISO.
- The greetd autologin lives in `profile/airootfs/etc/greetd/config.toml`;
  Softcore's `spawn=rivet-shell` lives in `etc/skel/.config/softcore/settings`.
- `iso/out/`, `iso/local-repo/` and `iso/test-results/` are build artifacts.

## Build

```sh
./build.sh       # or: ./iso/build.sh
./run.sh         # interactive QEMU window to try the ISO
./test.sh        # unattended QEMU smoke test (optional)
```

Host needs `archiso mkinitcpio-archiso squashfs-tools limine makepkg curl`.
