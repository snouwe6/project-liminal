#!/usr/bin/env bash
# Prepares the installed system at folder $1 for a real update: a small package source inside it
# with version 2 of a package it has as version 1. Then four starts: update, earlier system, back, and the careful one.
set -euo pipefail
m=$1; work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
package() { # name version folder
  mkdir -p "$work/p/usr/share/$1"; echo "${2%-*}" > "$work/p/usr/share/$1/version"
  printf 'pkgname = %s\npkgver = %s\npkgdesc = test\nbuilddate = 1\nsize = 2\narch = any\n' "$1" "$2" > "$work/p/.PKGINFO"
  bsdtar -C "$work/p" --zstd -cf "$3/$1-$2-any.pkg.tar.zst" .PKGINFO usr; rm -r "$work/p"
}
# First with the real sources: one package of CachyOS and one of Arch, signatures checked.
arch-chroot "$m" pacman -Syddw --noconfirm --cachedir /tmp libpulse archlinux-wallpaper >"$work/real" 2>&1 &&
  echo "ok   real packages are trusted" || { tail -15 "$work/real"; echo "BAD  real packages are not trusted"; }
mkdir -p "$m/srv/test"
package liminal-test 1-1 "$m/srv"; package liminal-test 2-1 "$m/srv/test"
for keys in archlinux-keyring cachyos-keyring; do
  package $keys "$(arch-chroot "$m" pacman -Q $keys | cut -d' ' -f2)" "$m/srv/test"
done
repo-add -q "$m/srv/test/test.db.tar.gz" "$m"/srv/test/*.pkg.tar.zst
printf '[options]\nArchitecture = auto\nSigLevel = Never\nLocalFileSigLevel = Never\n[test]\nServer = file:///srv/test\n' > "$m/etc/pacman.conf"
arch-chroot "$m" pacman -U --noconfirm /srv/liminal-test-1-1-any.pkg.tar.zst >/dev/null
echo 'tester ALL=(ALL) NOPASSWD: /usr/lib/liminal/update-system' > "$m/etc/sudoers.d/zz-test"

cat > "$m/usr/local/bin/look-common" <<'T'
say() { echo "TEST $*" > /dev/ttyS0; }
here() { echo "$(cat /usr/share/liminal-test/version) in $(findmnt -no FSROOT /)"; }
choose() { mount /efi; sed -i "s/^default_entry:.*/default_entry: $1/" /efi/limine/limine.conf; umount /efi; sync; }
T
# First start, at the end of tests/look: update, and choose the earlier system for the next start.
cat > "$m/usr/local/bin/look-last" <<'T'
. /usr/local/bin/look-common
runuser -u tester -- liminal update <<<y > /tmp/update 2>&1 || tail -30 /tmp/update > /dev/ttyS0
say "update: $(cat "$XDG_RUNTIME_DIR/liminal-update"), $(here)"
touch /home/updated; choose 5
T
# The other three starts.
cat > "$m/usr/local/bin/look-back" <<'T'
#!/bin/bash
. /usr/local/bin/look-common
if [[ $(findmnt -no FSROOT /) == /@before ]]; then
  before=$(here)
  /usr/lib/liminal/before back > /dev/ttyS0 2>&1 && say "start 2: $before, went back"
  choose 3
elif grep -q "immortal=" /proc/cmdline; then
  say "start 3: $(here)"; choose 4
else
  say "start 4: careful, from $(findmnt -no SOURCE /), Immortal $(systemctl is-active immortal.service), $(systemctl --failed --quiet | wc -l) failed"
fi
systemctl poweroff
T
chmod 755 "$m/usr/local/bin/look-back"
printf '[Unit]\nConditionPathExists=/home/updated\n[Service]\nExecStart=/usr/local/bin/look-back\n[Install]\nWantedBy=multi-user.target\n' > "$m/etc/systemd/system/look-back.service"
arch-chroot "$m" systemctl enable look-back.service 2>/dev/null
