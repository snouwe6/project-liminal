#!/usr/bin/env bash
# Does it find what a computer needs beyond the image, and nothing where nothing is needed?
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd) work=$(mktemp -d) bad=0; trap 'rm -rf "$work"' EXIT
is() { if [[ $2 == "$3" ]]; then echo "ok   $1"; else echo "BAD  $1"; printf '  wanted: %s\n  got:    %s\n' "$3" "$2"; bad=1; fi; }
computer() { # processor's maker, then class:vendor of each part
  rm -rf "$work"/{pci,cpu}; mkdir "$work/pci"; echo "vendor_id	: $1" > "$work/cpu"; shift
  local n=0 part
  for part; do mkdir "$work/pci/$((++n))"; echo "0x${part%:*}00" > "$work/pci/$n/class"; echo "0x${part#*:}" > "$work/pci/$n/vendor"; done
}
finds() { PCI=$work/pci CPU=$work/cpu "$here/../system/usr/lib/liminal/drivers" "${1:-find}"; }

computer GenuineIntel 0300:8086 0280:8086 0403:8086
is "the owner's laptop needs nothing" "$(finds)" ""
computer AuthenticAMD 0300:1002 0280:14c3 0200:10ec
is "an AMD laptop" "$(finds)" "AMD processor	amd-ucode
AMD graphics	linux-firmware-amdgpu linux-firmware-radeon vulkan-radeon
MediaTek Wi-Fi	linux-firmware-mediatek"
computer GenuineIntel 0300:8086 0302:10de 0280:14e4
is "a second graphics chip" "$(finds)" "NVIDIA graphics	linux-firmware-nvidia vulkan-nouveau
Broadcom Wi-Fi	linux-firmware-broadcom"
computer GenuineIntel 0300:10de 0403:10de 0300:10de 0280:168c 0280:17cb
is "each thing once, and its sound part is not a graphics chip" "$(finds)" "NVIDIA graphics	linux-firmware-nvidia vulkan-nouveau
Qualcomm Wi-Fi	linux-firmware-atheros"
is "all of them, for the stick" "$(finds all | wc -w)" 9
for p in $(finds all); do sed 's/#.*//' "$here/../build/packages" | grep -qw -- "$p" && is "$p is not in the image already" yes no; done
# archiso takes the right to run from every file its profile does not name.
while read -r file; do
  is "$file can be run from the stick" "$(grep -c "\[\"$file\"\]=\"0:0:755\"" "$here/../iso/profiledef.sh")" 1
done < <(grep -o 'airootfs/usr/[^"]*' "$here/../build/iso.sh" | sed 's/^airootfs//')
exit $bad
