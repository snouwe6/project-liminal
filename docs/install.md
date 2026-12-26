# Installing the early version

> **About an earlier system.** What counts now stands in [v1.md](v1.md), which cannot be installed yet.

This is a first look, not a system to rely on. The installer is plain text; the drawn one comes later.

## Where it can go

The installer lists the places it found on your computer, and only those.

| Place | What happens to the rest |
|---|---|
| **Free space** on a drive, 20 GB or more in one piece | The other partitions stay as they are. Liminal brings its own boot menu, with Windows in it. |
| **A whole drive** that is not in use | Everything on it is erased. You type `ERASE ALL` for this one. |
| **An Apple partition or an earlier Liminal**, on a drive that starts with Limine | The other partitions stay as they are. Your boot menu gets three new lines at the end. |

To make free space beside Windows, open *Disk Management* there, choose the C: drive and *Shrink Volume*.
Liminal does not shrink Windows itself. Back up what you can't lose first, as before any installation.

One Liminal per computer: it refuses a second one, because the two would be mixed up.

## What it needs

- A processor with AVX2 (Intel since 2013, AMD since 2015).
- A start through UEFI, with Secure Boot off. Both are in the computer's settings, usually behind F2, F10 or Delete.
- For free space: a drive with a GPT partition table, as Windows 11 has.

## Steps

1. Copy the ISO onto a Ventoy stick, or write it to a stick of its own.
2. Start the computer from the stick and choose *Install Liminal*.
3. Choose the place. Check its size and name: only a number you type counts, anything else stops.
4. Type a name, a password twice, and the nearest big city for the time.
5. If your computer has parts that need more, such as AMD graphics, it lists them and asks.
6. It repeats what will happen and names a word to type. Until you type it nothing has been written.
7. Press Enter at the end, take the stick out, and choose *Liminal* in the boot menu.

If something fails while it installs into free space, it gives the free space back.

NVIDIA cards start with the free driver, nouveau. NVIDIA's own is not on the stick.

If the screen stays black, choose *Liminal, careful start*. The old boot menu is kept beside the new one as
`limine.conf.before-liminal`.

**Does a NixOS write your boot menu? It does so anew at every rebuild.** Put Liminal's entries into `boot.loader.limine.extraEntries` as well,
or Liminal disappears from it.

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
- Tested in virtual machines only, not on a real computer yet, and not from a Ventoy stick. Nobody has tried it with a real AMD or NVIDIA card.
