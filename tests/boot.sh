#!/usr/bin/env bash
# Starts OUT/liminal.iso in a virtual machine and asks it how it is.  tests/boot.sh OUT
# OUT/boot.log is everything it said, OUT/boot.png what was on its screen.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
exec python3 "$here/boot.py" "$(realpath "${1:?folder of the build}")"
