#!/usr/bin/env bash
# Starts the image in a virtual machine and looks whether the desktop is really there.
#   tests/start.sh OUT        (as root: it puts a test user into a copy)
# OUT/boot.log is everything the machine said, OUT/screen.png what was on its screen.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
out=$(realpath "${1:?folder of the build}") work=$(mktemp -d)
rm -f "$out/boot.log" "$out/screen.png" "$out"/{launcher,notch}.png; trap 'umount "$work/m" 2>/dev/null || true; rm -rf "$work"' EXIT
cp --sparse=always "$out/liminal.btrfs" "$work/disk"; truncate -s +2G "$work/disk"
mkdir "$work/m"; mount -o loop "$work/disk" "$work/m"; btrfs filesystem resize max "$work/m" >/dev/null
root=$work/m; [ -d "$root/@" ] && root=$root/@
arch-chroot "$root" useradd -m -G wheel,video tester
# Nobody types a password here, so nothing opens the keyring: tester gets one without a lock.
keys="$root/home/tester/.local/share/keyrings"; mkdir -p "$keys"
printf '[keyring]\ndisplay-name=login\nctime=0\nmtime=0\nlock-on-idle=false\nlock-after=false\n' > "$keys/login.keyring"
printf login > "$keys/default"; arch-chroot "$root" chown -R tester: /home/tester; chmod 700 "$keys"
cat > "$root/etc/greetd/config.toml" <<'T'
[terminal]
vt = 1
[default_session]
command = "env WLR_RENDERER_ALLOW_SOFTWARE=1 LIBGL_ALWAYS_SOFTWARE=1 start-umbriel"
user = "tester"
T
"$here/add-look.sh" "$root"; install -m 755 "$here/touchpad.py" "$root/usr/local/bin/touchpad"
umount "$work/m"

kvm=(); [ -w /dev/kvm ] && kvm=(-enable-kvm -cpu host)
qemu-system-x86_64 "${kvm[@]}" -m 4096 -smp 2 -kernel "$out/kernel" -initrd "$out/initramfs" \
  -append "root=/dev/vda rootflags=subvol=@ rw console=ttyS0 systemd.show_status=1" \
  -drive file="$work/disk",format=raw,if=virtio -device virtio-vga -display none \
  -serial file:"$out/boot.log" -qmp unix:"$work/qmp",server,nowait -no-reboot &
machine=$!
heard() { for _ in $(seq 240); do grep -q "TEST $1" "$out/boot.log" 2>/dev/null && break; kill -0 $machine 2>/dev/null || break; sleep 1; done; }
tell() { # each line is one request to the machine
  { echo '{"execute":"qmp_capabilities"}'; cat; } | (while read -r line; do echo "$line"; sleep 0.5; done) |
    socat - UNIX-CONNECT:"$work/qmp" >/dev/null || true
}
press() { for keys; do echo "$keys" | sed -E 's/[a-z_]+/{"type":"qcode","data":"&"}/g; s/\+/,/g; s/.*/{"execute":"send-key","arguments":{"keys":[&]}}/'; done; }
photo() { echo '{"execute":"screendump","arguments":{"filename":"'"$out/$1.png"'","format":"png"}}'; }
heard "notch open"; photo notch | tell
heard press; photo screen | tell
{ press meta_l+spc; echo; press w a l l p; photo launcher; } | grep . | tell
for name in strata ardia zen ytm-rs zapfast galaxybuds; do heard "shows $name\|program $name [MN]"; photo "program-$name" | tell; done
heard "done"; echo '{"execute":"quit"}' | tell
wait $machine 2>/dev/null || true
grep -ao "TEST .*" "$out/boot.log" | tr -d '\r' || echo "TEST: the machine never got that far"

bad=0
# Right of "wallp" there is only glass, and behind it an empty terminal. Letters there are the
# launcher's own, photographed as it opened.
glass=$(python3 -c 'import sys; from PIL import Image
print(max(high - low for low, high in Image.open(sys.argv[1]).convert("RGB").crop((437, 194, 456, 218)).getextrema()))' "$out/launcher.png")
if [ "$glass" -le 12 ]; then echo "ok   clean glass ($glass)"; else echo "BAD  the launcher shows itself in its glass ($glass)"; bad=1; fi
has() { if grep -aqE "TEST $1" "$out/boot.log"; then echo "ok   $1"; else echo "BAD  $1"; bad=1; fi; }
has "umbriel ok"; has "window ok"; has "sidebar ok"; for name in strata ardia zen ytm-rs zapfast galaxybuds; do has "program $name ok"; done; has "keyring: runs"
! grep -a "TEST opener.*MISSING" "$out/boot.log" || bad=1
has "launcher ok"; has "touchpad: readable, keyboard: closed"; has "four fingers: true, short: false"; has "name: Project Liminal"
has "failed services: *.?$"; has "not owned by root: *.?$"
has "tuning: swappiness 180, swap zram0, scheduler lavd, drive kyber, large pages madvise, network bbr"
has "desktop protected: 1073741824 bytes, umbriel in session.slice"
exit $bad
