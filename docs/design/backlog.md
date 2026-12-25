# Design backlog

Work for phase 6. Each item names the problem in today's Pond, the research
behind it, and how we will know it worked. Details and DOIs are in
`butterfly-research.md`; the illustrated report is in `report/index.html`.
Pick items one at a time; mark them done here with the commit that did it.

## The measure for every item

The owner, 2026-12-25: premium and immersive, matching what we want, "while keeping what makes it special, special".

| Keep from Pond | Make ours | Never |
|---|---|---|
| one narrow column that folds | one glass, one light and one set of corners for sidebar, notch, launcher, lock screen, installer and website | a dock, a second bar, permanent icons |
| the picture is the event, the panels stay out of its way | the tint comes from the picture, readable on every one | text that is hard to read because it looks nicer |
| serif titles over plain small text | an open serif that comes as close as possible | the font Pond Gramercy |
| cards that appear when they have something to say | the notch does the same at the top, and things travel between the two (the mockup of 3 December) | two places showing the same thing |
| movement that goes where it is told and stops; a highlight at once, only its leaving fades | windows, notch and sidebar move with the same springs, and follow the fingers | movement for show, or anything that makes you wait |
| the map of windows, always there | it shows which window has you, and what is off screen | |

Immersive means: nothing flashes, jumps or changes style between the boot picture, login, desktop and lock screen; the wallpaper stays in view from login on.
A change to the look is shown to the owner as a picture of the real thing before it goes in.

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
| D11 | Touchpad first: gestures that follow the fingers from the first start | Owner, 2026-12-25: "so good that you might not want a mouse". See "Touchpad" below | Every row of the table works in one try, five times in a row, and the picture moves with the fingers |
| D12 | Fingerprint as on a Mac | Owner, 2026-12-25. Draft below; after the first liminal | See the draft |
| D13 | Our own launcher, written in Quickshell, as calm as Vicinae's compact mode: one field, results only once you type. Vicinae is only the example; it is not shipped | Owner, 2026-12-25 | From key press to a typed letter on screen under 50 ms; nothing but the field before typing |
| D14 | Mac keys, the same in every window: Super+C, V, X, A, Z, Shift+Z, S, F, T, N, R, and Super+Ctrl+V for the clipboard history | Owner, 2026-12-25: Omarchy's copy and paste keys, "the mac like keybinds essentially". See below | The same keys in kitty, Zen, Strata, Claude and a search field; Super held for a second repeats nothing |

## Touchpad (D11)

What the others do (read 2026-12-25):

| | 3 fingers | 4 fingers |
|---|---|---|
| Omarchy (`default/hypr/gestures.lua`) | sideways: workspace, jumps at the end of the swipe; up: drop-down terminal; down: menu | sideways: takes the window along to the next workspace; down: fullscreen |
| Ryoku on Umbriel (`wm/umbriel/apply_input.go`) | only what Umbriel offers | the same |
| Umbriel (`docs/user/input.md`) | the swipe **follows the fingers**: strip and workspaces | overview, spread |
| The island (`docs/umbriel.md`) | - | reads the touchpad itself and follows the fingers exactly |

Proposal: Umbriel keeps three fingers, the island gets four. No change to Umbriel is needed.

| Movement | What happens | Who |
|---|---|---|
| 3 sideways | along the windows | Umbriel |
| 3 up, down | next, previous workspace | Umbriel |
| 4 up | overview | Umbriel |
| 4 down | the notch comes down with the fingers; let go early and it goes back | island |
| 4 sideways | take the window along to the next workspace (from Omarchy) | island, through `umbriel msg` |
| 2 over the notch | volume; sideways another song | island, exists |
| 2 over the sidebar | scroll its cards; sideways fold it | shell |
| 3 tap | middle click | Umbriel |

Also from the start: tap to click, two-finger right click, natural scrolling, no jumps while typing, slower scrolling in general and faster in terminals (Omarchy
does the same). Pond's moving lesson for swipes (`settings/manual/NavigationTutorial.qml`) shows them at the first start.
Umbriel gives four fingers to the app in front when all four directions are "none"; "up" is not, so that does not happen here.

## Fingerprint (D12), a draft

Works like Touch ID: one touch wherever a password would be asked.

- **Where:** lock screen, admin windows, `sudo`, later the browser's saved passwords. **Not** at the first login after a start: the password opens the
  keyring that holds the saved logins. A Mac asks for it then too.
- **Generous time:** the lock screen listens as long as the screen is lit. Admin windows wait 60 s (15 s now). A finger that was not read well is a new try, not
  a refusal. The password can be typed at any moment, without waiting for the reader.
- **Lid closed with a screen attached:** the reader stays off and the password field is there at once.
- **Adding a finger:** a page with a picture of the reader that fills up with each touch, ending in one touch as a test. The reader here is a Synaptics
  `06cb:00f0`; four fingers are enrolled on the current system and have to be added again.

From Omarchy (MIT, keep the notice), each with the problem it solved there:

| File | What it does |
|---|---|
| `bin/omarchy-hw-laptop-closed`, `bin/omarchy-apply-fingerprint-pam` | asks the lid before the reader, in front of `pam_fprintd` |
| `default/systemd/system-sleep/fprintd-resume` | restarts the service after sleep, or it stays stuck |
| `default/systemd/system/fprintd.service.d/10-stop-timeout.conf` | ends it after 3 s if it hangs |
| `shell/plugins/lock/FingerprintModel.js` | when to try again and when to give up; holds the screen awake under a finger |
| `shell/plugins/panels/fingerprint/` | the page for adding a finger |
| `test/shell.d/lock-fingerprint-indicator-test.sh` and the two beside it | their tests |

To decide: Omarchy shows either the reader or the password field; the draft wants both at once. `pam_fprintd` alone cannot do that, so the lock screen and the
admin window would each run two checks side by side.
Tests: wrong finger, wet finger, lid closed during a request, sleep during a request, reader gone, password typed while the reader waits.

## Mac keys (D14)

Omarchy (`default/hypr/bindings/clipboard.lua`) sends Ctrl+C to normal windows and Ctrl+Shift+C to terminals. It notes that a virtual keyboard (`wtype`) does not
work, because the held Super key mixes in. Umbriel 1.1.0 has no action that sends keys to a window.

So it goes one level lower: `keyd` (in Arch) changes the keys before the window manager sees them, and lets go of Super first.

| Super and | becomes | |
|---|---|---|
| C, V, X | Ctrl+Insert, Shift+Insert, Shift+Delete | the older keys for copy, paste and cut. kitty has the first two in the owner's settings, so nothing has to ask what kind of window is in front |
| A, Z, S, F, T, N, R | Ctrl and the same letter | in a terminal some of these mean something else (Ctrl+Z pauses a program): there they must do nothing or what the terminal calls it |
| Shift+Z | Ctrl+Shift+Z | redo |
| E, H, M, J, G, W, D, B, K | stay as they are | the owner's keys for windows; W closes the window, as on a Mac |

C, V, X and A come with the first liminal, the rest once it is known how to spare the terminal.
To check first: programs that don't know the older keys (Strata, Claude, ZapFast), and that keyd keeps working after sleep.
