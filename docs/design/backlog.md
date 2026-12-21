# Design backlog

Work for phase 6. Each item names the problem in today's Pond, the research
behind it, and how we will know it worked. Details and DOIs are in
`butterfly-research.md`; the illustrated report is in `report/index.html`.
Pick items one at a time; mark them done here with the commit that did it.

| ID | Item | Why (evidence) | Test |
|---|---|---|---|
| D1 | Downloads card: watch `~/Downloads` for `.part`/`.crdownload`, show progress in the sidebar like installs, draggable when done | macOS has browser and Dock meet at the file (Chromium `download_status_updater_mac.mm`); Chrome on Linux reports downloads only to Unity/KDE, so on niri nothing shows. Rice Cooker's antenna is an existing in-house download indicator | Firefox and Chromium downloads appear and finish in the card; drag into an app works |
| D2 | Edge-to-edge hit areas for clock card and bottom controls | Fitts 1954; Walker & Smelcer 1990 (screen edges are infinitely deep targets). Today they start at x=10, so a throw to the edge misses | Pointer at x=0 activates each control |
| D3 | Contrast that adapts to the wallpaper (card tint from wallpaper luminance) | Measured 3.5:1 for white text on the worst wallpaper (WCAG body text needs 4.5:1); 70% white text fails on 10 of 14 wallpapers | Every shipped wallpaper ≥ 4.5:1 behind sidebar text |
| D4 | Focused-window ring and off-screen hint in the minimap | Halo (2003) and Wedge (2008) off-screen cues; open PR #11 upstream | Focus is visible in the minimap at a glance |
| D5 | Theme reaches accent, kitty, GTK and cursor | Accent ignores the theme; kitty uses unrelated Kanagawa colours; GTK is stock Adwaita | One theme switch changes all four |
| D6 | Controls that invite a press (affordance) | Chang & Ungar 1993 (solidity, exaggeration, reinforcement); Pond's instant-in, fade-out hover. Owner's requirement: "it must clearly show it can be interacted with" | Research step first: survey macOS, Ryoku Lithic, Material and Fluent press/hover states, then a small set of states applied everywhere |
| D7 | Flow between parts, macOS-like | Pages stack as cards (CardStack); staged collapse; the file as meeting point (D1). Owner's requirement: parts "flow into each other" | Research step first: list every hand-off (launcher → window, screenshot → app, download → app) and design each transition |
| D8 | Motion and radius tokens; reduced motion | 22 distinct literal durations, radii like 18.457; no reduced-motion handling anywhere | One token file; a reduced-motion setting turns transitions to fades |
| D9 | Bring the website's character inside (empty states, loaders, tiles) | Gap between Butterfly's expressive site and the restrained OS was the main launch complaint | Owner review |
| D10 | Sky follows real sunrise and sunset | Daylight wallpaper uses fixed 6.5 and 18.5 hours | Sky matches local sunrise within minutes |
