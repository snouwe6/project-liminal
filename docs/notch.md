# The notch that carries the system

Agreed on 26 December 2026, with two wishes added: motion comes first, and the look follows NIHIL.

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
- The painting is the only thing with colour. The notch is black glass, greys and white, after NIHIL (MIT, by poligle): figures in dots, levels in small lights, white for what is on, red only to interrupt, and a light that runs along the edge when a message comes. Program icons and window pictures are grey until they are chosen.
- Windows have no title bar: a thin edge, lit on the one in front. The idea comes from rices on r/unixporn with Klassy. Closing is in Windows, by Meta+Q, and in the program itself.
- Glass is the notch and nothing else.
- To prove before it stays: moving and closing a window by finger alone. If that is not easy, windows get a slim bar back.

## Motion
- One shape. Width and height have springs of their own, height a little ahead, so it does not look like a box being scaled (seen in lintel and notchee).
- Springs are solved from the time, may be caught at any moment and keep their speed. Opening lands with a little bounce, closing without.
- The time is one thing: it grows and moves to its place, it is never swapped.
- A finger pulls the notch open and pushes it shut, exactly as far as it moves; where it was going decides.
- The highlight is near its goal at once and springs the last bit. Rows and pages never make anyone wait: keys work from the first frame.
- Words are drawn at their final size and uncovered by the edge.
- Nothing moves at rest. With "less movement" in KDE's settings nothing moves at all.

## Rules learned from others
- It opens by a click, a tap or a pull, never because the pointer passes. The most common complaint about such apps.
- Nothing runs at rest, and pages nobody opened are not loaded.
- Windows and their live pictures come from KDE's own modules `org.kde.taskmanager` and `org.kde.pipewire`, the ones Plasma's taskbar uses. Tried on 26 December: both work inside Quickshell. No collected shell does this; they carry a script in KWin.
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
