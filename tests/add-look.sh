#!/usr/bin/env bash
# Puts the self-check into the system at folder $1; it runs at the next start.
set -euo pipefail
install -m 755 "$(dirname "$0")/look" "$1/usr/local/bin/look"
printf '[Service]\nExecStart=/usr/local/bin/look\n[Install]\nWantedBy=graphical.target\n' > "$1/etc/systemd/system/look.service"
arch-chroot "$1" systemctl enable look.service 2>/dev/null
arch-chroot "$1" systemctl set-default graphical.target >/dev/null 2>&1
