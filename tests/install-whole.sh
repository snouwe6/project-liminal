#!/usr/bin/env bash
# Installs from OUT/liminal.iso onto an empty drive and starts it, with a firmware that knows
# nothing of it. As root in an Arch container, beside tests/install.sh:
#   tests/install-whole.sh OUT
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd) out=$(realpath "${1:?folder of the build}")
work=$(mktemp -d "$out/whole.XXXX") loop='' bad=0
trap 'umount -R "$work/m" 2>/dev/null || true; [ -z "$loop" ] || losetup -d "$loop"; rm -rf "$work"' EXIT
mkdir "$work/m"; disk=$work/empty m=$work/m
truncate -s 24G "$disk"
PYTHONPATH=$here python3 "$here/install.py" whole "$out/liminal.iso" "$disk" "$out"

loop=$(losetup -fP --show "$disk"); for _ in $(seq 50); do [ -b "${loop}p2" ] && break; sleep 0.1; done
sfdisk -l "$loop"
mount -o subvol=@ "${loop}p2" "$m"
cp "$m/var/log/install-liminal.log" "$out/install-whole-inside.log"
"$here/add-look.sh" "$m"
cat > "$m/usr/local/bin/look" <<'L'
#!/bin/bash
for _ in $(seq 180); do ls /run/user/*/sign-in-shown >/dev/null 2>&1 && break; sleep 0.5; done
sleep 2
{ ls /run/user/*/sign-in-shown >/dev/null 2>&1 && drawn="sign-in drawn"
  /etc/initcpio/post/boot-partition && copied="kernel copy again ok"
  echo "TEST start whole: ${drawn:-no sign-in}, from $(findmnt -no SOURCE /), $(($(df -B1 --output=size / | tail -1) >> 30)) GB, ${copied:-no kernel copy}, $(systemctl --failed --no-legend --plain | wc -l) failed"
} > /dev/ttyS0
systemctl poweroff
L
printf 'WLR_RENDERER_ALLOW_SOFTWARE=1\nLIBGL_ALWAYS_SOFTWARE=1\n' >> "$m/etc/environment"
umount "$m"; losetup -d "$loop"; loop=''

PYTHONPATH=$here python3 "$here/install.py" again - "$disk" "$out/start-whole.log"
said=$(grep -ao "TEST start whole: .*" "$out/start-whole.log" | tr -d '\r'); echo "$said"
for want in "sign-in drawn" "system-part2\[/@\]" "2[12] GB" "kernel copy again ok" "0 failed"; do
  if grep -q "$want" <<<"$said"; then echo "ok   $want"; else echo "BAD  $want"; bad=1; fi
done
exit $bad
