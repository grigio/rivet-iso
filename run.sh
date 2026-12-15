#!/usr/bin/env bash
# Convenience wrapper: run the ISO in an interactive QEMU window.
set -euo pipefail
exec "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/iso/run.sh" "$@"
