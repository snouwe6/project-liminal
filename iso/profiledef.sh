#!/usr/bin/env bash
# shellcheck disable=SC2034
# For Arch's mkarchiso, after its "baseline" profile. UEFI only, like the laptop.
iso_name="liminal"
iso_label="LIMINAL"
iso_publisher="project-liminal"
iso_application="Liminal, to try and to install"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="arch"
buildmodes=('iso')
bootmodes=('uefi.grub')
pacman_conf="airootfs/etc/pacman.conf" # the system's own: it is built from where it updates from
airootfs_image_type="erofs"
airootfs_image_tool_options=("-zzstd,level=${PACK:-12}") # PACK=1 while trying things: bigger, and much sooner done
file_permissions=(["/etc/shadow"]="0:0:400" ["/root"]="0:0:750")
