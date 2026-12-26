#!/usr/bin/env bash
# Quickshell uses the inside of Qt and has to be built against the very version it runs with; it
# says so itself. When the one from the package source is older than the Qt there, this builds the
# same version again. When it fits, it does nothing.  build/quickshell.sh FOLDER PACMAN.CONF
# FOLDER becomes a package source with the result, or stays empty.
set -euo pipefail
to=$1 conf=$2 kept=/var/cache/liminal; mkdir -p "$to" "$kept/db" "$kept/pkg"
get() { pacman --config "$conf" --dbpath "$kept/db" --cachedir "$kept/pkg" "$@"; }
get -Sy >/dev/null
get -Swdd --noconfirm quickshell >/dev/null
version=$(get -Sp --print-format %v quickshell | tail -1) qt=$(get -Spdd --print-format %v qt6-base | tail -1); qt=${qt%%-*}
package=$(find "$kept/pkg" -name "quickshell-$version-*.zst" | head -1)
bsdtar -xOqf "$package" .BUILDINFO | grep -q "^installed = qt6-base-$qt-" && { echo "Quickshell $version fits Qt $qt"; exit; }

# The commit behind each version, looked at once on both of its hosts. Arch's recipe takes an archive the
# project's server packs anew, and since it packs differently the recipe's checksum no longer fits.
declare -A commits=([0.3.2]=4f508be500dea6e5732cc3d50382a0048b17e7b1)
commit=${commits[${version%%-*}]:-}
[[ $commit ]] || { echo "Quickshell $version does not fit Qt $qt, and its commit is not in build/quickshell.sh yet" >&2; exit 1; }

done=$kept/quickshell-$version-for-$qt
if [[ ! -d $done ]]; then
  echo "Quickshell $version was built for another Qt than $qt: building it again"
  work=$(mktemp -d /var/tmp/quickshell.XXXX); trap 'rm -rf "$work"' EXIT
  pacman -Syu --noconfirm --needed base-devel git >/dev/null
  id builder &>/dev/null || useradd -m builder # makepkg refuses to run as root
  # Arch's own recipe, as it was for this version; CachyOS adds ".1" to the number for its builds.
  tag=$(sed -E 's/(-[0-9]+)\.[0-9]+$/\1/' <<<"$version")
  git clone -q --depth 1 --branch "$tag" https://gitlab.archlinux.org/archlinux/packaging/packages/quickshell.git "$work/recipe"
  chown -R builder "$work"; chmod 755 "$work"
  # shellcheck disable=SC1091,SC2154
  mapfile -t needs < <(source "$work/recipe/PKGBUILD"; printf '%s\n' "${depends[@]}" "${makedepends[@]}")
  pacman -S --noconfirm --needed --asdeps "${needs[@]}" >/dev/null
  # The number of the package it replaces, so that the next real update replaces it in turn.
  (cd "$work/recipe" && sed -i -e "s/^pkgrel=.*/pkgrel=${version##*-}/" -e "s/^sha256sums=.*/sha256sums=(SKIP)/" \
      -e "s|^source=.*|source=(quickshell::git+https://github.com/quickshell-mirror/quickshell#commit=$commit)|" PKGBUILD &&
    runuser -u builder -- env MAKEFLAGS="-j$(nproc)" PKGEXT=.pkg.tar.zst makepkg --nocheck --skippgpcheck > "$kept/quickshell.log" 2>&1) ||
    { tail -30 "$kept/quickshell.log"; exit 1; }
  mkdir "$done.new"; find "$work/recipe" -name 'quickshell-[0-9]*.pkg.tar.zst' -exec cp {} "$done.new/" \;
  mv "$done.new" "$done"
fi
cp "$done"/*.pkg.tar.zst "$to/"
repo-add -q "$to/liminal-build.db.tar.gz" "$to"/*.pkg.tar.zst
