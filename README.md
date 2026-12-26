<img src="docs/media/gallery.webp" width="100%" alt="A gallery wall. A stormy landscape in a gold frame, and beside it a small label: Untitled (Liminal), 2026. Arch Linux on laptop. A desktop that hangs back, so you can look at the picture.">

Project Liminal is a Linux system for a laptop, carried by its touchpad. Windows stand side by side in one row, and three fingers pull the row
along. A notch at the upper edge holds everything else. The name is a working title.

It **cannot be installed yet**. It starts from a stick, changes nothing on the computer, and has only run in virtual machines so far.

![A terminal on the left and the settings on the right, both see-through, with the gap between them near the middle and a stormy painting behind](docs/media/row-held.webp)
*The row, held between two windows by three fingers.*

## The idea

> Two fingers move what is in a window. Three move the place. Four hold the window.

No title bars, no windows on top of each other, no panel. Black, greys and dots; red only when something is wrong. The painting is what you look at.

| | |
|---|---|
| ![Settings in the middle of the row](docs/media/row.webp) | ![The notch, opened to live pictures of two windows](docs/media/windows.webp) |
| One window in use, its neighbours dimmed | Every open window, live, in the notch |

## What is there

| | |
|---|---|
| **The row** | Three fingers, Meta+Left and Meta+Right, or a click on a neighbour. A question goes along with its window; a film is left alone |
| **The notch** | The time, and what programs have to say. Pull it down, or press Meta: programs and search, windows, controls, messages, the month |
| **One look** | The same black, the same letters in files, settings, terminal, lock and sign-in |
| **Underneath** | Arch with CachyOS's kernel and packages for processors with AVX2; KDE's KWin and services on Wayland; our own shell in Quickshell |

## What is missing

- Installing, and starting from a drive. In the notch: Wi-Fi and Bluetooth at a glance, brightness, tray icons.
- Four fingers that carry a window, and three that bring the notch from anywhere: [the touchpad](docs/touchpad.md).
- A real laptop. How three fingers feel, nobody knows until then.

## Try it

There is no download yet. This builds it in an Arch container, on any Linux with systemd (`systemd-nspawn`), and needs about 15 GB. The first
time, `ARCH_BOOTSTRAP` names Arch's [bootstrap archive](https://archlinux.org/download/), `archlinux-bootstrap-x86_64.tar.zst`:

```sh
sudo ARCH_BOOTSTRAP=/path/to/archive build/arch build/build.sh out   # makes out/liminal.iso, about 1.8 GB
sudo build/arch tests/boot.sh out                                    # starts it in a virtual machine and asks it 104 things
```

Do not run `build/build.sh` straight on an Arch you use: it trusts CachyOS's key there, adds a user and updates packages. The ISO needs a
processor with AVX2, UEFI, and Secure Boot switched off.

## Look around

| Folder | |
|---|---|
| [`iso/`](iso/) | The system: packages, settings, and the row in `airootfs/usr/share/kwin/scripts` |
| [`shell-v1/`](shell-v1/) | The notch |
| [`build/`](build/) | Makes the ISO |
| [`tests/`](tests/) | Virtual machines that start it, touch it and look |
| [`docs/`](docs/) | [Where it stands](docs/v1.md), [the notch](docs/notch.md), [the touchpad](docs/touchpad.md) |

`shell/`, `system/` and `installer/` are an earlier system on another window manager. They are kept, not used.

## Standing on

[NIHIL](https://github.com/poligle/Nihil-Shell) for the look, [Karousel](https://github.com/peterfajdiga/karousel) for the row, [Darkly](https://github.com/Bali10050/Darkly)
for the programs, [Omarchy](https://github.com/omacom/omarchy) for getting the small things right, [Ryoku](https://github.com/Ryoku-dev/ryoku) for its care with other
people's drives, and [CachyOS](https://github.com/CachyOS) for speed. What was taken from whom stands in [NOTICE](NOTICE).

On the wall: Albert Bierstadt, *Buffalo Trail: The Impending Storm*, 1869.

GPL-3.0
