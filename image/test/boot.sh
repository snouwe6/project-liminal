#!/usr/bin/env bash
# Starts the image in a virtual machine and looks whether the desktop is really there.
#   image/test/boot.sh OUT        (as root: it puts a test user into a copy)
# OUT/boot.log is everything the machine said, OUT/screen.png what was on its screen.
set -euo pipefail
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
cat > "$root/usr/local/bin/look" <<'T'
#!/bin/bash
export XDG_RUNTIME_DIR=/run/user/1000
say() { echo "TEST $*" > /dev/ttyS0; }
for _ in $(seq 90); do
  for s in "$XDG_RUNTIME_DIR"/wayland-[0-9]; do [ -S "$s" ] && export WAYLAND_DISPLAY=${s##*/}; done
  screens=$(runuser -u tester -- timeout 2 umbriel subscribe outputs 2>/dev/null | head -1)
  [[ $screens == *'"enabled":true'* ]] && break
  sleep 1
done
[[ $screens == *'"enabled":true'* ]] && say "umbriel ok" || say "umbriel MISSING"
runuser -u tester -- umbriel msg spawn kitty >/dev/null 2>&1
for _ in $(seq 20); do windows=$(runuser -u tester -- timeout 2 umbriel subscribe windows 2>/dev/null | head -1); [[ $windows == *kitty* ]] && break; sleep 1; done
[[ $windows == *kitty* ]] && say "window ok" || say "window MISSING"
say "failed services: $(systemctl --failed --no-legend --plain | cut -d' ' -f1 | tr '\n' ' ')"
say "not owned by root: $(find / /etc /usr /var -xdev -maxdepth 1 ! -user root | head -5 | tr '\n' ' ')"
say "memory in use: $(awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END {print int((t-a)/1024)}' /proc/meminfo) MB"
say "start: $(systemd-analyze 2>/dev/null | head -1)"
journalctl -b -p warning --no-pager -o cat | tail -60 > /dev/ttyS0
sleep 3; say done
T
chmod +x "$root/usr/local/bin/look"
printf '[Service]\nExecStart=/usr/local/bin/look\n[Install]\nWantedBy=graphical.target\n' > "$root/etc/systemd/system/look.service"
arch-chroot "$root" systemctl enable look.service 2>/dev/null
arch-chroot "$root" systemctl set-default graphical.target >/dev/null 2>&1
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
