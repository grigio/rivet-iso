#!/usr/bin/env bash
# Convenience wrapper: build Rivet Mixtape.
set -euo pipefail
exec "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/iso/build.sh" "$@"
