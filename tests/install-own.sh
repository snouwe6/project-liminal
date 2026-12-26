#!/usr/bin/env bash
# Installs from OUT/liminal.iso with a boot menu of its own and starts it. As root in an Arch
# container, beside tests/install.sh:
#   tests/install-own.sh whole OUT    onto an empty drive, with a firmware that knows nothing of it
#   tests/install-own.sh beside OUT   into the free space beside a Windows, which stays as it is
set -euo pipefail
way=$1 here=$(cd "$(dirname "$0")" && pwd) out=$(realpath "${2:?folder of the build}")
work=$(mktemp -d "$out/$way.XXXX") loop='' bad=0 n=2
trap 'umount -R "$work/m" 2>/dev/null || true; [ -z "$loop" ] || losetup -d "$loop"; rm -rf "$work"' EXIT
mkdir "$work/m"; disk=$work/$way m=$work/m firmware=''
is() { if [[ $2 == "$3" ]]; then echo "ok   $1"; else echo "BAD  $1"; printf '  wanted: %s\n  got:    %s\n' "$3" "$2"; bad=1; fi; }
attach() { loop=$(losetup -fP --show "$disk"); for _ in $(seq 50); do [ -b "${loop}p$1" ] && return; sleep 0.1; done; }
detach() { losetup -d "$loop"; loop=''; }
windows() { sha256sum "${loop}p1" "${loop}p2" | sed 's| .*p| p|'; sfdisk -d "$loop" | grep -E "^${loop}p[12] |^label-id" | sed "s|$loop||"; }

truncate -s 26G "$disk"
if [[ $way == beside ]]; then
  n=4 firmware=$work/firmware # remembers the start entry the installer makes
  sfdisk -q "$disk" <<'T2'
label: gpt
size=260M, type=c12a7328-f81f-11d2-ba4b-00a0c93ec93b, name="EFI system partition"
size=1G, type=ebd0a0a2-b9e5-4433-87c0-68b6b72699c7, name="Basic data partition"
T2
  attach 2
  mkfs.fat -F 32 -n SYSTEM "${loop}p1" >/dev/null; mount "${loop}p1" "$m"
  mkdir -p "$m"/EFI/{Microsoft/Boot,Boot}
  head -c 1M /dev/urandom | tee "$m/EFI/Microsoft/Boot/bootmgfw.efi" > "$m/EFI/Boot/bootx64.efi"
  umount "$m"; head -c 1G /dev/urandom > "${loop}p2" 2>/dev/null || true
  sync; windows > "$work/before"; detach
fi
PYTHONPATH=$here python3 "$here/install.py" "$way" "$out/liminal.iso" "$disk" "$out" $firmware

attach $n; sfdisk -l "$loop"
if [[ $way == beside ]]; then
  is "Windows and its boot partition are untouched" "$(windows)" "$(<"$work/before")"
  mount -o ro "${loop}p3" "$m"
  is "Windows is in the menu" "$(grep -c "^path: guid($(blkid -s PARTUUID -o value "${loop}p1")):/EFI/Microsoft/Boot/bootmgfw.efi$" "$m/limine/limine.conf")" 1
  is "but Liminal starts by itself" "$(grep -m1 '^/' "$m/limine/limine.conf")" "/Liminal"
  umount "$m"
fi
mount -o subvol=@ "${loop}p$n" "$m"
install -m 644 "$m/var/log/install-liminal.log" "$out/install-$way-inside.log"
if [[ $way == whole ]]; then
  is "what the AMD processor needs was put in" "$([ -s "$m/boot/amd-ucode.img" ] && echo yes)" yes
  is "nothing of the stick's package list stays" "$(find "$m/var/lib/pacman/sync" -name 'drivers*')" ""
fi
"$here/add-look.sh" "$m"
cat > "$m/usr/local/bin/look" <<'L'
#!/bin/bash
for _ in $(seq 180); do ls /run/user/*/sign-in-shown >/dev/null 2>&1 && break; sleep 0.5; done
sleep 2
{ ls /run/user/*/sign-in-shown >/dev/null 2>&1 && drawn="sign-in drawn"
  /etc/initcpio/post/boot-partition && copied="kernel copy again ok"
  echo "TEST start own: ${drawn:-no sign-in}, from $(findmnt -no SOURCE /), $(($(df -B1 --output=size / | tail -1) >> 30)) GB, ${copied:-no kernel copy}, $(systemctl --failed --no-legend --plain | wc -l) failed"
} > /dev/ttyS0
systemctl poweroff
L
printf 'WLR_RENDERER_ALLOW_SOFTWARE=1\nLIBGL_ALWAYS_SOFTWARE=1\n' >> "$m/etc/environment"
umount "$m"; detach

PYTHONPATH=$here python3 "$here/install.py" again - "$disk" "$out/start-$way.log" $firmware
said=$(grep -ao "TEST start own: .*" "$out/start-$way.log" | tr -d '\r'); echo "$said"
for want in "sign-in drawn" "system-part$n\[/@\]" "2[1-4] GB" "kernel copy again ok" " 0 failed"; do
  if grep -q "$want" <<<"$said"; then echo "ok   $want"; else echo "BAD  $want"; bad=1; fi
done
exit $bad
