#!/usr/bin/env bash
# Installs from OUT/liminal.iso onto a drive laid out like the owner's, checks that the other
# systems on it are untouched, and starts what was installed. As root in an Arch container.
#   tests/install.sh OUT
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd) out=$(realpath "${1:?folder of the build}")
work=$(mktemp -d "$out/try.XXXX") loop='' bad=0
trap 'umount -R "$work/m" 2>/dev/null || true; [ -z "$loop" ] || losetup -d "$loop"; rm -rf "$work"' EXIT
mkdir "$work/m"; disk=$work/disk m=$work/m
is() { if [[ $2 == "$3" ]]; then echo "ok   $1"; else echo "BAD  $1"; printf '  wanted: %s\n  got:    %s\n' "$3" "$2"; bad=1; fi; }
attach() { loop=$(losetup -fP --show "$disk"); for _ in $(seq 50); do [ -b "${loop}p4" ] && return; sleep 0.1; done; }
detach() { losetup -d "$loop"; loop=''; }

truncate -s 26G "$disk"
sfdisk -q "$disk" <<'T'
label: gpt
size=512M, type=c12a7328-f81f-11d2-ba4b-00a0c93ec93b, name=ESP
size=1G, type=0fc63daf-8483-4772-8e79-3d69d8477de4, name=nixos
size=512M, type=ebd0a0a2-b9e5-4433-87c0-68b6b72699c7
type=7c3457ef-0000-11aa-aa11-00306543ecac
T
attach
mkfs.fat -F 32 -n ESP "${loop}p1" >/dev/null; mount "${loop}p1" "$m"
mkdir -p "$m"/{EFI/BOOT,EFI/Microsoft/Boot,limine/kernels}
cp /usr/share/limine/BOOTX64.EFI "$m/EFI/BOOT/"
head -c 220M /dev/urandom > "$m/limine/kernels/nixos" # leaves as much room as the owner has
head -c 1M /dev/urandom > "$m/EFI/Microsoft/Boot/bootmgfw.efi"
# The third entry will be ours; a person would choose it with the arrow keys.
printf 'timeout: 2\ndefault_entry: 3\n\n/NixOS\nprotocol: linux\npath: boot():/limine/kernels/nixos\n\n/Windows\nprotocol: efi\npath: boot():/EFI/Microsoft/Boot/bootmgfw.efi\n' > "$m/limine/limine.conf"
cp "$m/limine/limine.conf" "$work/menu"
umount "$m"
mkfs.btrfs -q -L nixos "${loop}p2"; mount "${loop}p2" "$m"; head -c 300M /dev/urandom > "$m/files"; umount "$m"
head -c 512M /dev/urandom > "${loop}p3" 2>/dev/null || true
# Full of old data: the installer leaves out the empty parts of the system, and what lies there
# must never be taken for ours.
head -c 5G /dev/zero | tr '\0' x | dd of="${loop}p4" bs=4M iflag=fullblock status=none
python3 - "${loop}p4" <<'T'
import os, struct, sys
with open(sys.argv[1], "r+b") as f:  # as much of an Apple partition as others look at
    f.write(struct.pack("<QQQHHHH4sI", 1, 1, 1, 1, 0x8000, 0, 0, b"NXSB", 4096) + os.urandom(64 << 20))
T
sync
sums() {
  sha256sum "${loop}p2" "${loop}p3" | sed 's| .*p| p|'
  head -c $((34 * 512)) "$loop" | sha256sum; tail -c $((33 * 512)) "$loop" | sha256sum
  mount -o ro "${loop}p1" "$m"
  (cd "$m" && find . -type f ! -path './liminal/*' ! -name 'limine.conf*' -print0 | sort -z | xargs -0 sha256sum)
  umount "$m"
}
sums > "$work/before"; detach

PYTHONPATH=$here python3 "$here/install.py" install "$out/liminal.iso" "$disk" "$out"

attach
is "every file and table is as it was built" "$(btrfs check --check-data-csum "${loop}p4" >"$out/check.log" 2>&1; echo $?)" 0
is "partition table, btrfs, Windows and boot files untouched" "$(sums)" "$(<"$work/before")"
mount "${loop}p1" "$m"
is "old menu unchanged in front" "$(head -c "$(stat -c %s "$work/menu")" "$m/limine/limine.conf")" "$(<"$work/menu")"
is "one entry added" "$(grep -c '^/Liminal$' "$m/limine/limine.conf")" 1
is "nothing half copied" "$(cd "$m/liminal" && echo *)" "before-initramfs.img before-vmlinuz initramfs.img vmlinuz"
umount "$m"
mount -o subvol=@ "${loop}p4" "$m"; mount -o subvol=@home "${loop}p4" "$m/home"
grep written "$m/var/log/install-liminal.log" | awk '{print $3}' | sort -n | awk '{v[NR]=$1} END {print "speed per second, MB/s: lowest " v[1] ", middle " v[int((NR+1)/2)] ", highest " v[NR]}'
is "no password in the log" "$(grep -c zebra71 "$m/var/log/install-liminal.log" || true)" 0
echo "the word secret in the log: $(grep -i secret "$m/var/log/install-liminal.log" || echo never)"
"$here/add-look.sh" "$m"
# No graphics chip on GitHub's machines: draw in software. Everything else is as installed.
printf 'WLR_RENDERER_ALLOW_SOFTWARE=1\nLIBGL_ALWAYS_SOFTWARE=1\n' >> "$m/etc/environment"
cat > "$m/usr/local/bin/look-more" <<'T'
say "root login: $(passwd -S root | cut -d' ' -f2)"
say "sudo: $(runuser -u tester -- sudo -S -p '' id -un <<<zebra71 2>&1)"
say "home: $(findmnt -no FSROOT /home) owned by $(stat -c %U /home/tester)"
say "size: $(($(df -B1 --output=size / | tail -1) >> 30)) GB"
say "zone: $(readlink /etc/localtime)"
/etc/initcpio/post/boot-partition && say "kernel copy again: ok, efi $(mountpoint -q /efi && echo still mounted || echo free)"
T
"$here/add-update.sh" "$m" | tee "$work/update"; ! grep -q BAD "$work/update" || bad=1
umount -R "$m"; detach

PYTHONPATH=$here python3 "$here/install.py" start - "$disk" "$out"
# Three more starts: the system before the update, which then goes back, what it went back to,
# and the careful start, on the plain drive.
for turn in 2 3 4; do PYTHONPATH=$here python3 "$here/install.py" again - "$disk" "$out/start-$turn.log"; done
cat "$out"/start-[234].log >> "$out/installed.log"
grep -ao "TEST .*" "$out/installed.log" | tr -d '\r'
has() { if grep -aq "TEST $1" "$out/installed.log"; then echo "ok   $1"; else echo "BAD  $1"; bad=1; fi; }
has "immortal: Immortal is on"; has "mounted from: /dev/mapper/system-part4\[/@\] /dev/mapper/system-part4\[/@home\]"; has "its report: .*out for 4"; has "drive errors: 0"; has "pulled: [0-9]* blocks good, desktop 1"
has "sign-in drawn"; has "keyring: kept"; has "lock closed: true"; has "lock open: false"; has "admin refuses a wrong one"; has 'admin: root, window "open":false'; has "umbriel ok"; has "window ok"; has "sidebar ok"; has "root login: L"; has "sudo: root"; has "home: /@home owned by tester"
has "size: 2[34] GB"; has "zone: .*Europe/Paris"; has "kernel copy again: ok, efi free"
has "update: complete, 2 in /@"; has "start 2: 1 in /@before, went back"; has "start 3: 1 in /@"; has "start 4: careful, from /dev/sda4\[/@\], Immortal inactive, 0 failed"
grep -aqE "TEST failed services: *.?$" "$out/installed.log" && echo "ok   no failed services" || { echo "BAD  failed services"; bad=1; }
exit $bad
