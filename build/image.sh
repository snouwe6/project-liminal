#!/usr/bin/env bash
# Builds the system: OUT/liminal.btrfs, a whole filesystem in one file with the system in its
# subvolume "@". As root in an Arch Linux container, after build/recipes.sh OUT:  build/image.sh OUT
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

mapfile -t packages < <(sed 's/#.*//' "$repo/build/packages" | tr -s ' ' '\n' | grep .)
# While CachyOS publishes, its servers name packages they don't all have yet: wait and go on.
for try in 1 2 3 4; do
  pacstrap -C "$repo/system/etc/pacman.conf" -G -M "$root" "${packages[@]}" && break
  ((try < 4)) || exit 1
  echo "Try $try failed, again in 3 minutes"; sleep 180
done
# Our own packages, from build/recipes.sh, over the ones of the same name.
pacman --root "$root" --config "$repo/system/etc/pacman.conf" -U --noconfirm "$out"/packages/*.pkg.tar.zst
# --remove-destination: where a package put a link, as for os-release, our file replaces it.
cp -a --no-preserve=ownership --remove-destination "$repo/system/." "$root/"

# The shell. Its QML modules go where Qt looks for them; the one in C++ is built here.
mkdir -p "$root"/usr/share/liminal "$root"/usr/lib/qt6/qml
cp -r --no-preserve=ownership "$repo/shell" "$repo/wallpapers" "$root/usr/share/liminal/"
cp -r "$root"/usr/share/liminal/shell/modules/Liminal "$root/usr/lib/qt6/qml/"
rm -r "$root"/usr/share/liminal/shell/{modules,native}
ln -s /usr/lib/qt6/qml "$root/usr/share/liminal/shell/modules"
cmake -S "$repo/shell/native" -B "$work/native" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr >/dev/null
DESTDIR=$root cmake --build "$work/native" --target install >/dev/null

arch-chroot "$root" bash -euo pipefail -s <<'IN'
if ldd /usr/lib/qt6/qml/Liminal/System/*.so | grep "not found"; then echo "The shell's C++ module can't load"; exit 1; fi
sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen && locale-gen >/dev/null
systemctl enable immortal.service immortal-report.path NetworkManager bluetooth greetd systemd-timesyncd systemd-oomd scx_loader >/dev/null
passwd -l root >/dev/null # Arch ships root without a password: anyone could sign in
mkinitcpio -P
IN
# What other computers need, for the stick: with everything it depends on that is not in the
# image, from the same day, as a package source of its own.
mkdir "$work/drivers"
# shellcheck disable=SC2046 # one word for each package
pacman --root "$root" --config "$repo/system/etc/pacman.conf" --cachedir "$work/drivers" -Sw --noconfirm $("$repo/system/usr/lib/liminal/drivers" all)
rm -f "$work"/drivers/*.sig
repo-add -q "$work/drivers/drivers.db.tar.gz" "$work"/drivers/*.pkg.tar.zst
rm -rf "$out/drivers"; mkdir "$out/drivers"; cp "$work"/drivers/*.pkg.tar.zst "$out/drivers/"
cp "$work/drivers/drivers.db.tar.gz" "$out/drivers/drivers.db"
# Every package was checked with its key just now; the list has their checksums, and the
# installer checks the list.
printf '[options]\nArchitecture = x86_64 x86_64_v3\nSigLevel = Never\n[drivers]\nServer = file:///mnt\n' > "$out/drivers/pacman.conf"

rm -rf "$root"/var/cache/pacman/pkg/* "$root"/var/log/* "$root"/etc/machine-id
touch "$root/etc/machine-id" # empty: the first start makes one

pacman --root "$root" -Q > "$out/packages.txt"
cp "$root"/boot/vmlinuz-linux-cachyos "$out/kernel"
install -m 644 "$root"/boot/initramfs-linux-cachyos.img "$out/initramfs"
cat "$out/kernel" "$out/initramfs" | wc -c > "$out/boot-size" # for the installer: room on the boot partition
mkfs.btrfs -q -f -L liminal --rootdir "$work/top" --subvol default:@ --compress zstd:6 --shrink "$out/liminal.btrfs"

mb() { echo "$(($1 >> 20)) MB"; }
{
  echo "packages    $(wc -l < "$out/packages.txt"), $(grep -c '_v3\|\.1$' "$out/packages.txt" || true) built by CachyOS"
  echo "files       $(du -sxm "$root" | cut -f1) MB"
  echo "image       $(mb "$(stat -c %s "$out/liminal.btrfs")")"
  echo "drivers     $(du -sm "$out/drivers" | cut -f1) MB beside it, for other computers"
  echo "boot files  $(mb "$(<"$out/boot-size")")"
} | tee "$out/size.txt"
