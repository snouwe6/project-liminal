# Decisions

Newest last. Each entry: what, why, and what it rules out. Change a decision
by adding a new entry that replaces it, never by editing an old one.

## 2026-12-21: Build on Butterfly's `[pond]` repo

Use `repo.butterfly.so` (signed, key `B14C6E33AD2B9746842FFD245E3D63FCAA540F08`,
keyring published BSD-3 in `bflycomputer/iso-installer`) for the kernel,
shell, launcher, package manager and tuning. We trust Butterfly's key and
follow their release schedule. We only run our own repo once we patch one of
their packages.

## 2026-12-21: A terminal installer, forked from Ryoku

Pond's installer is graphical and needs working graphics. A TUI in `cage` +
`foot` runs in any VM. Ryoku's installer (`Ryoku-dev/ryoku`, `installation/`)
already has a front-end/back-end split, dry-run mode, stage sentinels, safety
gates and dual-boot handling, so we fork it instead of writing our own. The
installer is GPL-3 as a result.

## 2026-12-21: Limine

Ryoku's bootloader stage is built for Limine and already handles Windows
dual-boot and small ESPs. `[pond]` ships `limine-mkinitcpio-hook` and
`limine-snapper-sync` prebuilt. Rules out Pond's GRUB setup.

## 2026-12-21: Fork Pond's shell and make it premium

`bflycomputer/pond-interface` (BSD-3). Goal: it should feel like the OS the
laptop shipped with. Flow between parts as macOS does, and controls that
clearly invite a press. Grounded in `docs/design/butterfly-research.md`.

## 2026-12-21: Measure memory before choosing a toolkit

Published numbers put Quickshell full shells at roughly 280 to 730 MB PSS,
and Noctalia and Dux both moved off Quickshell to save memory. Pond's own
shell has not been measured. We measure it first, set a budget, and only then
decide on QML, C++ or Rust. Plain C is ruled out: no modern shell to learn
from, and hard for others to read.

## 2026-12-21: Choice is a core value

The installer offers real alternatives. First: AUR or VAUR (or none). Later:
the init system (systemd, runit and others), see phase 8.

## 2026-12-21: Every change is researched and tested

See `AGENTS.md` and `.claude/skills/os-change`.

## 2026-12-21: Import Ryoku's code with its history

`installation/` and `ryoku/i18n/` came in with their 523 commits rather
than as a plain copy, so credit stays exact and later Ryoku fixes can be
merged. The translations module comes along because the TUI uses it about
530 times. Ryoku's compositor module (`ryoku/wm`) was left out; we replace
its three uses with local values when we trim the installer.

## 2026-12-21: A local `ryoku-wm` module instead of Ryoku's seam

The TUI used only the provider names, `ConfigDir`, `GpuPinFile` and
`CompositorPackageSource` from Ryoku's `ryoku/wm`. Those are copied
unchanged into `installation/wm` (the same local-module pattern Ryoku uses
for `installerplan`), so no TUI code or test changed. The module shrinks as
the installer is cut to niri only.
