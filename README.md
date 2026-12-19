<p>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/brand/rivet-mixtape-lockup-dark-256.png">
    <img src="docs/brand/rivet-mixtape-lockup-light-256.png" width="342" alt="Rivet Mixtape by Rivetsoft">
  </picture>
</p>

# Rivet Mixtape

A CachyOS-based live ISO you can boot, try and install. Softcore's scrolling columns of windows, Rivet Shell's panels, dock and launcher, the Rivet Greeter login screen and a baker's dozen of Rivet apps, all in your wallpaper's colors and in Modern, Retro or Glass.

[![ISO](https://github.com/rivetsoft/rivet-mixtape/actions/workflows/iso.yml/badge.svg)](https://github.com/rivetsoft/rivet-mixtape/actions/workflows/iso.yml)
[![Latest release](https://img.shields.io/github/v/release/rivetsoft/rivet-mixtape)](https://github.com/rivetsoft/rivet-mixtape/releases/latest)
[![Platform: x86_64 with AVX2](https://img.shields.io/badge/platform-x86__64%20%2F%20AVX2-informational)](#download)
![Status: early](https://img.shields.io/badge/status-early-yellow)

**Try the whole desktop. Commit to nothing.** It starts straight into Softcore and Rivet Shell,
with every released Rivet app but Rivet Manager, from Rivet's own pacman repository, plus Firefox and the
everyday basics the Rivet apps leave to others. Start it in a virtual machine
or from a USB stick: nothing gets installed until you ask, and a restart puts everything back.

Rivet Mixtape was created by [Luigi Maselli (grigio)](https://github.com/grigio). The website
and the docs are at [rivetsoft.org](https://rivetsoft.org/).

![The live session: Rivet Shell's launcher open over the Dusk wallpaper, with the panel, the clock and system widgets and the dock, in the Retro style and the colors made from Dusk](docs/live-session.jpg)

**Early:** the installer is new and needs an internet connection, and Softcore and Rivet Shell
are pre-releases. [Where it's going](#where-its-going) has what comes next.

## What's on it

- **Softcore**, the compositor, started by greetd and signed in as `liveuser`, who can use
  `sudo` without a password. It starts **Rivet Shell**: the panel, dock, launcher, quick
  settings and wallpaper.
- **Rivet Files, Rivet Edit, Rivet Terminal, Rivet Notes, Rivet FTP, Rivet Snip, Rivet Vice,
  Rivet Calendar, Rivet Color, Rivet Long Shot, Rivet Reader, Rivet Cinema and Rivet Fetch**,
  with `rivetctl` and the `rivet` command, all through the `rivet-desktop` package, which also
  makes them the apps for what they open.
- **Rivet Greeter**, the login screen if you log out.
- **Rivet's own look:** the Dusk wallpaper from `rivet-wallpapers`, the Retro style and the
  colors made from Dusk, made again by `matugen` for any wallpaper you pick, as on the desktop
  in [rivetsoft/apps](https://github.com/rivetsoft/apps)' README.
- **Install Rivet Mixtape**, first in the dock: CachyOS's own installer, set up for the Rivet
  desktop. [Install it](#install-it) has what it does.
- **Firefox**, the web browser: it opens the links you click in the Rivet apps, and it's last in
  the dock.
- **The everyday stuff we didn't write ourselves:** fish as the shell (CachyOS's setup, with
  Rivet Fetch saying hello in each new terminal), GParted for disks and USB drives, Bluetooth,
  printing, NetworkManager's connection editor for VPNs and trickier Wi-Fi, and fonts for emoji
  and for Chinese, Japanese and Korean.
- CachyOS's kernel (`linux-cachyos`), PipeWire, NetworkManager, `grim`, `slurp`,
  `wl-clipboard` and `htop`. No other desktop, and no Rivet Manager: pacman updates the Rivet
  packages with the rest of the system.

Every Rivet package comes from the signed `[rivet]` repository that
[rivetsoft/apps](https://github.com/rivetsoft/apps) publishes, and each release's notes list
their versions.

## Download

<!-- latest-iso -->
Download [rivet-mixtape-2026.12.18-x86_64.iso](https://github.com/rivetsoft/rivet-mixtape/releases/download/v0.1.6/rivet-mixtape-2026.12.18-x86_64.iso) from the
[latest release](https://github.com/rivetsoft/rivet-mixtape/releases/latest), or in a terminal:

```sh
curl -LO https://github.com/rivetsoft/rivet-mixtape/releases/download/v0.1.6/rivet-mixtape-2026.12.18-x86_64.iso
```
<!-- /latest-iso -->

It's about 1.6 GB and needs an x86_64 processor with AVX2, because CachyOS builds its packages
for x86-64-v3. GitHub shows each file's SHA-256 checksum on the release; compare yours with
<!-- latest-iso -->`sha256sum rivet-mixtape-2026.12.18-x86_64.iso`<!-- /latest-iso -->.

## Try it in a virtual machine

With QEMU, in the folder you downloaded it to:

<!-- latest-iso -->
```sh
qemu-system-x86_64 -enable-kvm -cpu host -smp 2 -m 4G -cdrom rivet-mixtape-2026.12.18-x86_64.iso -vga std -display gtk -usb -device usb-tablet
```
<!-- /latest-iso -->

In GNOME Boxes, click **+**, choose to make a box from a file, pick the ISO, and give it 4 GB
of memory on the review page.

## Write it to a USB stick

Writing the ISO replaces everything on the stick. Find the stick's name with `lsblk` (the disk,
such as `/dev/sdb`, not a partition), and put it in place of `/dev/sdX`:

<!-- latest-iso -->
```sh
sudo dd if=rivet-mixtape-2026.12.18-x86_64.iso of=/dev/sdX bs=4M status=progress oflag=sync
```
<!-- /latest-iso -->

Restart and choose the stick in the computer's boot menu. The ISO's boot loader isn't signed
for Secure Boot, so turn Secure Boot off first. The steps are also on
[rivetsoft.org](https://rivetsoft.org/docs/getting-started/mixtape/).

## Install it

Liked it? Open **Install Rivet Mixtape** from the dock or the launcher. It's CachyOS's own
installer, Calamares, with CachyOS's pages for the language, keyboard, boot loader, disk,
packages and your account, and no desktop page: the Rivet desktop is the desktop.

It downloads a fresh CachyOS from CachyOS's repositories and adds `rivet-desktop` from Rivet's,
so it needs an internet connection. What you get is a plain CachyOS install (it calls itself
CachyOS) with CachyOS's repositories, mirrors and keys, plus Rivet's `[rivet]` repository and
key, so one `sudo pacman -Syu` updates all of it. There's no Rivet Manager: pacman keeps the
Rivet apps up to date too.

It starts at Rivet Greeter, and signs you in to Softcore and Rivet Shell in Dusk and the Retro
style, like the live session, with fish as your shell. Firefox and the rest of the basics come
along too, with Noto's fuller Chinese, Japanese and Korean fonts in place of the ISO's smaller
one, OpenVPN for NetworkManager, and CachyOS's package installer for more software. They're
installed even if you untick them on the packages page. Nothing live-only comes along: no
`liveuser`, no automatic login and no `sudo` without a password.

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
`VERSION`, which builds the same way. Once the ISO is on the latest release, the workflow
points this README's commands at its file name.

## Where it's going

The installer only installs over the internet: installing from the ISO itself, with no
connection, isn't there yet.

## Contributing

Issues and pull requests are welcome here. Bugs in Softcore, Rivet Shell or an app belong in
[rivetsoft/apps](https://github.com/rivetsoft/apps/issues). `AGENTS.md` has the rules for
changing the profile.

## Credits

- [Luigi Maselli (grigio)](https://github.com/grigio) created Rivet Mixtape, first called rivet-iso,
  and its build.
- The base system and kernel are [CachyOS](https://cachyos.org/)'s. This is a CachyOS-based
  image, not a CachyOS release, and isn't made or endorsed by the CachyOS team.
- The installer is CachyOS's build of [Calamares](https://calamares.io/), with CachyOS's
  settings for an online install and a few of Rivet Mixtape's own on top.
- It's built with [archiso](https://gitlab.archlinux.org/archlinux/archiso) and boots with
  [Limine](https://codeberg.org/Limine/Limine).
- The Rivet packages come from the `[rivet]` repository in
  [rivetsoft/apps](https://github.com/rivetsoft/apps).

[CREDITS.md](CREDITS.md) has the same list.
