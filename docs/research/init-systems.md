# Init systems

Researched 2026-12-21 for phase 8.

## Findings

- Arch is systemd-only. The non-systemd Arch family is Artix, which offers
  OpenRC, runit, s6 and dinit and asks for the init in its installer.
  Reports disagree on whether every init ships in every Artix ISO; check
  artixlinux.org before relying on one.
  ([Artix 2026.04](https://androidexperto.com/arch-based-artix-linux-2026-04-released-with-xlibre-as-default-x-server/),
  [2026-08 review](https://distrooftheweek.com/2026/09/16/distro-of-the-week-artix-linux-xfce/),
  [comparison](https://gist.github.com/itachi-re/b1d4853635db01978d1f42f76484c8c6))
- niri supports dinit natively: build with
  `--no-default-features --features dinit,dbus,xdp-gnome-screencast`, and
  `niri-session` then starts niri as a dinit service. Other inits use
  `niri --session`. The AUR has `niri-dinit`.
  ([niri Getting Started](https://github.com/niri-wm/niri/wiki/Getting-Started),
  [niri-dinit](https://aur.archlinux.org/packages/niri-dinit))
- Without systemd-logind, `elogind` provides the same D-Bus API; `seatd` is
  the lighter alternative for wlroots-style compositors.
  ([Void session docs](https://cdimage.debian.org/mirror/voidlinux/docs/config/session-management.html))
- Ryoku ships an experimental Void (glibc, runit) edition with niri, so a
  runit niri desktop has a working precedent.
- Pond's `[pond]` packages assume systemd: `pond-shell` depends on
  `systemd`, `pond-system-optimizations` on `systemd>=256`. In
  `pond-interface`, only `shell/settings/session.py` and
  `lockscreen/session/Shell.qml` call `systemctl`, one file uses
  `timedatectl`, and one talks to `org.freedesktop.login1` (which elogind
  also provides). The shell's systemd use is small and portable.

## What it means

Offering another init needs an Artix base and our own rebuilds of the Pond
packages with the systemd calls swapped. That is why it is phase 8, after we
run our own repo. dinit is the most likely first alternative, because niri
supports it upstream. The installer's init step is reserved in phase 1 so it
slots in later.
