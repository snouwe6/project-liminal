# The plain ISO

Plan of 2026-12-26 for step 2 of [daily.md](daily.md), agreed with the owner: the ISO first, without Pond's interface and without their apps. They get it
"when everything works".

## What it must do, and how that is proved
`image/test/install.sh` does all of this in a virtual machine whose drive is laid out like the owner's: boot partition with Limine, a btrfs system, a
Windows partition, an Apple partition, all behind USB.

| | Proof |
|---|---|
| The ISO starts with UEFI | the installer's first question appears |
| It offers the Apple partition and nothing else | the list in the test; `image/test/installer.sh` with the owner's real layout |
| The rest of the drive stays the same | checksums before and after: partition table, btrfs and Windows partitions, every file on the boot partition except the menu |
| The old entries stay in the menu, the default does not change | comparison of the menu file |
| The installed system starts from that menu | the test signs in with the name and password it typed, and Umbriel shows a window |
| `sudo` works, root has no password-free login | asked inside the machine |

## Decisions
- **One partition is written, the partition table is never touched** (daily.md). It keeps the type "Apple APFS" in the table; Linux goes by the content.
- **The kernel lives on the system partition** as on any Arch, and is copied to `/daily` on the shared boot partition after every change
  (`/etc/initcpio/post`). Limine cannot read btrfs. Copy first, rename after, so a half-written kernel is never started.
- **Room for NixOS:** a NixOS version takes up to 105 MB there. The installer stops if less than 110 MB would be left.
- **The menu entry uses the name of the filesystem** (`root=LABEL=daily`), so it can also stand in the NixOS settings: NixOS writes the menu anew at every
  rebuild and would drop an entry it does not know.
- **Writing is one `dd` with large direct writes**, not Omarchy's writer. The image is already compressed inside btrfs, so there is nothing to unpack on the
  way and many threads have nothing to do. The checksum of the whole image is read before anything is erased, which also puts it into memory: the stick
  cannot hold up the drive. The speed of every second goes into the log.
- **Text questions only.** The look comes with step 3 of the daily.
- **No unattended mode.** An ISO that can erase without asking is one typing mistake away from doing it. The test types the answers.

## Files
| | |
|---|---|
| `image/iso/` | profile for Arch's `mkarchiso`: packages, start menu, our files |
| `image/iso/airootfs/usr/local/bin/install-daily` | the installer |
| `image/build-iso.sh` | puts the image and the profile together |
| `image/root/etc/initcpio/post/boot-partition` | copies the kernel |
| `image/test/installer.sh` | quick tests of the installer's parts, without root |
| `image/test/install.sh`, `machine.py` | the whole way in a virtual machine |

## Can go wrong
Wrong partition: only two kinds are offered, shown with size and content, and `ERASE` is typed. Drive pulled out while writing: the menu entry is written last,
so the old systems start as before. Boot partition full: checked before erasing. Ventoy: tested separately.

## Not in it
Wi-Fi in the installer (nothing is downloaded), bringing data along, choosing other partitions, the protection against pulling the drive out (`immortal`).
