# The full ISO

Plan of 2026-12-26 for [the owner's mandate](mandate.md). Rounds, each finished before the next: looked up in Omarchy, Ryoku and Pond, then CachyOS and the
web; a test that failed first; the small things; pictures looked at; what was learned written here. State: `[ ]` open, `[~]` working on it, `[x]` proven.

| | Round | Done when |
|---|---|---|
| [~] 1 | **Plain ISO**: installs beside other systems | `image/test/install.sh` is green |
| [ ] 2 | **Base for speed**: CachyOS's AVX2 packages, its settings read one by one, laptop tuning (fast and small cores, memory, slow USB drive) | the same start and memory test, before and after; every setting names its source |
| [ ] 3 | **Apps**, with recipes read and pinned; the optional ones as choices | each one opens a window in the test |
| [ ] 4 | **Pond's interface on Umbriel**, under our own name | sidebar, map of windows, settings, lock screen and login run in the test; no word of niri left |
| [ ] 5 | **More context**: what the sidebar and the notch show depends on what happens | table below, each row with a test |
| [ ] 6 | **Notch**: the modes black, glass, Pond's colour; launcher in Quickshell | pictures of each; gestures with a finger and the touchpad |
| [ ] 7 | **Immortal and ram-tender**: the drive may be pulled out, memory looks after itself | the drive is taken away and given back in a virtual machine; the memory program's own tests |
| [ ] 8 | **Installer with a face**: the drawn screens on top of the tested engine, choices, Wi-Fi | the same installation test, driven through the windows |
| [ ] 9 | **From power button to desktop in one look**: boot menu, start-up picture, login | pictures of each step, no flash and no change of style between them |
| [ ] 10 | **Wallpapers**: from the collection on GitHub, sorted better | sorted by what they show and by colour and brightness, found by typing |
| [ ] 10b | **Character**: one set of materials and colours taken from the wallpaper, in buttons, cursors, windows, terminal and boot; the repository's front page with pictures of the real thing | pictures of three very different wallpapers |
| [ ] 11 | **Other computers**: AMD and NVIDIA graphics, no AVX2, whole drive | installation test with an empty drive; the installer says clearly what does not fit |
| [ ] 12 | **Hand over**: ISO as a download, a short guide, what is not proven | the owner's checklist is complete |

## Rules for unattended work
Stop at 75 % of the weekly limit. Push after every finished piece. No admin windows, nothing erased, no new access keys, nothing published outside the private repository. What needs the owner is
collected under "For the owner".

## Notch
| Mode | Colour |
|---|---|
| Black | as the glass around the screen. A screen can't show a colour measured in a room; pure black `#000000` is the darkest it has, and the edge is dark black glass. The mode has a slider, because a lit LCD black looks slightly lighter than the edge |
| Glass | tint from the wallpaper, as in the mockup of 3 December |
| Pond | the same colour as the sidebar's cards |

## More context (round 5), first list
| When | The sidebar or notch |
|---|---|
| a call or recording runs | shows who listens or watches, with a way to stop it |
| music plays | the song; nothing when it doesn't |
| headphones connect | their battery, once |
| a download or an installation runs | its progress, then where it is |
| a timer, a calendar entry soon | counts down |
| battery low, charger in or out | says how long is left |
| memory nearly full | asks which program may be closed |
| the drive was pulled out | says so and waits |
| a terminal command finished in the background | says which, and whether it worked |
| a second screen | asks how to use it |

## For the owner
- Installing needs their yes to erase the Apple partition, after comparing it with frost.
- Bringing their data from frost needs a key that can only read the backup.
- The look of the installer is drawn (`workshop/distro/installer-look`); notch as decided, wallpaper and mood as drawn until they say otherwise.

## Learned
- Round 1: a machine that is stuck must take a picture of itself. The first failure cost 25 minutes of guessing, the picture solved it at a glance.
