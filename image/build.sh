#!/usr/bin/env bash
# Builds the system image: OUT/daily.btrfs, one file that is a whole filesystem with
# the system in its subvolume @. Runs as root in an Arch Linux container.
#   image/build.sh OUT
# All Arch packages come from one fixed day (image/date), so the same commit gives the
# same system. CachyOS keeps no archive: its kernel is the newest one, and the exact
# version is written to OUT/packages.txt.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd) out=$(realpath -m "${1:?where to}")
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
root=$work/top/@
mkdir -p "$out" "$root"

"$here/pacman-conf.sh" > "$work/pacman.conf"

# CachyOS's key, by its full fingerprint, kept in the repository.
pacman-key --add "$here/keys/cachyos.asc"
pacman-key --lsign-key "$(<"$here/keys/cachyos.fingerprint")"

mapfile -t packages < <(sed 's/#.*//' "$here/packages" | tr -s ' ' '\n' | grep .)
cp -a --no-preserve=ownership "$here/root/." "$root/" # before the packages: the start-up image is built with our settings
pacstrap -C "$work/pacman.conf" -G -M "$root" "${packages[@]}"
cp -a --no-preserve=ownership "$here/root/." "$root/" # and again: a package may have brought its own

arch-chroot "$root" bash -euo pipefail -s <<'IN'
sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen && locale-gen >/dev/null
echo LANG=en_US.UTF-8 > /etc/locale.conf
echo KEYMAP=us > /etc/vconsole.conf
echo daily > /etc/hostname
printf '[zram0]\ncompression-algorithm = zstd\nzram-size = ram\nswap-priority = 100\n' > /etc/systemd/zram-generator.conf
systemctl enable NetworkManager bluetooth greetd systemd-timesyncd >/dev/null
mkinitcpio -P
passwd -l root >/dev/null # Arch ships root without a password: anyone could sign in
IN
rm -rf "$root"/var/cache/pacman/pkg/* "$root"/var/log/* "$root"/etc/machine-id
touch "$root/etc/machine-id" # empty: the first start makes one

pacman --root "$root" -Q > "$out/packages.txt"
cp "$root"/boot/vmlinuz-linux-cachyos "$out/kernel"
install -m 644 "$root"/boot/initramfs-linux-cachyos.img "$out/initramfs"
echo $(($(stat -c %s "$out/kernel") + $(stat -c %s "$out/initramfs"))) > "$out/boot-size" # for the installer: room on the boot partition
mkfs.btrfs -q -f -L daily --rootdir "$work/top" --subvol default:@ --compress "zstd:${LEVEL:-6}" --shrink "$out/daily.btrfs"

printf 'packages %s\nfiles %s MB\nimage %s MB\nboot files %s MB\n' "$(wc -l < "$out/packages.txt")" \
  "$(du -sxm "$root" | cut -f1)" "$(($(stat -c %s "$out/daily.btrfs") >> 20))" "$(($(<"$out/boot-size") >> 20))" | tee "$out/size.txt"
