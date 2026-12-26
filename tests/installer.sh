#!/usr/bin/env bash
# Quick tests of the installer's parts. Needs jq, no root.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd) work=$(mktemp -d) bad=0; trap 'rm -rf "$work"' EXIT
source "$here/../installer/install-liminal"; set +e
is() { if [[ $2 == "$3" ]]; then echo "ok   $1"; else echo "BAD  $1"; printf '  wanted: %s\n  got:    %s\n' "$3" "$2"; bad=1; fi; }

# The owner's drive, and the stick with Ventoy it is started from.
part() { printf '{"path":"/dev/%s","type":"part","size":%s,"fstype":"%s","label":"%s","parttype":"%s","mountpoints":[%s]}' "$1" "$2" "$3" "$4" "$5" "${6:-null}"; }
esp=c12a7328-f81f-11d2-ba4b-00a0c93ec93b linux=0fc63daf-8483-4772-8e79-3d69d8477de4 ms=ebd0a0a2-b9e5-4433-87c0-68b6b72699c7 apple=7c3457ef-0000-11aa-aa11-00306543ecac
drive() { echo "{\"blockdevices\":[{\"path\":\"/dev/sda\",\"type\":\"disk\",\"model\":\"Tech\",\"children\":[$(part sda1 536870912 vfat ESP $esp),$(part sda2 249462521856 btrfs nixos $linux),$(part sda3 90194313216 ntfs Windows $ms),$1]},
 {\"path\":\"/dev/sdb\",\"type\":\"disk\",\"model\":\"SanDisk\",\"children\":[$(part sdb1 256025911296 exfat Ventoy $ms),$(part sdb2 33554432 vfat VTOYEFI $ms)]}]}"; }
is "only the Apple partition" "$(drive "$(part sda4 171898638336 apfs "" $apple)" | targets | cut -f1,2)" "/dev/sda4	/dev/sda"
is "an earlier Liminal" "$(drive "$(part sda4 171898638336 btrfs liminal $apple)" | targets | cut -f1,2)" "/dev/sda4	/dev/sda"
is "not when in use" "$(drive "$(part sda4 171898638336 apfs "" $apple '"/mnt"')" | targets)" ""
is "not when too small" "$(drive "$(part sda4 9000000000 apfs "" $apple)" | targets)" ""
is "not another Linux" "$(drive "$(part sda4 171898638336 btrfs home $linux)" | targets)" ""
# The lists above are written by hand; this is what lsblk itself says, on any computer with a drive.
is "lsblk hangs partitions under their drive" "$(drives | jq '[.blockdevices[] | select(.type == "part")] | length')" 0
is "its boot partition" "$(drive "$(part sda4 171898638336 apfs "" $apple)" | boot_partition /dev/sda)" "/dev/sda1"

# Whole drives: never the stick, never one that is in use in any way.
disk() { printf '{"blockdevices":[{"path":"/dev/nvme0n1","type":"disk","size":%s,"model":"Quick","mountpoints":[null]%s}]}' "$1" "${2:+,\"children\":[$2]}"; }
big=500107862016
is "an empty drive" "$(disk $big | whole_drives)" "/dev/nvme0n1	/dev/nvme0n1	$big	Quick	empty"
is "says what is on it" "$(disk $big "$(part nvme0n1p1 1000 vfat ESP $esp),$(part nvme0n1p2 $big ntfs Windows $ms),$(part nvme0n1p3 $big ext4 "" $linux)" | whole_drives | cut -f5)" "ESP, Windows, ext4"
is "not when one partition is mounted" "$(disk $big "$(part nvme0n1p1 $big ext4 "" $linux '"/run/archiso/bootmnt"')" | whole_drives)" ""
is "not the stick with Ventoy, whose image is mounted from a layer above" "$(disk $big '{"path":"/dev/nvme0n1p1","type":"part","size":9,"mountpoints":[null],"children":[{"path":"/dev/mapper/ventoy","type":"dm","mountpoints":["/run/archiso/bootmnt"]}]}' | whole_drives)" ""
is "not a drive that is mounted itself" "$(disk $big | sed 's/\[null\]/["[SWAP]"]/' | whole_drives)" ""
is "not a small one" "$(disk 9000000000 | whole_drives)" ""
is "partition 2 of a drive" "$(nth /dev/sda 2) $(nth /dev/nvme0n1 2) $(nth /dev/mmcblk0 1)" "/dev/sda2 /dev/nvme0n1p2 /dev/mmcblk0p1"
mkdir -p "$work/own"; echo limine > "$work/BOOTX64.EFI"; LIMINE=$work bring_limine "$work/own"
is "its own Limine, where every computer looks" "$(cat "$work/own/EFI/BOOT/BOOTX64.EFI")" limine
is "and a menu to add to" "$(menu_file "$work/own")" "$work/own/limine/limine.conf"

# The menu.
mkdir -p "$work/limine"; printf 'timeout: 4\nremember_last_entry: yes\n/NixOS\n//Version 1\nprotocol: linux\npath: boot():/k\n/Windows\nprotocol: efi\npath: boot():/w.efi' > "$work/limine/limine.conf"
cp "$work/limine/limine.conf" "$work/before"
is "finds the menu" "$(menu_file "$work")" "$work/limine/limine.conf"
usb=$'ID_BUS=usb\nID_SERIAL=Maker_Disk_0123-0:0\nID_SERIAL_SHORT=0123' plain="root=LABEL=liminal nompath"
waits="immortal=Maker_Disk_0123-0:0 root=/dev/mapper/system-part4 dont_del_part_nodes"
is "a USB drive may be pulled out" "$(root_words /dev/sda4 <<<"$usb")" "$waits"
is "a built-in drive starts plainly" "$(root_words /dev/nvme0n1p4 <<<$'ID_BUS=nvme\nID_SERIAL=x\nID_SERIAL_SHORT=x')" "$plain"
is "so does one without a number of its own" "$(root_words /dev/sda4 <<<$'ID_BUS=usb\nID_SERIAL=Maker_Disk')" "$plain"
chip() { rm -rf "$work/pci"; mkdir -p "$work/pci/0"; echo "0x$1" > "$work/pci/0/vendor"; echo "0x$2" > "$work/pci/0/device"; }
chip 8086 46a8; is "the newer driver for the chip it was tried on" "$(PCI=$work/pci graphics_words)" "i915.force_probe=!46a8 xe.force_probe=46a8"
chip 10de 2684; is "nothing for another chip" "$(PCI=$work/pci graphics_words)" ""
is "nothing without one" "$(PCI=$work/none graphics_words)" ""
add_entry "$work/limine/limine.conf" "$waits" "xe.force_probe=46a8"
is "the graphics words, not in the careful start" "$(grep -c "xe.force_probe=46a8" "$work/limine/limine.conf")" 2
is "the normal start and the earlier system wait" "$(grep -c "^cmdline: $waits " "$work/limine/limine.conf")" 2
is "the careful start does not" "$(grep -A7 'careful start$' "$work/limine/limine.conf" | grep -c "^cmdline: $plain ")" 1
is "old menu kept in front" "$(head -c "$(stat -c %s "$work/before")" "$work/limine/limine.conf")" "$(cat "$work/before")"
is "one new entry" "$(grep -c '^/Liminal$' "$work/limine/limine.conf")" 1
is "the way back starts the earlier system" "$(grep -A5 '^/Liminal, before' "$work/limine/limine.conf" | grep -cE 'before-vmlinuz|before-initramfs|subvol=@before ')" 3
is "starts on a line of its own" "$(grep -c '^path: boot():/w.efi$' "$work/limine/limine.conf")" 1
is "copy of the old one" "$(cat "$work/limine/limine.conf.before-liminal")" "$(cat "$work/before")"
cp "$work/limine/limine.conf" "$work/once"; add_entry "$work/limine/limine.conf" "$waits"
is "twice changes nothing" "$(cat "$work/limine/limine.conf")" "$(cat "$work/once")"
is "copy stays the first" "$(cat "$work/limine/limine.conf.before-liminal")" "$(cat "$work/before")"
mkdir -p "$work/EFI/BOOT"; touch "$work/EFI/BOOT/limine.conf"
is "Limine's own order" "$(menu_file "$work")" "$work/EFI/BOOT/limine.conf"

for n in sam a_b x-1; do good_name "$n"; is "name $n" $? 0; done
for n in "" Sam 1a root "a b" 'x;y' ../x; do good_name "$n"; is "no name '$n'" $? 1; done
is "zone by city" "$(ZONES=$work/z; mkdir -p "$work/z/Europe"; touch "$work/z/Europe/Paris" "$work/z/UTC"; ZONES=$ZONES zone paris)" "Europe/Paris"
is "unknown zone" "$(ZONES=$work/z zone nowhere)" ""
if (cd "$here" && python3 -B -m doctest machine.py); then echo "ok   the test machine reads codes that arrive in two pieces"; else echo "BAD  the test machine"; bad=1; fi
# The live system must keep the stick: our image lies on it, beside the live system.
if grep -h "^ *linux " "$here"/../iso/grub/*.cfg | grep -qv "copytoram=n"; then echo "BAD  a menu entry lets go of the stick"; bad=1; else echo "ok   every menu entry keeps the stick"; fi
exit $bad
