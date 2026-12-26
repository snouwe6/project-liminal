#!/usr/bin/env python3
"""A touchpad that only pretends, for a virtual machine. As root:

    touchpad.py FINGERS MILLIMETRES...    each number is one movement, down is positive

Says where it is ("/dev/input/event7"), moves, and is gone again."""
import fcntl, glob, os, struct, sys, time

KEY, ABS = 1, 3
TOUCH, TOOLS = 0x14A, {1: 0x145, 2: 0x14D, 3: 0x14E, 4: 0x14F}
SLOT, X, Y, FINGER = 0x2F, 0x35, 0x36, 0x39
PER_MM, WIDE, HIGH = 12, 110, 70

pad = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
for kind in (KEY, ABS):
    fcntl.ioctl(pad, 0x40045564, kind)
for key in (0x110, TOUCH, *TOOLS.values()):
    fcntl.ioctl(pad, 0x40045565, key)
for what in (0, 2):  # it moves a pointer, and all of it is one button
    fcntl.ioctl(pad, 0x4004556E, what)
for axis, most, per_mm in ((0, WIDE * PER_MM, PER_MM), (1, HIGH * PER_MM, PER_MM), (X, WIDE * PER_MM, PER_MM),
                           (Y, HIGH * PER_MM, PER_MM), (SLOT, 4, 0), (FINGER, 65535, 0)):
    fcntl.ioctl(pad, 0x40045567, axis)
    fcntl.ioctl(pad, 0x401C5504, struct.pack("Hxx6i", axis, 0, 0, most, 0, 0, per_mm))
fcntl.ioctl(pad, 0x405C5503, struct.pack("4H80sI", 0x18, 1, 1, 1, b"Pretend Touchpad", 0))
fcntl.ioctl(pad, 0x5501)


def send(*events):
    for kind, code, value in (*events, (0, 0, 0)):
        os.write(pad, struct.pack("llHHi", 0, 0, kind, code, value))


for name in glob.glob("/sys/class/input/event*/device/name"):
    if open(name).read().strip() == "Pretend Touchpad":
        print("/dev/input/" + name.split("/")[4], flush=True)
time.sleep(2)  # until everybody has seen it

fingers, number = int(sys.argv[1]), 1
for way in map(float, sys.argv[2:]):
    y = (20 if way > 0 else 50) * PER_MM
    places = [(25 + 18 * i) * PER_MM for i in range(fingers)]
    down = []
    for i, x in enumerate(places):
        down += [(ABS, SLOT, i), (ABS, FINGER, number), (ABS, X, x), (ABS, Y, y)]
        number += 1
    send(*down, (KEY, TOUCH, 1), (KEY, TOOLS[fingers], 1), (ABS, 0, places[0]), (ABS, 1, y))
    time.sleep(0.05)
    steps = 40
    for step in range(1, steps + 1):
        now = round(y + way * PER_MM * step / steps)
        send(*[e for i in range(fingers) for e in ((ABS, SLOT, i), (ABS, Y, now))], (ABS, 1, now))
        time.sleep(0.012)
    time.sleep(0.2)  # rests, so it is no flick
    send(*[e for i in range(fingers) for e in ((ABS, SLOT, i), (ABS, FINGER, -1))], (KEY, TOUCH, 0), (KEY, TOOLS[fingers], 0))
    time.sleep(1)
