#!/usr/bin/env bash
# Starts the image in a virtual machine and looks whether the desktop is really there.
#   image/test/boot.sh OUT        (as root: it puts a test user into a copy)
# OUT/boot.log is everything the machine said, OUT/screen.png what was on its screen.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
out=$(realpath "${1:?folder of the build}") work=$(mktemp -d)
rm -f "$out/boot.log" "$out/screen.png"; trap 'umount "$work/m" 2>/dev/null || true; rm -rf "$work"' EXIT
cp --sparse=always "$out/daily.btrfs" "$work/disk"; truncate -s +2G "$work/disk"
mkdir "$work/m"; mount -o loop "$work/disk" "$work/m"; btrfs filesystem resize max "$work/m" >/dev/null
root=$work/m; [ -d "$root/@" ] && root=$root/@
arch-chroot "$root" useradd -m -G wheel,video,input tester
cat > "$root/etc/greetd/config.toml" <<'T'
[terminal]
vt = 1
[default_session]
command = "env WLR_RENDERER_ALLOW_SOFTWARE=1 LIBGL_ALWAYS_SOFTWARE=1 start-umbriel"
user = "tester"
T
"$here/add-look.sh" "$root"
umount "$work/m"

kvm=(); [ -w /dev/kvm ] && kvm=(-enable-kvm -cpu host)
qemu-system-x86_64 "${kvm[@]}" -m 3072 -smp 2 -kernel "$out/kernel" -initrd "$out/initramfs" \
  -append "root=/dev/vda rootflags=subvol=@ rw console=ttyS0 systemd.show_status=1" \
  -drive file="$work/disk",format=raw,if=virtio -device virtio-vga -display none \
  -serial file:"$out/boot.log" -qmp unix:"$work/qmp",server,nowait -no-reboot &
machine=$!
for _ in $(seq 240); do grep -q "TEST done" "$out/boot.log" 2>/dev/null && break; kill -0 $machine 2>/dev/null || break; sleep 1; done
printf '%s\n' '{"execute":"qmp_capabilities"}' '{"execute":"screendump","arguments":{"filename":"'"$out/screen.png"'","format":"png"}}' '{"execute":"quit"}' |
  (while read -r line; do echo "$line"; sleep 1; done) | socat - UNIX-CONNECT:"$work/qmp" >/dev/null || true
wait $machine 2>/dev/null || true
grep "TEST " "$out/boot.log" || echo "TEST: the machine never got that far"
grep -q "TEST umbriel ok" "$out/boot.log" && grep -q "TEST window ok" "$out/boot.log" &&
  grep -qE "TEST failed services: *.?$" "$out/boot.log" && grep -qE "TEST not owned by root: *.?$" "$out/boot.log"
