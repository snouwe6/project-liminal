# untitled-os

An Arch-based operating system built on Butterfly's Pond, with a terminal
installer forked from Ryoku. The name is a placeholder until phase 9.

Read these first, in order:

- `docs/plan.md`: what we are building, the phases, and where we are.
- `docs/decisions.md`: what has been decided and why.
- `docs/research/`: what we found before deciding. `upstreams.md` maps where
  every piece comes from.
- `docs/design/`: the design research and the backlog for the shell.

## Rules

**First read [docs/mandate.md](docs/mandate.md)**: what the owner wants, and their five rules.

1. **Research before every change.** Always look at how Omarchy does it: many
   people use it, and it gets the small things right. Before a phase, a change or even a small
   feature, search the web and GitHub for existing implementations and
   community projects that might help, even a little. Write what you find in
   `docs/research/`. The `os-research` skill says how.
2. **No change without a reason and a test.** A tweak names the problem, the
   evidence (a source, a benchmark, a paper), and the test that shows it
   works. Nothing random, nothing "because it is usually done". The
   `os-change` skill is the loop.
3. **Verify against the source, not against the plan** (adopted from Ryoku).
   Check a package with `pacman -Si`, a repo with its API, a build with its
   own bytes, before acting on a claim and again before calling it proof.
4. **Small and readable.** One concern per change and per file. Never fix
   everything at once. Comment the why, not the what. Someone new should be
   able to read any file.
5. **Write like the upstream.** Code forked from Ryoku follows Ryoku's
   conventions; code forked from Pond follows Pond's. Our own twist goes on
   top, not in place of their structure.
6. **Decide one thing at a time, with the owner.** Propose with reasons,
   wait for agreement, then record it in `docs/decisions.md`.
7. **Credit and licences.** Keep upstream history and licence files. The
   installer is GPL-3 (Ryoku); the shell fork is BSD-3 (Pond). Never ship
   Pond's proprietary Gramercy font.

## Map

| Path | Purpose |
|---|---|
| `image/` | The system image: `date` (the day its packages are from), `packages`, `root/` (our files), `build.sh`; `iso/` and `build-iso.sh` for the ISO with the plain installer (`docs/plain-iso.md`); `test/` |
| `docs/` | Plan, decisions, research, design |
| `.claude/skills/` | Project skills that carry these rules into every session |
| `installation/` | The installer, forked from Ryoku (GPL-3): `tui/` (Go), `backend/` (bash), `iso/`, `tests/` |
| `tests/` | Ryoku's installer backend tests, imported with history (GPL-3); CI runs every `install-*.sh` |
| `ryoku/i18n/` | Ryoku's translation module, which the installer's TUI needs (GPL-3) |
| `NOTICE` | Where each folder came from and its licence |

More folders arrive with each phase; add each one to this map when it does.
