#!/usr/bin/env bash
# Launch the built ISO in an interactive QEMU window on the host desktop.
# User-mode networking gives the guest internet without touching host networking.
set -euo pipefail

ISO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
RESULT="${RUN_RESULT_DIR:-$ISO_DIR/run}"
ISO="$(find "$ISO_DIR/out" -maxdepth 1 -name '*.iso' -printf '%T@ %p\n' 2>/dev/null | sort -rn | head -1 | cut -d' ' -f2-)"
[[ -n "$ISO" ]] || { echo "No ISO found in $ISO_DIR/out; run ./build.sh first" >&2; exit 1; }

mkdir -p "$RESULT"
cp -f /usr/share/edk2/x64/OVMF_VARS.4m.fd "$RESULT/OVMF_VARS.fd"
rm -f "$RESULT/qemu.pid" "$RESULT/monitor.sock" "$RESULT/qga.sock" "$RESULT/serial.log"

# QXL glitches on cursor hover over Wayland windows on this host, and
# virtio-gpu segfaults with QEMU 11.1.4 here. Standard VGA (bochs-drm) has no
# hardware cursor overlay, so the compositor draws a plain software cursor and
# the desktop is stable. Set RIVET_QEMU_GPU=qxl or virtio to try the others.
GPU="${RIVET_QEMU_GPU:-std}"
# show-cursor=off avoids a second host-side cursor being drawn over the guest's
# one (a common source of flicker on hover); zoom-to-fit=off avoids resampling.
DISPLAY_OPT="${RIVET_QEMU_DISPLAY:-gtk,gl=off,show-cursor=off,zoom-to-fit=off}"
case "$GPU" in
  std)    video_opts=(-vga std) ;;
  qxl)    video_opts=(-vga qxl) ;;
  virtio) video_opts=(-vga none -device virtio-gpu-pci) ;;
  *) echo "Unknown RIVET_QEMU_GPU: $GPU (use std, qxl or virtio)" >&2; exit 1 ;;
esac

echo "==> Booting $ISO in an interactive window (GPU: $GPU)"
echo "==> Runtime files in $RESULT (close the window to stop the VM)"

exec qemu-system-x86_64 \
  -name rivet-live-iso \
  -enable-kvm -cpu host -m 4096 -smp 4 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/edk2/x64/OVMF_CODE.4m.fd \
  -drive if=pflash,format=raw,file="$RESULT/OVMF_VARS.fd" \
  -cdrom "$ISO" -boot order=d \
  "${video_opts[@]}" -display "$DISPLAY_OPT" \
  -object rng-random,filename=/dev/urandom,id=rng0 -device virtio-rng-pci,rng=rng0 \
  -monitor "unix:$RESULT/monitor.sock,server,nowait" \
  -qmp "unix:$RESULT/qmp.sock,server,nowait" \
  -serial "file:$RESULT/serial.log" \
  -netdev user,id=n0 -device virtio-net-pci,netdev=n0 \
  -device virtio-keyboard-pci -device virtio-tablet-pci \
  -chardev "socket,path=$RESULT/qga.sock,server=on,wait=off,id=qga0" \
  -device virtio-serial-pci -device virtserialport,chardev=qga0,name=org.qemu.guest_agent.0 \
  -pidfile "$RESULT/qemu.pid"
