# Working on this

Read [docs/v1.md](docs/v1.md) first: where it stands. Then [docs/touchpad.md](docs/touchpad.md) and [docs/notch.md](docs/notch.md): what is being built. Where
[docs/mandate.md](docs/mandate.md) and [docs/roadmap.md](docs/roadmap.md) disagree with them, they are older and don't count. `shell/`, `system/` and `installer/`
belong to that older system: kept, not used.

## Before a change
1. **Look at the others**, in their code and not only their README: Omarchy, Ryoku, Pond; then CachyOS; then the web. How does it work, what does a person do with
   it, what else does it touch? Omarchy's comments often name the bug a line was written for.
2. **Name the reason and the proof**: a test that fails now and passes after.
3. **Smallest step first.** One concern per commit.

## Code
- Short and plain. If a line needs a clever trick, look for another way.
- A comment says why, in one or two sentences, and who proved it. Never what the line does.
- Defaults live in `/usr`, a person's own settings in `/etc` and their home. No update writes there.
- One place for each fact: package sources in `iso/airootfs/etc/pacman.conf`, packages in `iso/packages.x86_64`, colours and sizes in `shell-v1/Look.qml`.

## Looks and words
- The skill `os-design`. Everything a person sees goes through it: windows, texts, error messages, this repository's pages.
- Pictures are looked at before anything is called done.

## Commits
`[area] What changed`, then why, then `Test:` with what proved it. Areas: system, build, iso, installer, shell, tests, docs, ci. Push after every finished piece.

Nothing private goes in here: no names, addresses, data places or logs from a real machine.

## Seeing it
`tests/try.py OUT STEPS` starts the ISO that was built last, puts this folder's files in with `restart()`, and runs a small Python file of steps: a try in a minute,
without a new ISO. `tests/pages.py`, `tests/look.py` and `tests/row.py` work there too. `tests/boot.sh OUT` asks a finished ISO everything, in about three minutes.
