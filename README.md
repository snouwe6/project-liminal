<img src="docs/media/gallery.webp" width="100%" alt="A gallery wall. A stormy landscape in a gold frame, and beside it a small label: Untitled (Liminal), 2026. Arch Linux on laptop. A desktop that hangs back, so you can look at the picture.">

Project Liminal is an Arch-based system for laptops, built in the open. It is made on one and for one; the installer looks at yours and brings what it needs. The name is a working title; the real one comes later. The wallpaper is the main event. Around it sit a narrow sidebar and a
notch that show up when they have something to say and step aside when they don't.

It is **not ready for daily use**. An early version installs and starts; each change is tested that way. How to try it, and what is missing: [installing](docs/install.md).

## The first room

The installer is meant to look like the system it installs: the notch counts the steps, and every answer becomes a card in the sidebar.
These are drawings, not screenshots. Real ones replace them as the parts are finished.

| | |
|---|---|
| ![Start screen with the words Make it yours](docs/media/installer-1.webp) | ![A map of the drive; the part to use is lit up, the others stay](docs/media/installer-2.webp) |
| ![Switches for wallpapers, browsers and projects to bring along](docs/media/installer-4.webp) | ![Writing the system: 64 percent, with a line for the speed](docs/media/installer-6.webp) |

## What works today

| | |
|---|---|
| **Base** | Arch, with CachyOS's kernel and its packages for processors with AVX2, and the window manager [Umbriel](https://github.com/noctalia-dev/umbriel) |
| **Installing** | One finished image, written in one go: into free space, where the systems you already have stay as they are, or onto a whole drive, which it erases. |
| **Your parts** | The installer finds AMD and NVIDIA graphics and other makers' Wi-Fi, and asks before it adds what they need. Nothing missing, nothing asked. |
| **Tuning** | For a laptop with fast and slow cores and a system drive on USB. Every setting says why it is there and who proved it: [`system/`](system/) |
| **Proof** | Each change is installed in virtual machines: next to two other systems, beside a stand-in for Windows, and onto an empty drive. The others are compared byte for byte, and Liminal is started |

What comes next, in order: [the roadmap](docs/roadmap.md).

## Look around

| Folder | |
|---|---|
| [`system/`](system/) | Our files, laid out as they lie on the drive |
| [`shell/`](shell/) | Sidebar, notch, settings and lock screen, in Quickshell; grown from Pond's |
| [`build/`](build/) | Makes the image and the ISO |
| [`installer/`](installer/) | Puts it on a drive |
| [`iso/`](iso/) | What starts from the stick |
| [`tests/`](tests/) | Virtual machines that install, start and look |
| [`docs/`](docs/) | The rules, the roadmap, the decisions and what was found out |

To build it yourself you need Docker and about 10 GB:

```sh
docker run --rm --privileged -v /dev:/dev -v "$PWD:/w" -w /w archlinux:base-devel bash -c '
  pacman-key --init && pacman-key --populate archlinux
  pacman -Syu --noconfirm --needed arch-install-scripts btrfs-progs archiso grub cmake ninja qt6-declarative networkmanager-qt
  build/recipes.sh out && build/image.sh out && build/iso.sh out'
```

## Standing on

[Omarchy](https://github.com/omacom/omarchy) for getting the small things right, [Ryoku](https://github.com/Ryoku-dev/ryoku) for its care with other people's
drives, [Pond](https://github.com/bflycomputer/pond-interface) for the sidebar and its calm, and [CachyOS](https://github.com/CachyOS) for speed. What was taken
from whom stands in [NOTICE](NOTICE).

On the wall: Albert Bierstadt, *Buffalo Trail: The Impending Storm*, 1869.

GPL-3.0
