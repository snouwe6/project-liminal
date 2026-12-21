---
name: os-design
description: Design guidance for untitled-os's desktop shell (the Pond fork). Use when changing anything a user sees or touches: the sidebar, panels, launcher, lock screen, motion, colours, type, hover and press states, or how parts of the desktop hand off to each other.
---

# Designing the shell

The goal: the desktop should feel like the OS the laptop shipped with.
Premium, calm, and obviously interactive where it is interactive.

## Before designing

1. Read `docs/design/backlog.md` and find the item. New ideas become a
   backlog row first, with the evidence column filled.
2. Read the matching part of `docs/design/butterfly-research.md`: Pond's
   tokens (type scale, colours, radii, motion curves), its weak spots, and
   the papers with their DOIs.
3. Run the `os-research` skill: how do macOS, Ryoku (its Lithic design
   language in `docs/lithic/`), Material, Fluent and Adwaita handle the same
   thing?

## Principles

- **Interactive things look interactive.** A control shows solidity and
  responds at once to hover and press (Chang & Ungar 1993). Pond's pattern is
  instant-in, fade-out hover; keep it unless research says otherwise.
- **Parts flow into each other.** Hand-offs between apps meet at the file,
  the way macOS links browser downloads to the Dock. Design the transition,
  not only the end state.
- **Edges are targets.** Anything on a screen edge takes the full edge
  (Fitts; Walker & Smelcer 1990).
- **Readable on every wallpaper.** Text meets WCAG 4.5:1 on every shipped
  wallpaper, measured.
- **Tokens, not literals.** Durations, curves, radii and colours come from
  one token file. Honour reduced motion.
- **Light.** Every visual change keeps the shell within its memory budget
  (`docs/research/shell-memory.md`). Measure before and after.

## Code

Write QML the way `pond-interface` does: one component per file, its
existing naming and folder layout. The shell is BSD-3; keep its licence and
history.
