#!/usr/bin/env bash
# Cuts the system image into packed parts of 64 MB, each named after its place: 000.zst, 001.zst ...
#   build/parts.sh IMAGE FOLDER
# Parts with nothing in them are left out. mkfs.btrfs keeps room for the files as they were before
# it packed them, so a third of the image is empty, and btrfs never reads what it does not use.
# Making the filesystem itself smaller afterwards left most of that in (and Omarchy skips it too).
set -euo pipefail
image=$(realpath "$1") size=$(stat -Lc %s "$1"); mkdir -p "$2"; cd "$2"
export image piece=$((64 << 20))
one() {
  local name; name=$(printf %03d "$1")
  (($(dd if="$image" bs=$piece skip="$1" count=1 iflag=fullblock status=none | tr -d '\0' | head -c 1 | wc -c))) || return 0
  dd if="$image" bs=$piece skip="$1" count=1 iflag=fullblock status=none | zstd -q -9 -o "$name.zst"
}
export -f one
seq 0 $(((size - 1) / piece)) | xargs -P "$(nproc)" -I{} bash -euc 'one {}'
