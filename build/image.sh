#!/usr/bin/env bash
# Builds the system: OUT/daily.btrfs, a whole filesystem in one file with the system in its
# subvolume "@". As root in an Arch Linux container:  build/image.sh OUT
#
# Always from today's packages: CachyOS keeps no old ones. What is handed out is the image
# that passed the tests, and OUT/packages.txt says exactly what is in it.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd) out=$(realpath -m "${1:?where to}")
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
root=$work/top/@
mkdir -p "$out" "$root"

# CachyOS's key, by its full fingerprint, kept in this repository.
pacman-key --add "$repo/build/keys/cachyos.asc"
pacman-key --lsign-key "$(<"$repo/build/keys/cachyos.fingerprint")"

# Our files go in twice: before the packages, because the start-up image is built with our
# settings, and after them, because a package may have brought its own.
our_files() { cp -a --no-preserve=ownership "$repo/system/." "$root/"; }
mapfile -t packages < <(sed 's/#.*//' "$repo/build/packages" | tr -s ' ' '\n' | grep .)
our_files
pacstrap -C "$repo/system/etc/pacman.conf" -G -M "$root" "${packages[@]}"
our_files

arch-chroot "$root" bash -euo pipefail -s <<'IN'
sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen && locale-gen >/dev/null
systemctl enable NetworkManager bluetooth greetd systemd-timesyncd systemd-oomd scx_loader >/dev/null
passwd -l root >/dev/null # Arch ships root without a password: anyone could sign in
mkinitcpio -P
IN
rm -rf "$root"/var/cache/pacman/pkg/* "$root"/var/log/* "$root"/etc/machine-id
touch "$root/etc/machine-id" # empty: the first start makes one

pacman --root "$root" -Q > "$out/packages.txt"
cp "$root"/boot/vmlinuz-linux-cachyos "$out/kernel"
install -m 644 "$root"/boot/initramfs-linux-cachyos.img "$out/initramfs"
cat "$out/kernel" "$out/initramfs" | wc -c > "$out/boot-size" # for the installer: room on the boot partition
mkfs.btrfs -q -f -L daily --rootdir "$work/top" --subvol default:@ --compress zstd:6 --shrink "$out/daily.btrfs"

mb() { echo "$(($1 >> 20)) MB"; }
{
  echo "packages    $(wc -l < "$out/packages.txt"), $(grep -c '_v3\|\.1$' "$out/packages.txt" || true) built by CachyOS"
  echo "files       $(du -sxm "$root" | cut -f1) MB"
  echo "image       $(mb "$(stat -c %s "$out/daily.btrfs")")"
  echo "boot files  $(mb "$(<"$out/boot-size")")"
} | tee "$out/size.txt"
