# Roadmap

> **About an earlier system.** What counts now stands in [v1.md](v1.md), [notch.md](notch.md) and [touchpad.md](touchpad.md).

Rounds, each finished before the next: looked up in Omarchy, Ryoku and Pond, then CachyOS and the web; a test that failed first; the small things; pictures looked
at. `○` open, `◐` working on it, `●` proven.

| | Round | Done when |
|---|---|---|
| ● 1 | **Install** beside other systems, from a stick | `tests/install.sh` is green |
| ◐ 2 | **Speed**: AVX2 packages, scheduler, memory, slow drives | `tests/start.sh` finds every setting in effect; numbers before and after |
| ◐ 3 | **Shell**: Pond's interface on Umbriel, under our own name | sidebar, window map, settings, lock screen and login run in the test |
| ◐ 4 | **Materials**: glass, colours from the wallpaper, cursors, window movement | pictures of a bright, a dark and a loud wallpaper |
| ◐ 5 | **Notch**, one with the sidebar; launcher | black, glass and sidebar colour; both work, four fingers down open the notch |
| ○ 6 | **Context**: the table below | each line has a test |
| ○ 7 | **Programs**: browser, terminal, files, phone; more to choose from | each one opens a window in the test |
| ◐ 8 | **Looks after itself**: memory, and a system drive that may be pulled out | the drive is taken away and given back in a virtual machine |
| ○ 9 | **Installer with a face** | the installation test, driven through its windows |
| ○ 10 | **From the power button to the desktop** in one look | no flash and no change of style between boot menu, start-up picture and login |
| ○ 11 | **Wallpapers**: collection, sorting, search; pictures that change with the day (morning, midday, evening, night), first as a list of pairs for the owner | found by what they show, by colour and by brightness |
| ◐ 12 | **Other computers**: AMD, NVIDIA, free space, a whole empty drive | installation test for each |

## Context
Sidebar and notch are one helper. The notch says what happens now; what stays true for a while moves into the sidebar as a card and leaves when it is over.

| When | What you see | Then |
|---|---|---|
| headphones, mouse, keyboard, pen or controller connect | its picture and battery grow out of the notch | a card with all devices and their batteries, a warning when one runs low |
| music plays | the cover, and the song when it changes | a card with controls; gone when it is quiet |
| volume, brightness, keyboard light, microphone | the level, at the notch | nothing left behind |
| microphone, camera or screen is in use | a mark that is always visible | who it is, and a way to stop it |
| a download, a copy, an update | how far it is | the finished file, to open or drag away |
| a command in the terminal took long | which, and whether it worked | |
| a timer or an appointment comes closer | the countdown | |
| the charger goes in or out, the battery runs low | the level and the time left | |
| memory is nearly full | which program may be closed | |
| the drive was pulled out | "put it back", and everything waits | |
| a second screen or a phone connects | what to do with it | |

## Learned
- A machine that is stuck must take a picture of itself. The first failed installation cost 25 minutes of guessing; the picture solved it at a glance.
- Switching off a time limit turns a slow server into a build that never ends.
