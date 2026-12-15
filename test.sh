#!/usr/bin/env bash
# Convenience wrapper: QEMU smoke test of the built ISO.
set -euo pipefail
exec "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/iso/test.sh" "$@"
