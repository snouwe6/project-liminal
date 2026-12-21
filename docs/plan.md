# Plan

The working name is `untitled-os`. The name, theme and purpose are decided in
phase 9, on purpose: they should come from what the system turns out to be.

## What we are building

An Arch-based operating system that feels like it shipped with the laptop. It
starts from Butterfly's Pond (its packages, kernel and shell), installs through
a terminal installer forked from Ryoku, and is shaped by research instead of
taste alone. Three ideas run through every phase:

- **Choice.** The installer offers real alternatives: AUR or VAUR, and later
  the init system.
- **Light.** Low memory use is a budget we measure, not a hope.
- **Evidence.** Every tweak names its reason, its source and the test that
  shows it works. See `AGENTS.md`.

## Decisions so far

The full log, with reasons, is in `docs/decisions.md`.

| Area | Decision |
|---|---|
| Desktop packages | Butterfly's signed `[pond]` repo, not rebuilt by us (for now) |
| Installer | Fork of Ryoku's Go TUI + bash backend (GPL-3) |
| Bootloader | Limine |
| Shell | Fork of Pond's QML shell (BSD-3), measured before any rewrite |
| Shell rewrite, if needed | C++ (Noctalia 5 as model) or Rust (alpheus as model), never plain C |
| AUR | Installer offers VAUR, AUR or none |
| Builds | GitHub Actions builds the ISO; memory is checked in CI later |

## Phases

Each phase ends with something that can be tested. Each step inside a phase
follows the loop in `.claude/skills/os-change`: research, propose, agree,
change one thing, test, record.

### Phase 0: Foundation (this commit)

- Repository, `AGENTS.md`, this plan, the decision log.
- Project skills that keep the working rules in front of every session.
- The Butterfly design research imported into `docs/design/`.

Done when: a fresh session in this repo can read where we are and what comes
next without this conversation.

### Phase 1: Fork the installer

1. Research: what Ryoku's installer depends on outside `installation/`.
   Done, see `docs/research/ryoku-installer-deps.md`.
2. Import Ryoku's `installation/` with its git history, credited, GPL-3 kept.
   Done, together with `ryoku/i18n/`; see `NOTICE`.
3. CI that builds and tests the installer on every change. Done
   (`.github/workflows/installer.yml`). First run, 2026-12-21: i18n and the
   backend syntax check pass. Two expected failures: the TUI cannot build
   because `ryoku/wm` was not imported, and installerplan fails only in
   tests that read Ryoku's Void and Fedora package tables. The cuts below
   fix both; the tests' expectations are not loosened to get there.
4. Cut what we will not ship, one area per commit: replace `ryoku/wm` with
   local values, then the graphical bridge, the Void, NixOS, Fedora and
   "universal" paths, the CachyOS layer, offline mode, dracut, and the
   compositor picker (niri only).
   - `ryoku/wm` replaced by `installation/wm` (2026-12-21). The TUI now
     builds and vets in CI. Its tests still fail, for the same reason as
     installerplan's: the code looks for Ryoku's Void and Fedora package
     tables (`apps.go` panics without them). The Void/Fedora cut is next.
   - Void removed (2026-12-21). CI: TUI 201 passed, 0 failed (was 18
     passed, then a crash). installerplan 10 passed, 6 failed; all six
     read Fedora's tables. Fedora is next.
   - Fedora removed (2026-12-21), with `ResolveEdition` and the
     package-source lookup in `installation/wm`. CI fully green for the
     first time: TUI 201/201, installerplan 13/13 (16 before, minus 3
     Fedora-only tests), i18n 5/5. NixOS and universal are next.
   - Removed on 2026-12-21, CI green after each: the graphical installer
     (Shinkigen) and the TUI's bridge mode; NixOS and universal; the
     CachyOS edition; dracut and the Void/NixOS VM tests. TUI 152/152,
     installerplan 13/13.
   - Kept for now: the Arch "Gaming with CachyOS" layer (a user choice;
     open question whether it can sit next to Butterfly's repo).
   - Waiting on step 5: offline mode and the niri-only compositor picker
     both change the bash backend, which CI only syntax-checks today.
5. Bring in Ryoku's backend tests (`tests/install-*.sh` at their repo root)
   so the dry-run matrix guards the backend too.
   - Done 2026-12-21: 20 Arch tests with their 83 commits (Ryoku 464667a9).
     CI baseline: 13 passed, 6 failed. Causes: Ryoku's package lists
     (`system/packages`, 3 tests), Ryoku's repo key (2), Ryoku's
     `ryoget` downloader (1). Each needs a decision, not a quick fix.
6. Keep every test green after every cut.

Done when: `ryoku-tui` builds, its unit tests pass, and a dry-run install
walks every stage, all in CI.

### Phase 2: The live ISO

1. An archiso profile based on Ryoku's (releng-based): `cage` + `foot` + the
   TUI, software rendering, so it runs in any VM without 3D.
2. Butterfly's keyring trusted in the build so `[pond]` packages verify.
3. GitHub Actions builds the ISO and uploads it.
4. A QEMU boot test in CI, modelled on Ryoku's `tests/install-vm.py`.

Done when: CI produces an ISO that boots to the installer in QEMU.

### Phase 3: A real install

1. Rewrite the deploy stage to install Arch plus the Pond desktop from
   `[pond]` (`linux-pond`, `pond-shell`, `pond-launcher`, `pond-pm`,
   `pond-system-optimizations`, ...), with systemd.
2. Limine through Ryoku's bootloader stage; `limine-snapper-sync` and
   `limine-mkinitcpio-hook` come prebuilt from `[pond]`.
3. The AUR step: install `paru` from `[pond]`, then point it at VAUR or the
   AUR, or skip it, by the user's choice.
4. CI installs into a QEMU disk and checks the result.

Done when: CI installs end to end and the installed system boots to a login.

### Phase 4: Measure the baseline

1. A measurement script: PSS from `smaps_rollup` for every shell process,
   three runs, 1 and 2 outputs, at start, after 30 minutes idle and after
   repeated open/close cycles (method from alpheus, see
   `docs/research/shell-memory.md`).
2. Baseline of stock Pond in VMware (graphics memory needs the real laptop).
3. The same script in CI against a headless compositor, with a budget that
   fails the build.

Done when: we have a baseline table and CI enforces a budget.

### Phase 5: External USB drive tuning

Each candidate tweak (I/O scheduler, mount options, Btrfs settings, swap and
zram, write caching, UAS) gets a short research note and an `fio` benchmark
on a USB drive before and after. Only tweaks that measurably help, and do not
risk data on a surprise unplug, ship.

Done when: every shipped tweak has a note and a benchmark result.

### Phase 6: The premium shell

Fork `pond-interface` and work through `docs/design/backlog.md` one item at a
time: flow between parts (the file as meeting point, as macOS does with
downloads), controls that show they can be pressed, edge-to-edge targets,
contrast that adapts to the wallpaper, reduced motion, motion and radius
tokens. Every item cites its research and keeps the memory budget.

Done when: the backlog items we chose for 1.0 are in, each with its test.

### Phase 7: Toolkit decision

Use the phase 4 and 6 numbers. If the QML shell fits the budget, keep it. If
not, rewrite the heaviest piece first, in C++ or Rust, and measure again.

### Phase 8: Init system choice

Research so far (`docs/research/init-systems.md`): Arch is systemd-only,
Artix offers OpenRC, runit, s6 and dinit, niri supports dinit natively, and
Ryoku ships an experimental runit edition on Void. Pond's packages depend on
systemd, so this phase needs our own rebuilt packages on an Artix base. The
installer step is designed in phase 1 so this can be added without a rewrite.

### Phase 9: Identity

Name, theme, purpose, branding, wallpapers and the open font that replaces
Pond's proprietary Gramercy.

### Phase 10: Release

Our own signing key and repo for anything we patch, Secure Boot signing,
release notes, and a public repo if wanted.

## Open questions

- Repo stays private until phase 10 unless decided otherwise.
- Does niri's headless test backend work outside niri's own tests (phase 4)?
