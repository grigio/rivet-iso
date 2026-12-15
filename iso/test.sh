#!/usr/bin/env bash
# Boot the built ISO in QEMU (KVM + OVMF/UEFI + QXL) and verify the Rivet
# desktop through the guest agent. Evidence is written to test-results/.
set -euo pipefail

ISO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
RESULT="${TEST_RESULT_DIR:-$ISO_DIR/test-results}"
ISO="$(find "$ISO_DIR/out" -maxdepth 1 -name '*.iso' -printf '%T@ %p\n' 2>/dev/null | sort -rn | head -1 | cut -d' ' -f2-)"
[[ -n "$ISO" ]] || { echo "No ISO found in $ISO_DIR/out; run ./build.sh first" >&2; exit 1; }
command -v qemu-system-x86_64 >/dev/null || { echo "qemu-system-x86_64 not found" >&2; exit 1; }

mkdir -p "$RESULT"
cp -f /usr/share/edk2/x64/OVMF_VARS.4m.fd "$RESULT/OVMF_VARS.fd"
rm -f "$RESULT"/*.sock "$RESULT/qemu.pid" "$RESULT/desktop.ppm" \
      "$RESULT/desktop.png" "$RESULT/report.txt" "$RESULT/serial.log"

echo "==> Booting $(basename "$ISO")"
echo "==> Results in $RESULT"

qemu-system-x86_64 \
  -name rivet-live-test \
  -enable-kvm -cpu host -m 4096 -smp 4 \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/edk2/x64/OVMF_CODE.4m.fd \
  -drive if=pflash,format=raw,file="$RESULT/OVMF_VARS.fd" \
  -cdrom "$ISO" -boot order=d \
  -vga qxl -display none -vnc 127.0.0.1:12 \
  -monitor "unix:$RESULT/monitor.sock,server,nowait" \
  -qmp "unix:$RESULT/qmp.sock,server,nowait" \
  -serial "file:$RESULT/serial.log" \
  -netdev user,id=n0,net=10.0.2.0/24,host=10.0.2.2,dns=10.0.2.3 -device virtio-net-pci,netdev=n0 \
  -device virtio-keyboard-pci -device virtio-mouse-pci \
  -chardev "socket,path=$RESULT/qga.sock,server=on,wait=off,id=qga0" \
  -device virtio-serial-pci -device virtserialport,chardev=qga0,name=org.qemu.guest_agent.0 \
  -pidfile "$RESULT/qemu.pid" &

QPID=$!
trap 'kill "$QPID" 2>/dev/null || true' EXIT

python3 "$ISO_DIR/probe.py" "$RESULT"
echo
echo "==> Report:"
cat "$RESULT/report.txt"
