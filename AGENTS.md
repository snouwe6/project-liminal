# Working on this

Read [docs/mandate.md](docs/mandate.md) first: what the owner wants, and their rules. Then [docs/roadmap.md](docs/roadmap.md) for the current round.

## Before a change
1. **Look at the others**, in their code and not only their README: Omarchy, Ryoku, Pond; then CachyOS; then the web. How does it work, what does a person do with
   it, what else does it touch? Omarchy's comments often name the bug a line was written for.
2. **Name the reason and the proof**: a test that fails now and passes after.
3. **Smallest step first.** One concern per commit.

## Code
- Short and plain. If a line needs a clever trick, look for another way.
- A comment says why, in one or two sentences, and who proved it. Never what the line does.
- Defaults live in `/usr`, a person's own settings in `/etc` and their home. No update writes there.
- One place for each fact: package sources in `system/etc/pacman.conf`, packages in `build/packages`, colours and sizes in the shell's theme.

## Looks and words
- The skill `os-design`. Everything a person sees goes through it: windows, texts, error messages, this repository's pages.
- Pictures are looked at before anything is called done.

## Commits
`[area] What changed`, then why, then `Test:` with what proved it. Areas: system, build, iso, installer, shell, tests, docs, ci. Push after every finished piece.

Nothing private goes in here: no names, addresses, data places or logs from a real machine.

## Seeing it
`nix develop ./tools/studio -c tools/studio/shot.sh OUT [steps.sh]` starts the shell in an Umbriel without a screen and takes pictures, in seconds. The same
happens for the whole system in `tests/start.sh`, in minutes.
