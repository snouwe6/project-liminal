---
name: os-change
description: The change loop for untitled-os. Use whenever you are about to edit code, configuration, packages or the ISO in this repo, from a one-line tweak to a whole phase step. Enforces research, a stated reason, owner agreement, one small change, a test, and a record.
---

# Making a change

Every change, however small, goes through this loop.

## The loop

1. **Find the step.** Locate it in `docs/plan.md` (or `docs/design/backlog.md`
   for shell work). If it is not there, propose adding it first.
2. **Research.** Run the `os-research` skill for this change.
3. **Propose.** Tell the owner, in plain words:
   - the problem, and how we know it is a problem
   - the change, and the evidence it helps (source or measurement)
   - the test that will show it works
   - what it costs (memory, complexity, licence)
4. **Agree.** Wait for the owner's yes. A yes covers this change only.
5. **Change one thing.** The smallest change that does the job. One concern
   per commit. Follow the style of the code around it (Ryoku's conventions in
   installer code, Pond's in shell code).
6. **Test.** Run the test you named. Keep the existing tests green. For
   installer code, the backend's dry-run (`RYOKU_DRYRUN=1`) and the Go tests;
   for performance claims, a before-and-after measurement.
7. **Record.**
   - A decision goes in `docs/decisions.md` (new entry, never edit old ones).
   - Research goes in `docs/research/`.
   - Tick the plan or backlog item.
8. **Commit.** Subject: `[area] what changed`, 72 characters or fewer, no
   trailing period. Areas: `docs`, `installer`, `iso`, `shell`, `system`,
   `ci`, `tooling`. The body says why, and names the test that passed.

## Never

- Bundle unrelated fixes into one change.
- Add a tweak because it is popular, without evidence it helps here.
- Report something as working before its test has run.
- Push, publish or create anything outward-facing without the owner's yes.
