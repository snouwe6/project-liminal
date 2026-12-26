# The notch that carries the system

Proposal, 26 December 2026. Not built yet. What exists is in `shell-v1/`: the time, a launcher, one notification at a time.

## What it is for
There is no panel and no dock. Everything a person does with the system itself starts at one notch, by finger, touchpad or keyboard. At rest the desktop is a painting and the time.

## Ways to build it
| Way | For | Against |
|---|---|---|
| **Grow our own in Quickshell (proposed)** | our look, small, already tested on KWin | every part has to be written |
| Start from Eidos (KWin, Quickshell, same versions as ours) | nearly every function is there | GPL, would look like Eidos, about 110 to 180 MB by its own measurement |
| Bring the earlier Rust island over | 8 MB, most functions done | written for Umbriel; the plan of 26 December chose Quickshell |

From Eidos and other GPL projects we take ideas, never code. From MIT ones also code, named in `NOTICE`.

## At rest
The time. Beside it only what is true now: the cover while music plays, a running timer, a low battery, and always the microphone, camera or screen when something uses them. Nothing over a film except those last three marks.

## Open
One width, the time stays where it is, five pages at the bottom, a sign above a name. Escape or a tap beside it closes.

| Page | Holds |
|---|---|
| Open | one search for programs, open windows, settings and files; sums, units, timers |
| Windows | pictures of the open windows, desktops, close |
| Controls | Wi-Fi, Bluetooth, sound and its outputs, brightness, quiet, night light, power mode, programs of the tray, lock and shut down |
| Messages | what came in, with its buttons |
| Today | music, calendar, timers |

For a moment, without opening: volume, brightness, charger, headphones, a message.

## Everything else people have in a notch
Clipboard, file shelf, screenshots and recording, weather, lyrics, volume for each program, emoji, processor and memory, camera mirror, notes. Found through the search, loaded only when used, and built after the five pages. Games, pets and shares come last, if they are still wanted by then.

## The look of KDE
- The painting is the only thing with colour. Its light gives one accent, used for what is on, chosen or running.
- Windows have no title bar: a thin edge, lit on the one in front. The idea comes from rices on r/unixporn with Klassy. Closing is in Windows, by Meta+Q, and in the program itself.
- Glass is the notch and nothing else.
- To prove before it stays: moving and closing a window by finger alone. If that is not easy, windows get a slim bar back.

## Rules learned from others
- It opens by a click, a tap or a pull, never because the pointer passes. The most common complaint about such apps.
- Nothing runs at rest, and pages nobody opened are not loaded.
- KWin does not show windows to other programs. A small script in KWin tells the notch about them. Whether their pictures can be live inside the notch is tried first; otherwise they are taken when the page opens.
- A failing part never takes the notch down, a failing notch brings Plasma's panels back.

## Order
Each part: read every collected project for it, a test that fails, the code, a picture, a commit.
1. Pages, search over windows, and Windows
2. Volume, brightness, charger, battery
3. Controls: Wi-Fi, Bluetooth, sound, tray, power
4. Messages with history
5. Today: music, calendar, timers
6. The look of windows
7. The rest, most used first

## Done when
A person with only a finger can start a program, change to another window, close it, join a Wi-Fi network, connect headphones, change volume and brightness, answer a message, and shut down. Memory stays level after 50 openings.
