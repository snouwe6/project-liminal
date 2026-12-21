# Upstreams

Where our pieces come from, and what we learned about each. Researched
2026-12-21.

## Butterfly (Pond)

- GitHub org `bflycomputer`: `pond-interface` (QML shell, BSD-3),
  `package-manager` (`pm`, Rust, BSD-3), `pond-pkgbuilds` (PKGBUILDs, mostly
  inherited from CachyOS), `iso-installer` (archiso + QML installer, BSD-3),
  `vicinae` (launcher fork, GPL-3), `vaur`.
- Package repo: `Server = https://repo.butterfly.so/x86_64`, `SigLevel = Required`,
  key `B14C6E33AD2B9746842FFD245E3D63FCAA540F08`, keyring files
  `archiso/keyrings/pond.gpg` and `pond-trusted` in `iso-installer`.
- Relevant packages in `[pond]` (2026-12-21): `linux-pond` 7.3.9,
  `linux-pond-lts` 6.18.68, `pond-shell` 0.3.1, `pond-launcher`, `pond-pm`,
  `pond-lockscreen`, `pond-screenshot`, `pond-wallpaper`,
  `pond-system-optimizations`, `pond-fish-config`, `pond-snapper-support`,
  `paru`, `yay`, `limine-mkinitcpio-hook`, `limine-snapper-sync`,
  `ttf-onest`, `ttf-advent-pro`. `niri` and `quickshell` come from Arch.
- `pond-shell` installs the niri config into `/etc/skel` and starts the shell
  with `spawn-sh-at-startup "qs -c pond-shell"` from
  `/usr/share/pond-interface/config/niri/shell/config.kdl`.
- Pond's own installer downloads a prebuilt root filesystem instead of
  running pacstrap.
- The title font Pond Gramercy is proprietary and is not ours to ship.

## Ryoku

- `Ryoku-dev/ryoku`, GPL-3, Arch-based, ≈ 2,400 stars.
- `installation/`: `tui/` (Go, Bubble Tea v2), `backend/` (bash
  `ryoku-install` + one file per stage in `lib/`), `iso/` (archiso, releng
  based), `shinkigen/` (graphical installer, we drop it), `tests/`.
- Contract: the TUI passes `RYOKU_*` variables to the backend;
  `RYOKU_DRYRUN=1` runs every stage without touching a disk; stages print
  `@@RYOKU_STEP` sentinels; success prints `@@RYOKU_DONE`.
- Live session: `cage` + `foot` + `ryoku-tui`, software rendering.
- Safety gates: live medium hidden, typed `ERASE` for wiping a disk with
  partitions, "alongside" listed first, Secure Boot blocks review.
- `AGENTS.md` and `docs/development.md` hold their working rules; rule 10,
  "verify against the source, not against the plan", is one we adopt.

## VAUR

- `bflycomputer/vaur`. Drop-in AUR replacement: `AurUrl = https://vaur.butterfly.so`
  in `paru.conf`, or `yay --aururl https://vaur.butterfly.so --aurrpcurl https://vaur.butterfly.so/rpc --save`.
- Recipes are screened by LLMs, ≈ 750 packages removed, recipes up to a day
  behind the AUR.

## Others to learn from

- Omarchy (Arch + Hyprland, opinionated defaults).
- CachyOS (kernel and tuning; Pond's tuning is CachyOS-Settings).
- Artix (init choice), Void (runit).
- Noctalia 5 (native C++ shell), alpheus (Rust shell, measurement method).

## Our import of Ryoku

- 2026-12-21: `installation/` and `ryoku/i18n/` imported from `main` at
  `464667a9d5c856095e02a0a58a7a942e9d2aec9e`, 523 commits, authors kept.
- Method: a bare clone of Ryoku, then
  `git fast-export --signed-tags=strip --signed-commits=strip --tag-of-filtered-object=drop --reencode=yes refs/heads/main -- -- installation ryoku/i18n | git fast-import`
  into an empty repo, then a merge with `--allow-unrelated-histories`.
  (`fast-export` needs the doubled `--` before the paths.)
- Check: `git rev-parse main:installation` and `main:ryoku/i18n` matched
  upstream (`4713524`, `9ef293f`).
- Syncing later: the export is deterministic, so re-running it on a newer
  Ryoku `main` reproduces the same commit ids for the old history, and
  merging the result brings in only the new commits.
- On Windows the repo needs `git config core.longpaths true`.

## Backend tests import (2026-12-21)

- Source: Ryoku-dev/ryoku `tests/`, commit 464667a9 (Ryoku main had not moved
  since the installer import).
- Taken: the 20 `tests/install-*.sh` that cover the Arch backend, 83 commits,
  blobs checked identical to upstream. Left out: Void, NixOS, universal,
  edition-parity and the VM-only chainload test.
- Method: a blobless bare clone, one batched fetch of only those files' blobs,
  then the same path-limited `fast-export | fast-import` and an unrelated-
  histories merge as the installer import. They keep Ryoku's root `tests/`
  layout so their `$root/installation/backend` paths still resolve.
