# Rivet live ISO (CachyOS base)

A minimal, CachyOS-based live ISO that boots straight into the **Rivet
desktop**. It is built the same way as
[`cosmalia-session`](../cosmalia-session/iso/README.md): an archiso profile,
Limine on both UEFI and BIOS, and greetd autologin — but with Rivet packages
instead. Applications come from Rivet's signed Arch repository; there are no
AppImages and no Flatpaks, and Rivet Manager is not installed.

> Like the Cosmalia image, this uses CachyOS's x86-64-v3 packages, so it needs
> a CPU with AVX2.

## What is in it

- Mainline CachyOS kernel (`linux-cachyos`) with an archiso initramfs, CPU
  microcode and `limine` for UEFI/BIOS (including an isohybrid MBR for USB).
- **Softcore** as the Wayland compositor, started by greetd for `liveuser`.
  Its settings start **Rivet Shell** (`spawn=rivet-shell`): panel, dock,
  launcher, wallpaper and quick settings.
- Essential Rivet applications from the signed `[rivet]` repository:
  **Files, Edit, Terminal, Snip, Reader, Notes, Calendar**.
- **Rivet Greeter** as the login screen after logout, shown in Softcore's
  `--greeter` mode. Its look is seeded from the bundled wallpaper.
- greetd autologin (`initial_session` → Softcore); `liveuser` has passwordless
  sudo and a nopasswd polkit rule.
- PipeWire/WirePlumber, `xdg-desktop-portal` (Softcore's portal files),
  NetworkManager, polkit, zram swap and `systemd-oomd`.
- `grim`, `slurp`, `wl-clipboard` and `htop` for screenshots and monitoring.
- No Calamares installer, no Rivet Manager, no other desktop. Docs, man pages
  and translations are excluded with `NoExtract` to keep the image small.

## Why two packages are built locally

`softcore` and `rivet-greeter` are not in Rivet's Arch repository: upstream
ships them as plain release tarballs (Softcore has no Arch package yet; Rivet
Greeter is installed for everyone by its own `install.sh`, because greetd's
user cannot read anyone's `~/.local/bin`). `packages/` turns those official
tarballs into ordinary pacman packages with checksum-verified sources;
`iso/build.sh` puts them in `iso/local-repo/` as the `[rivet-local]` repo.
Nothing is downloaded as an AppImage or Flatpak.

## Build

```sh
# host needs: archiso mkinitcpio-archiso squashfs-tools limine makepkg curl
./build.sh
```

Outputs:

- `iso/out/rivet-cachyos-<version>-x86_64.iso`
- `iso/local-repo/` — the two locally built packages

The build does not install anything on the host: it uses a private pacman
keyring in `/tmp/opencode/rivet-iso-work` and runs only `mkarchiso` via sudo.

## Test in QEMU

```sh
./run.sh        # interactive window on your desktop (close it to stop)
./test.sh       # unattended smoke test + screenshot under iso/test-results/
```

`run.sh` uses KVM, OVMF (UEFI), standard VGA (`bochs-drm`) and a native GTK
window with host OpenGL disabled and the host-side cursor off
(`-display gtk,gl=off,show-cursor=off,zoom-to-fit=off`). Standard VGA is used
because QXL glitches on cursor hover over Wayland windows on this host (it has
a hardware cursor overlay) and virtio-gpu segfaults with QEMU 11.1.4 here.
`RIVET_QEMU_GPU=qxl|std|virtio` and `RIVET_QEMU_DISPLAY` can override this.
`run.sh` gives the guest internet through user-mode NAT; runtime
files (monitor socket, guest-agent socket, serial log, PID) are in `iso/run/`.
`test.sh` waits
for the guest agent, checks that Softcore, Rivet Shell and greetd are running,
and captures a desktop screenshot.
