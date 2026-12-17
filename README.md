<p>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/brand/rivetsoft-lockup-modern-dark.svg">
    <img src="docs/brand/rivetsoft-lockup-modern-light.svg" width="280" alt="Rivetsoft">
  </picture>
</p>

# Rivet live ISO

[![Live ISO](https://github.com/rivetsoft/rivet-iso/actions/workflows/iso.yml/badge.svg)](https://github.com/rivetsoft/rivet-iso/actions/workflows/iso.yml)
[![Latest release](https://img.shields.io/github/v/release/rivetsoft/rivet-iso)](https://github.com/rivetsoft/rivet-iso/releases/latest)
[![Platform: x86_64 with AVX2](https://img.shields.io/badge/platform-x86__64%20%2F%20AVX2-informational)](#download)
![Status: early](https://img.shields.io/badge/status-early-yellow)

**Try the whole desktop. Commit to nothing.** A CachyOS-based live ISO that starts straight
into Softcore and Rivet Shell, with the Rivet apps installed from Rivet's own pacman
repository. Start it in a virtual machine or from a USB stick: nothing gets installed, and a
restart puts everything back.

The live ISO was created by [Luigi Maselli (grigio)](https://github.com/grigio). The website
and the docs are at [rivetsoft.org](https://rivetsoft.org/).

![The live session: Rivet Shell's launcher open over the Dusk wallpaper, with the panel, the clock and system widgets and the dock, in the Retro style and the colors made from Dusk](docs/live-session.jpg)

**Early:** there's no installer yet, so it only runs live, and Softcore and Rivet Shell are
pre-releases. [Where it's going](#where-its-going) has what comes next.

## What's on it

- **Softcore**, the compositor, started by greetd and signed in as `liveuser`, who can use
  `sudo` without a password. It starts **Rivet Shell**: the panel, dock, launcher, quick
  settings and wallpaper.
- **Rivet Files, Rivet Edit, Rivet Terminal, Rivet Snip, Rivet Reader, Rivet Notes and Rivet
  Calendar.**
- **Rivet Greeter**, the login screen if you log out.
- **Rivet's own look:** the Dusk wallpaper, the Retro style and the colors made from Dusk, as
  on the desktop in [rivetsoft/apps](https://github.com/rivetsoft/apps)' README.
- CachyOS's kernel (`linux-cachyos`), PipeWire, NetworkManager, `grim`, `slurp`,
  `wl-clipboard` and `htop`. No other desktop, and no Rivet Manager: pacman updates the Rivet
  packages with the rest of the system.

Every Rivet package comes from the signed `[rivet]` repository that
[rivetsoft/apps](https://github.com/rivetsoft/apps) publishes, and each release's notes list
their versions.

## Download

Download the `.iso` file from the [latest release](https://github.com/rivetsoft/rivet-iso/releases/latest).
It's about 1 GB and needs an x86_64 processor with AVX2, because CachyOS builds its packages
for x86-64-v3. GitHub shows each file's SHA-256 checksum on the release; compare yours with
`sha256sum rivet-cachyos-*-x86_64.iso`.

## Try it in a virtual machine

With QEMU, with the ISO's file name in place of `FILE`:

```sh
qemu-system-x86_64 -enable-kvm -cpu host -smp 2 -m 4G -cdrom FILE -vga std -display gtk -usb -device usb-tablet
```

In GNOME Boxes, click **+**, choose to make a box from a file, pick the ISO, and give it 4 GB
of memory on the review page.

## Write it to a USB stick

Writing the ISO replaces everything on the stick. Find the stick's name with `lsblk` (the disk,
such as `/dev/sdb`, not a partition), then:

```sh
sudo dd if=FILE of=/dev/sdX bs=4M status=progress oflag=sync
```

Restart and choose the stick in the computer's boot menu. The ISO's boot loader isn't signed
for Secure Boot, so turn Secure Boot off first. The steps are also on
[rivetsoft.org](https://rivetsoft.org/docs/getting-started/live/).

## Build it yourself

On CachyOS (or in its `cachyos/cachyos` container, as the release workflow does), with
`archiso`, `mkinitcpio-archiso`, `squashfs-tools`, `limine` and `curl` installed:

```sh
./build.sh   # the ISO, in iso/out/
./run.sh     # start it in a QEMU window
./test.sh    # start it with no window, check the desktop is up and take a screenshot
```

`build.sh` uses `sudo` for `mkarchiso` and its own pacman keyring, which it keeps in a scratch
folder, so nothing is installed on your computer. `run.sh` and `test.sh` need QEMU and OVMF
(`edk2-ovmf`), and `test.sh` also ImageMagick. `RIVET_QEMU_GPU=std|qxl|virtio` and
`RIVET_QEMU_DISPLAY` change `run.sh`'s graphics and window. The name the ISO shows (boot
menu, console, os-release) is in `iso/profile/brand.env`. `iso/profile/` is the archiso profile, and `iso/profile/packages.x86_64` is the list
of what goes on the ISO.

## How releases happen

Once a day, a workflow reads the versions of the Rivet packages the ISO installs from the
`[rivet]` repository. When one has changed since the last release, it bumps the patch number in
`VERSION`, tags the release with the versions in its notes, and builds the ISO for it. A new
ISO is out within a day of a Rivet package changing. Any other release is a tag that matches
`VERSION`, which builds the same way.

## Where it's going

The plan is an installable CachyOS-based system with the Rivet desktop from the first boot,
kept up to date through pacman. Today it's a live ISO only.

## Contributing

Issues and pull requests are welcome here. Bugs in Softcore, Rivet Shell or an app belong in
[rivetsoft/apps](https://github.com/rivetsoft/apps/issues). `AGENTS.md` has the rules for
changing the profile.

## Credits

- [Luigi Maselli (grigio)](https://github.com/grigio) created the live ISO and its build.
- The base system and kernel are [CachyOS](https://cachyos.org/)'s. This is a CachyOS-based
  image, not a CachyOS release, and isn't made or endorsed by the CachyOS team.
- It's built with [archiso](https://gitlab.archlinux.org/archlinux/archiso) and boots with
  [Limine](https://codeberg.org/Limine/Limine).
- The Rivet packages come from the `[rivet]` repository in
  [rivetsoft/apps](https://github.com/rivetsoft/apps).

[CREDITS.md](CREDITS.md) has the same list.
