# The touchpad carries the system

Round 1 is built and works in a virtual machine; the rest is a proposal. It comes after the notch's first part ([notch.md](notch.md)).

One sentence is the whole language:

> **Two fingers move what is in a window. Three move the place. Four hold the window.**

## The place: one row of windows

No desktops, no windows on top of each other, no title bars. Every window stands beside the last one in a row that is longer than the
screen. Three fingers pull the row along, and it settles on a window. A window opens beside the one in use and the row makes room.

That also answers what a window without a title bar was missing: in a row nobody has to move or stack windows by hand.

| Fingers | Sideways | Down | Up |
|---|---|---|---|
| Two | scrolls in the window | scrolls | scrolls |
| Three | the row goes along | the notch comes down, from anywhere | the notch closes; without it, the whole row is seen from afar |
| Four | carries the window along the row | puts it away into the notch | fills the screen with it, and back |

- It follows the fingers and can be turned round until they are lifted.
- Seen from afar, a window flicked up is closed. It asks first if something is not saved, as programs do.
- A question stays with the window that asks it. Small programs such as a calculator keep their size and float.
- A film that fills the screen hides row and notch, and going back restores the width it had.
- Each screen has a row of its own. The folded laptop gets buttons to press, not more swipes.
- Every gesture has a key and a way with a finger on the screen. Nothing exists only as a gesture.

How it looks: the window in use stands in the middle, its neighbours are narrow, dimmer slices at the sides, and the storm shows
through the gaps. While the row moves, the light on its edge moves with it; when it has settled, everything is still.

## What is known, and from where

| Fact | Source |
|---|---|
| Three and four fingers sideways, and three up and down, change desktops. This is built in, and does nothing with a single desktop | KWin 6.8.4, `virtualdesktops.cpp:811` |
| All gestures that fit fire together, so ours must use only free ones | `gestures.cpp`, `updateSwipeGesture` |
| Four up and down belong to Overview and are free without it; pinching with three belongs to Zoom | `overvieweffect.cpp:36`, `zoom.cpp:76` |
| A gesture is reported over 200 units and not beyond: one swipe, at most one step | `gestures.h:54` |
| A plain KWin script gets the fingers' progress, and can move a row of windows with it | [Karousel](https://github.com/peterfajdiga/karousel), GPL-3.0, `main.qml`, `Desktop.ts` |
| Once a program draws itself anew, KWin pulls its window back until 100 points are on the screen; the row puts it back | `xdgshellwindow.cpp`, `handleRoleCommit` |
| 21 mm of finger are one window, and a new place comes every 13 to 17 ms, without a graphics chip | measured, 26 December 2026 |
| Omarchy uses three fingers for places and four for the window as well, and offers a scrolling row | its manual, `35-keyboard-mouse-trackpad.md`; `DockWindow.qml:1018` |

## Not known yet

1. How the row feels on the laptop's own touchpad. In the virtual machine it moves evenly.
2. How does the notch hear of three fingers fast enough to follow them? They are KWin's, and the notch is a program of its own.
3. Does the laptop's touchpad report four fingers?
4. Two screens, and the laptop folded into a tablet.

Each is tried small before anything is built on it. The test machine's touchpad is made by the kernel (`tests/pad.py`).

## Order

| Round | What one feels | Proof |
|---|---|---|
| 1 | Three fingers pull the row | a made-up touchpad moves it halfway, back, and on; windows stand where they should |
| 2 | Three fingers bring the notch, from anywhere | it is as far down as the fingers are |
| 3 | Four fingers hold the window | carried, filled, put away and back, by fingers and by key |
| 4 | The row from afar, in our look | flick one up and it closes; tap one and it comes |
| 5 | The rest of the look | volume and brightness as lights in the notch, signing in, lock and leaving with the dotted time, one-coloured icons, sounds, first start |

If 1 fails, windows keep floating, desktops stay, and three fingers sideways change them as KWin does already. The rest of the plan holds.

## Not taken

- Hyprland's own commands from Omarchy, and Ryoku's compositors: KWin stays.
- Darkly's floating title bar, and anything else compiled into KWin's insides: it can bring the whole desktop down.
- Pinching to close, and gestures at the touchpad's edge: too easily done by accident.
