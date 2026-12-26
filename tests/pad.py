"""A touchpad made by the kernel, for a virtual machine, which has none. As root: pad.py FIFO
   Each line in FIFO is one gesture: FINGERS RIGHT DOWN SECONDS HOLD   (right and down in millimetres)"""
import fcntl, os, struct, sys, time

SYN, KEY, ABS = 0, 1, 3
SLOT, X, Y, NUMBER = 0x2f, 0x35, 0x36, 0x39
TOUCH, COUNT = 0x14a, {1: 0x145, 2: 0x14d, 3: 0x14e, 4: 0x14f, 5: 0x148}
WIDE, TALL, FINE = 4400, 2800, 40  # 110 by 70 mm, 40 points each
order = lambda n, size: 1 << 30 | size << 16 | ord("U") << 8 | n

pad = os.open("/dev/uinput", os.O_WRONLY)
for kind in (KEY, ABS):
    fcntl.ioctl(pad, order(100, 4), kind)
for key in (0x110, TOUCH, *COUNT.values()):
    fcntl.ioctl(pad, order(101, 4), key)
for prop in (0, 2):  # it points, and is a button itself
    fcntl.ioctl(pad, order(110, 4), prop)
for axis, most, fine in ((0, WIDE, FINE), (1, TALL, FINE), (SLOT, 4, 0), (X, WIDE, FINE), (Y, TALL, FINE), (NUMBER, 65535, 0)):
    fcntl.ioctl(pad, order(103, 4), axis)
    fcntl.ioctl(pad, order(4, 28), struct.pack("Hxx6i", axis, 0, 0, most, 0, 0, fine))
fcntl.ioctl(pad, order(3, 92), struct.pack("4H80sI", 6, 1, 1, 1, b"Test Touchpad", 0))
fcntl.ioctl(pad, ord("U") << 8 | 1)


def send(*events):
    os.write(pad, b"".join(struct.pack("llHHi", 0, 0, *event) for event in (*events, (SYN, 0, 0))))


def gesture(fingers, right, down, seconds, hold):
    begin = [(WIDE / 2 - right * FINE / 2 + (i - (fingers - 1) / 2) * 18 * FINE, TALL / 2 - down * FINE / 2) for i in range(fingers)]
    def at(part):
        return [event for i, (x, y) in enumerate(begin) for event in
                ((ABS, SLOT, i), (ABS, X, int(x + right * FINE * part)), (ABS, Y, int(y + down * FINE * part)))]
    # Each finger's number first, then its place.
    send(*[event for i, (x, y) in enumerate(begin) for event in
           ((ABS, SLOT, i), (ABS, NUMBER, gesture.number + i), (ABS, X, int(x)), (ABS, Y, int(y)))],
         (KEY, TOUCH, 1), (KEY, COUNT[fingers], 1), (ABS, 0, int(begin[0][0])), (ABS, 1, int(begin[0][1])))
    gesture.number = (gesture.number + fingers) % 60000
    time.sleep(0.05)
    steps = max(1, round(seconds / 0.008))
    for step in range(1, steps + 1):
        send(*at(step / steps))
        time.sleep(0.008)
    time.sleep(hold)
    send(*[event for i in range(fingers) for event in ((ABS, SLOT, i), (ABS, NUMBER, -1))], (KEY, TOUCH, 0), (KEY, COUNT[fingers], 0))


gesture.number = 1
if not os.path.exists(sys.argv[1]):
    os.mkfifo(sys.argv[1])
while True:
    with open(sys.argv[1]) as lines:
        for line in lines:
            fingers, *rest = line.split()
            gesture(int(fingers), *map(float, rest))
