---
name: os-research
description: Research step for untitled-os. Use before starting any phase, change, tweak or new feature in this repo, however small, and whenever a choice depends on facts about packages, upstream code, hardware or design. Finds existing implementations and community projects first and writes the findings to docs/research.
---

# Research before building

The owner's rule: before every phase and every change, search for what already
exists. The more existing structure we build on, the better the result.

## Steps

1. **Name the question.** One sentence: what are we about to build or change,
   and what would we need to know to do it well?
2. **Check what we already know.** Read `docs/research/` and `docs/decisions.md`
   for the topic. Do not repeat research that is still current.
3. **Search wide, then deep.**
   - The web: the official docs (Arch Wiki, niri wiki, Qt and Quickshell docs,
     the tool's own docs), then community projects, issues and forum threads.
   - GitHub: how Ryoku, Pond (`bflycomputer`), Omarchy, CachyOS, Artix and
     other popular distros solve the same thing. Read their code, not only
     their READMEs (`gh api repos/OWNER/REPO/contents/PATH`).
   - Include long shots: a project with a small chance of helping still goes
     in the note.
4. **Verify against the source.** Confirm load-bearing facts with one cheap
   check each: `pacman -Si` or the repo database for packages, the GitHub API
   for code, the file itself for a config value. A README is not the code.
5. **Write the note.** Add or update `docs/research/<topic>.md`:
   - the date
   - findings, each with its source as a link
   - what is a project's own claim versus independently measured
   - what it means for us, in a short closing section
6. **Report to the owner** in plain words, with the sources, and propose the
   next step. Do not start building in the same breath unless the owner has
   already agreed.

## Quality bar

- Prefer primary sources and code over blog posts and aggregators.
- Say when sources disagree, and which one you trust and why.
- Mark unverified claims as unverified.
