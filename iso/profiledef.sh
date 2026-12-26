#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154
# For Arch's mkarchiso, after its "baseline" profile. UEFI only, like the laptop.
iso_name="liminal"
iso_label="LIMINAL"
iso_publisher="project-liminal"
iso_application="Installer for Liminal"
iso_version="$(<"$profile/version")"
install_dir="arch"
buildmodes=('iso')
bootmodes=('uefi.grub')
pacman_conf="pacman.conf"
airootfs_image_type="erofs"
airootfs_image_tool_options=('-zzstd,level=12')
file_permissions=(["/etc/shadow"]="0:0:400" ["/usr/local/bin/install-liminal"]="0:0:755" ["/usr/lib/liminal/drivers"]="0:0:755")
