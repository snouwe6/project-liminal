#!/usr/bin/env bash
# Puts the finished system and the installer on an ISO: OUT/daily.iso.
# As root in an Arch Linux container, after build/image.sh OUT:  build/iso.sh OUT
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd) out=$(realpath "${1:?folder of the build}")
work=$out/iso-work; rm -rf "$work"; trap 'rm -rf "$work"' EXIT
mkdir -p "$work/iso/daily"

cp -r "$repo/iso" "$work/profile"
install -D -m 755 "$repo/installer/install-daily" "$work/profile/airootfs/usr/local/bin/install-daily"
# Arch's own packages only: the live system also has to start on computers without AVX2,
# if only to say that Daily does not run there.
sed -e '/^# CachyOS/,/^# Arch/d' -e 's/ x86_64_v3$//' "$repo/system/etc/pacman.conf" > "$work/profile/pacman.conf"
date -u +%Y.%m.%d > "$work/profile/version"

# mkarchiso packs its folder "iso" as it is, so the system lies beside the live system
# instead of inside it, where it would be compressed a second time (from Omarchy).
ln "$out/daily.btrfs" "$out/boot-size" "$work/iso/daily/"
(cd "$out" && sha256sum daily.btrfs) > "$work/iso/daily/daily.btrfs.sha256"

mkarchiso -w "$work" -o "$work/done" "$work/profile"
mv "$work"/done/*.iso "$out/daily.iso"
echo "iso         $(($(stat -c %s "$out/daily.iso") >> 20)) MB" | tee -a "$out/size.txt"
