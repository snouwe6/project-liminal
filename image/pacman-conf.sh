#!/usr/bin/env bash
# Prints the pacman settings for the image and for the ISO.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
day=$(<"$here/date")
# The lists always come from the archive, so the day decides the versions. The packages
# themselves come from a fast mirror where it still has that version (CacheServer).
cat <<CONF
[options]
Architecture = x86_64
ParallelDownloads = 8
DisableDownloadTimeout
SigLevel = Required DatabaseOptional
[core]
CacheServer = https://geo.mirror.pkgbuild.com/\$repo/os/\$arch
Server = https://archive.archlinux.org/repos/$day/\$repo/os/\$arch
[extra]
CacheServer = https://geo.mirror.pkgbuild.com/\$repo/os/\$arch
Server = https://archive.archlinux.org/repos/$day/\$repo/os/\$arch
[cachyos]
Server = https://mirror.cachyos.org/repo/\$arch/\$repo
CONF
