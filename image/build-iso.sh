#!/usr/bin/env bash
# Puts the finished image and the installer on an ISO: OUT/daily.iso.
#   image/build-iso.sh OUT        (as root in an Arch container, after image/build.sh OUT)
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd) out=$(realpath "${1:?folder of the build}")
work=$out/iso-work; rm -rf "$work"; mkdir -p "$work/iso/daily"; trap 'rm -rf "$work"' EXIT
cp -r "$here/iso" "$work/profile"
# Without CachyOS: the live system needs none of it, nor its key.
"$here/pacman-conf.sh" | sed "/^\[cachyos\]/,\$d" > "$work/profile/pacman.conf"
tr / . < "$here/date" > "$work/profile/version"

# mkarchiso packs its folder "iso" as it is, so the image lies beside the live system
# instead of inside it, where it would be compressed a second time (from Omarchy).
ln "$out/daily.btrfs" "$out/boot-size" "$work/iso/daily/"
(cd "$out" && sha256sum daily.btrfs) > "$work/iso/daily/daily.btrfs.sha256"

mkarchiso -w "$work" -o "$work/done" "$work/profile"
mv "$work"/done/*.iso "$out/daily.iso"
echo "iso $(($(stat -c %s "$out/daily.iso") >> 20)) MB" | tee -a "$out/size.txt"
