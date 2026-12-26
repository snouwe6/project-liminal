#!/usr/bin/env bash
# Darkly, the look of programs and window frames, from its own source: neither Arch nor CachyOS has it.
# Built again whenever KWin or Qt change, since a window frame made for another one would not load.
# build/darkly.sh FOLDER PACMAN.CONF     adds the package to the package source in FOLDER
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
to=$1 conf=$2 kept=/var/cache/liminal; mkdir -p "$to" "$kept/db" "$kept/pkg"
version=0.6.3 release=2 sum=e4242eed5ec08e982a96b08ae309d992236398ed23142420b23d984483556e8c # the AUR's recipe has the same
get() { pacman --config "$conf" --dbpath "$kept/db" --cachedir "$kept/pkg" "$@"; }
get -Sy >/dev/null
made_for=$(get -Spdd --print-format %v qt6-base kwin kdecoration | tail -3 | paste -sd_ | tr : .)
done=$kept/darkly-$version-$release-for-$made_for
if [[ ! -d $done ]]; then
  echo "building Darkly $version for $made_for"
  work=$(mktemp -d /var/tmp/darkly.XXXX); trap 'rm -rf "$work"' EXIT
  pacman -Syu --noconfirm --needed base-devel >/dev/null
  id builder &>/dev/null || useradd -m builder # makepkg refuses to run as root
  needs=(kdecoration qt6-declarative kcoreaddons kcmutils kcolorscheme kconfig kguiaddons kiconthemes kwindowsystem frameworkintegration libplasma)
  pacman -S --noconfirm --needed --asdeps "${needs[@]}" cmake extra-cmake-modules >/dev/null
  # Without its KWin effect (the floating title bar): that one finds its way around KWin's check of
  # versions, and says itself that KWin crashes when something does not fit.
  cat > "$work/PKGBUILD" <<P
pkgname=darkly
pkgver=$version
pkgrel=$release
pkgdesc="A modern style for Qt programs, without its KWin effect"
url=https://github.com/Bali10050/Darkly
arch=(x86_64)
license=(GPL-2.0-or-later)
depends=(${needs[*]})
source=("\$url/archive/refs/tags/v$version.tar.gz")
sha256sums=($sum)
prepare() { patch -d Darkly-$version -p1 < "\$startdir/darkly-corners.patch"; } # rounds the top of a window without a title bar
build() {
  cmake -B out -S Darkly-$version -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr -DBUILD_TESTING=OFF -DBUILD_QT5=OFF -DBUILD_QT6=ON -DWITH_KWIN_EFFECT=OFF
  cmake --build out
}
package() { DESTDIR="\$pkgdir" cmake --install out; rm -rf "\$pkgdir/usr/lib/cmake"; }
P
  cp "$here/darkly-corners.patch" "$work/"; chown -R builder "$work"; chmod 755 "$work"
  (cd "$work" && runuser -u builder -- env CMAKE_BUILD_PARALLEL_LEVEL="$(nproc)" PKGEXT=.pkg.tar.zst makepkg > "$kept/darkly.log" 2>&1) ||
    { tail -30 "$kept/darkly.log"; exit 1; }
  mkdir "$done.new"; cp "$work"/darkly-[0-9]*.pkg.tar.zst "$done.new/"; mv "$done.new" "$done"
fi
cp "$done"/*.pkg.tar.zst "$to/"
repo-add -q "$to/liminal-build.db.tar.gz" "$to"/darkly-*.pkg.tar.zst
