#!/usr/bin/env bash
# Puts the finished system and the installer on an ISO: OUT/liminal.iso.
# As root in an Arch Linux container, after build/image.sh OUT:  build/iso.sh OUT
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd) out=$(realpath "${1:?folder of the build}")
work=$out/iso-work; rm -rf "$work"; trap 'rm -rf "$work"' EXIT
mkdir -p "$work/iso/liminal"

cp -r "$repo/iso" "$work/profile"
install -D -m 755 "$repo/installer/install-liminal" "$work/profile/airootfs/usr/local/bin/install-liminal"
install -D -m 755 "$repo/system/usr/lib/liminal/drivers" "$work/profile/airootfs/usr/lib/liminal/drivers"
# Arch's own packages only: the live system also has to start on computers without AVX2,
# if only to say that Liminal does not run there.
sed -e '/^# CachyOS/,/^# Arch/d' -e 's/ x86_64_v3$//' "$repo/system/etc/pacman.conf" > "$work/profile/pacman.conf"
date -u +%Y.%m.%d > "$work/profile/version"

# mkarchiso packs its folder "iso" as it is, so the system lies beside the live system
# instead of inside it, where it would be compressed a second time (from Omarchy).
ln "$out/liminal.btrfs" "$out/boot-size" "$work/iso/liminal/"
cp -r "$out/drivers" "$work/iso/liminal/"
(cd "$out" && sha256sum liminal.btrfs drivers/drivers.db drivers/pacman.conf) > "$work/iso/liminal/liminal.btrfs.sha256"

mkarchiso -w "$work" -o "$work/done" "$work/profile"
mv "$work"/done/*.iso "$out/liminal.iso"
echo "iso         $(($(stat -c %s "$out/liminal.iso") >> 20)) MB" | tee -a "$out/size.txt"
