#!/usr/bin/env bash
# Builds the packages no source has ready: our own recipes in build/recipes, and those of the AUR
# named in build/programs, into OUT/packages.
# As root in an Arch Linux container:  build/recipes.sh OUT
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd) out=$(realpath -m "${1:?where to}")/packages
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
mkdir -p "$out"; id builder &>/dev/null || useradd -m builder # makepkg refuses to run as root
cp -r "$repo/build/recipes" "$work/recipes"
while read -r name commit _; do
  git clone -q "https://aur.archlinux.org/$name.git" "$work/recipes/$name"
  git -C "$work/recipes/$name" checkout -q "$commit"
done < <(grep -v '^#' "$repo/build/programs")
for recipe in "$work"/recipes/*/; do
  name=$(basename "$recipe"); cp -r "$recipe" "$work/$name"
  # shellcheck disable=SC1090,SC1091,SC2154
  mapfile -t needs < <(source "$work/$name/PKGBUILD"; printf '%s\n' "${depends[@]}" "${makedepends[@]}")
  pacman -S --noconfirm --needed --asdeps "${needs[@]}" >/dev/null
  chown -R builder "$work"; chmod 755 "$work"
  (cd "$work/$name" && runuser -u builder -- env MAKEFLAGS="-j$(nproc)" makepkg --nocheck >"$work/$name.log" 2>&1) ||
    { tail -40 "$work/$name.log"; exit 1; }
  rm -f "$work/$name"/*-debug-*.pkg.tar.zst
  cp "$work/$name"/*.pkg.tar.zst "$out/"
done
ls -l "$out"
