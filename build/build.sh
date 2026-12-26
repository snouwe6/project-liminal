#!/usr/bin/env bash
# Builds OUT/liminal.iso from iso/. As root on Arch Linux:  build/build.sh OUT
# Always from today's packages; OUT/packages.txt says exactly which.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd) out=$(realpath -m "${1:?where to}")
work=$(mktemp -d /var/tmp/liminal.XXXX); trap 'rm -rf "$work"' EXIT
mkdir -p "$out"

# CachyOS's key, by its full fingerprint, kept in this repository.
key=$(<"$repo/build/keys/cachyos.fingerprint")
pacman-key --add "$repo/build/keys/cachyos.asc" 2>/dev/null
pacman-key --lsign-key "$key" >/dev/null 2>&1

# At its end archiso only lists the packages, without a key ring, and complains that keys are unknown.
# Every package was checked before that: without the key above, nothing is even fetched.
cp -r "$repo/iso" "$work/profile"
share=$work/profile/airootfs/usr/share/liminal; mkdir -p "$share"
cp -r "$repo/shell-v1" "$share/shell"
cp -r "$repo/wallpapers" "$share/"
# The system's own package sources, and before them what had to be built here. The system itself
# only knows the first.
cp "$repo/iso/airootfs/etc/pacman.conf" "$work/profile/pacman.conf"
"$repo/build/quickshell.sh" "$work/built" "$work/profile/pacman.conf"
"$repo/build/darkly.sh" "$work/built" "$work/profile/pacman.conf"
[[ ! -e $work/built/liminal-build.db ]] ||
  sed -i "s|^# CachyOS, for|[liminal-build]\nSigLevel = Optional TrustAll\nServer = file://$work/built\n\n&|" "$work/profile/pacman.conf"
mkarchiso -w "$work/work" -o "$work/done" "$work/profile"
mv "$work"/done/*.iso "$out/liminal.iso"
pacman --dbpath "$work/work/x86_64/airootfs/var/lib/pacman" -Q 2>/dev/null > "$out/packages.txt"
# Is everything the newest there is? A server that lags behind would go unnoticed.
mkdir -p "$work/now"; cp -r "$work/work/x86_64/airootfs/var/lib/pacman/local" "$work/now/"
pacman --config "$repo/iso/airootfs/etc/pacman.conf" --dbpath "$work/now" -Sy >/dev/null
pacman --config "$repo/iso/airootfs/etc/pacman.conf" --dbpath "$work/now" -Qu > "$out/outdated.txt" || true
{
  echo "outdated  $(wc -l < "$out/outdated.txt")"
  echo "packages  $(wc -l < "$out/packages.txt")"
  echo "files     $(du -sm "$work/work/x86_64/airootfs" | cut -f1) MB"
  echo "iso       $(($(stat -c %s "$out/liminal.iso") >> 20)) MB"
} | tee "$out/size.txt"
