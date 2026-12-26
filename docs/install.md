# Installing the early version

This is a first look, not a system to rely on. It has the desktop, a terminal and the settings, and no browser yet.
The installer is plain text; the drawn one comes later.

**It installs into an Apple (macOS) partition or an earlier Liminal, and offers nothing else.** What is in that
partition is gone afterwards. The other partitions and the partition table stay as they are.

## What it needs

- A processor with AVX2 (Intel since 2013, AMD since 2015), started through UEFI, with Secure Boot off.
- Limine as the boot menu, already on the drive.
- That Apple partition, 20 GB or more, and about 190 MB free on the boot partition.

## Steps

1. Copy the ISO onto a Ventoy stick, or write it to a stick of its own.
2. Start the computer from the stick and choose *Install Liminal*.
3. Choose the partition. Check its size: only a number you type counts, anything else stops.
4. Type a name, a password twice, and the nearest big city for the time.
5. Type `ERASE`. Until then nothing has been written.
6. Press Enter at the end, take the stick out, and choose *Liminal* in the boot menu.

If the screen stays black, choose *Liminal, careful start*. The old boot menu is kept beside the new one as
`limine.conf.before-liminal`.

**NixOS writes its boot menu anew at every rebuild.** Put the entry into `boot.loader.limine.extraEntries` as well,
or Liminal disappears from the menu.

## First steps inside

| Keys | |
|---|---|
| Super + Space | find and start programs, windows, settings; sums |
| Super + K | all shortcuts |
| Super + Enter | terminal |
| Super + , | settings |
| Super + S | fold the sidebar |
| four fingers down, or Super + Shift + S | open the notch: music, volume, brightness, devices |
| Super + Shift + F, Super + Shift + B | files, browser |
| Super + W | close a window |

`liminal` in the terminal shows what else can be asked for.

## Not there yet

- A drive that hangs on a cable may slip out: the system waits and goes on when it is back. This is new and was only tried in a virtual machine, so **don't unplug it on purpose**. "Liminal, careful start" runs without it.
- `liminal update` brings new versions of all packages, but not yet of Liminal's own desktop: for that, install again.
- Tested in virtual machines only, not on a real computer yet, and not from a Ventoy stick.
