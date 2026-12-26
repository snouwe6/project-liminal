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
pacman_conf="pacman.conf" # build/build.sh makes it from the system's own
airootfs_image_type="erofs"
# Measured on Qt and the icons, 177 MB: level 3 takes 2.5 s for 59 MB, level 12 takes 26 s or more for 54 to 56 MB.
airootfs_image_tool_options=('-zzstd,level=3' '-C65536')
file_permissions=(["/etc/shadow"]="0:0:400" ["/root"]="0:0:750"
  ["/usr/lib/liminal/live"]="0:0:755" ["/usr/lib/liminal/launcher"]="0:0:755" ["/usr/lib/systemd/system-generators/liminal-live"]="0:0:755")
