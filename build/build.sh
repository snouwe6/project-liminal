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
mkarchiso -w "$work/work" -o "$work/done" "$repo/iso"
mv "$work"/done/*.iso "$out/liminal.iso"
pacman --dbpath "$work/work/x86_64/airootfs/var/lib/pacman" -Q 2>/dev/null > "$out/packages.txt"
{
  echo "packages  $(wc -l < "$out/packages.txt")"
  echo "files     $(du -sm "$work/work/x86_64/airootfs" | cut -f1) MB"
  echo "iso       $(($(stat -c %s "$out/liminal.iso") >> 20)) MB"
} | tee "$out/size.txt"
