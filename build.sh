#!/usr/bin/env bash
# Convenience wrapper: build the live ISO.
set -euo pipefail
exec "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/iso/build.sh" "$@"
