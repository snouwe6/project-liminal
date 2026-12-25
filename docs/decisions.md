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

## 2026-12-25: A development daily first

A system the owner can live in comes before a good one: problems show up faster in daily use. The design is `docs/daily.md`. It takes the shortest
road through phases 1 to 6 and postpones the rest.

## 2026-12-25: Umbriel instead of niri

Replaces "niri only". The owner prefers it; it lays out windows in scrolling columns as niri does and reports them, so Pond's shell can be ported.

## 2026-12-25: Keep Quickshell, do not measure first

Replaces "Measure memory before choosing a toolkit". The owner has used Pond for a while and is content with about 1 GB for the idle system. The shell is made
as light as it can be, in QML.

## 2026-12-25: Write a finished image

Replaces installing packages one by one. Omarchy's image writer (MIT) puts a ready filesystem on the partition in one go. Ryoku's disk handling stays.

## 2026-12-25: The installer is graphical again

Partly replaces "A terminal installer": the owner likes the look of Pond's installer and wants it mixed with Ryoku's. The text screens stay as fallback.

## 2026-12-25: systemd stays; no encryption

The base is Arch with the CachyOS kernel. Phase 8 (other init systems) is dropped. The owner does not want the drive encrypted.

## 2026-12-25: The first install goes into the Apple partition

NixOS stays beside it as the way back. Private data comes from the daily backup on the owner's server and never enters the image or GitHub.

## 2026-12-25: A notch beside the sidebar

The owner's own addition to Pond: a notch that fits the EliteBook's screen and does what the sidebar does not. It is their existing `island` program, not a new part
of the QML shell, so it stays light and the two do not depend on each other.

## 2026-12-25: Our own launcher, in Quickshell

Neither Pond's launcher (a fork of Vicinae) nor the island's program picker. The look to aim for is Vicinae's compact mode. Until it exists, the first daily
uses the island's picker. Open: whether the launcher opens out of the notch, and whether the notch itself then stays the Rust island.

## 2026-12-26: The installer's look comes right after the plain ISO

Before the apps and before Pond's interface on Umbriel. Pond's calm (wallpaper over the whole screen, one glass panel) with Ryoku's clear steps, in the same
glass, corners and movement as the sidebar and the notch. The owner sees pictures before anything is built. The plain text installer stays underneath as the
engine, and as the fallback without graphics.
