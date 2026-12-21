# Shell memory

Researched 2026-12-21 for phases 4 and 7.

## Published numbers

From alpheus's measurements (one author, real session, PSS):

| Shell | Toolkit | PSS | Covers |
|---|---|---:|---|
| alpheus | Rust, no toolkit | ≈ 12 MB | bar, notifications, OSD, launcher |
| waybar + mako + swayosd | C / GTK | ≈ 53 MB | bar, notifications, OSD |
| Wayle | Rust / GTK4 | ≈ 168 MB | bar, panels |
| ashell + swaync | Rust / iced | ≈ 194 MB | bar, notifications |
| Noctalia 4.7 | Quickshell | ≈ 517 MB | full shell |
| DankMaterialShell | Quickshell | ≈ 537 MB | full shell |
| Caelestia | Quickshell | ≈ 730 MB | full shell |

Source: [alpheus](https://github.com/mornepousse/alpheus), `docs/measurements.md`.

Other data points:

- Omarchy's Quickshell shell: ≈ 280 MB PSS after 46 minutes, in a VM
  ([issue](https://github.com/Rutger505/workstation/issues/3)).
- Noctalia 5 dropped Qt for native C++ and OpenGL ES; reported ≈ 6x less
  memory per monitor (project claim via
  [byteiota](https://byteiota.com/noctalia-5-wayland-desktop-shell-stable-cpp-rewrite/)).
  Repo: `noctalia-dev/noctalia`, MIT.
- Dux (formerly DankMaterialShell) 2.2 replaced Quickshell with its own Qt
  runtime: idle 372 to 224 MiB (project benchmark via
  [Linuxiac](https://linuxiac.com/dux-desktop-2-2-drops-quickshell/)). Part of
  the cost is the Quickshell runtime, not QML alone.
- Quickshell links jemalloc because the QML engine fragments the heap over
  time ([commit](https://git.outfoxxed.me/poz/quickshell/commit/a8506edbb931867d881d5b854f7d15cb74e9086f)),
  so sample after long idle, not only at start.
- Qt's `qmltc` roughly halves QML load time versus `qmlcachegen` on a small
  demo ([Qt blog](https://www.qt.io/blog/benchmark-of-qtquickcompiler-on-low-end-embedded-linux));
  it helps startup, not steady-state memory.

Pond's shell has not been measured. It is ≈ 585 KB of QML plus small C++
plugins, and it starts Python helpers (settings, displays, wallpaper,
Bluetooth) that each cost memory while running.

## Method we will use (from alpheus)

- PSS from `/proc/<pid>/smaps_rollup`, not RSS.
- Release builds only.
- Three runs per case; compare against the previous commit in the same
  sitting, trust deltas over absolutes (±1 MB drift between boots).
- Leak checks on `Anonymous:` across repeated open/close cycles.
- Count idle wake-ups; the target is zero apart from planned timers.
- Cases: 1 and 2 outputs; at start, after 30 minutes idle, after 50
  open/close cycles of sidebar, settings and launcher.
- VMware numbers are valid for CPU-side memory only; GPU memory needs the
  real laptop.
