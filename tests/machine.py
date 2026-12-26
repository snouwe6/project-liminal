"""A virtual machine that a test can read, type into and photograph."""
import json, os, re, socket, subprocess, sys, tempfile, time

OVMF = "/usr/share/edk2/x64/OVMF_CODE.4m.fd"
VARS = "/usr/share/edk2/x64/OVMF_VARS.4m.fd"
KEYS = {" ": "spc", "\n": "ret", "-": "minus", "/": "slash", ".": "dot"}


# Terminal codes: ESC [ ... letter, ESC ] or P ... end mark, and ESC with one sign.
CODE = re.compile(r"\x1b(\[[0-?]*[ -/]*[@-~]|[\]P][^\x07\x1b]*(\x07|\x1b\\)|[ -/]*[0-OQ-Z\\^-~])")


def plain(text):
    """Takes colours and other codes out; returns the text and a code that is not complete yet.

    >>> whole = "a\x1b[1mb\x1b]3008;x=1\x1b\\\\\x1b[=3h\x1b[!p\x1b(Bc\x1b[0m"
    >>> def in_two(n):
    ...     first, rest = plain(whole[:n])
    ...     return first + plain(rest + whole[n:])[0]
    >>> {in_two(n) for n in range(len(whole) + 1)}
    {'abc'}
    """
    text = CODE.sub("", text)
    start = text.find("\x1b")
    if start < 0 or len(text) - start > 500:  # none, or not a code after all
        return text.replace("\x1b", ""), ""
    return text[:start], text[start:]


def serial(drive):
    """A drive keeps its number wherever it is plugged in, as a real one does.

    >>> serial("/w/out/disk-1.img")
    'DISK1IMG'
    """
    return re.sub("[^A-Z0-9]", "", os.path.basename(drive).upper())


class Machine:
    """Drives hang on USB, as on the laptop. The first one is started from, unless first is False:
    then the firmware decides, from what it remembers in the file firmware. maker: who the processor says it is from."""

    def __init__(self, *drives, log, serial_login=False, firmware=None, first=True, maker=None, memory=3072, folder=None):
        self.dir, self.drives = tempfile.mkdtemp(), drives
        self.size = (1280, 800)  # of its screen
        self.log, self.seen, self.rest, self.at = open(log, "wb"), "", "", 0
        firmware = firmware or f"{self.dir}/vars"
        if not os.path.exists(firmware):
            subprocess.run(["cp", VARS, firmware], check=True)
        cmd = ["qemu-system-x86_64", "-machine", "q35", "-m", str(memory), "-smp", "2",
               "-device", "virtio-vga", "-display", "none", "-device", "qemu-xhci",
               "-device", "usb-tablet", "-device", "virtio-multitouch-pci",
               "-drive", f"if=pflash,format=raw,readonly=on,file={OVMF}",
               "-drive", f"if=pflash,format=raw,file={firmware}",
               "-chardev", f"socket,id=s,path={self.dir}/serial,server=on,wait=off", "-serial", "chardev:s",
               "-qmp", f"unix:{self.dir}/qmp,server=on,wait=off", "-no-reboot"]
        if os.access("/dev/kvm", os.W_OK):
            cmd += ["-enable-kvm", "-cpu", "host" + (f",vendor={maker}" if maker else "")]
        for i, drive in enumerate(drives):
            cmd += ["-blockdev", f"driver=raw,node-name=d{i},file.driver=file,file.filename={drive}",
                    "-device", f"usb-storage,id=usb{i},drive=d{i},serial={serial(drive)}" + (f",bootindex={i}" if first else "")]
        if folder:  # a folder of this computer, to read only, named "folder" in there
            cmd += ["-virtfs", f"local,path={folder},mount_tag=folder,security_model=none,readonly=on"]
        if serial_login:  # systemd starts a login on the serial line when asked like this
            cmd += ["-smbios", "type=11,value=io.systemd.credential:getty.ttys.serial=ttyS0"]
        self.qemu = subprocess.Popen(cmd)
        self.serial, self.qmp = self._connect("serial"), self._connect("qmp")
        self.serial.settimeout(0.5)
        self.qmp_file = self.qmp.makefile("r")
        self.qmp_file.readline()
        self.command("qmp_capabilities")

    def _connect(self, name):
        for _ in range(100):
            try:
                s = socket.socket(socket.AF_UNIX)
                s.connect(f"{self.dir}/{name}")
                return s
            except OSError:
                time.sleep(0.1)
        sys.exit("the virtual machine did not start")

    def command(self, what, **arguments):
        self.qmp.sendall(json.dumps({"execute": what, "arguments": arguments}).encode() + b"\n")
        while True:
            answer = json.loads(self.qmp_file.readline())
            if "return" in answer or "error" in answer:
                return answer

    def _read(self):
        try:
            data = self.serial.recv(65536)
        except socket.timeout:
            return
        except OSError:
            data = b""
        if not data:
            time.sleep(0.2)
        self.log.write(data)
        self.log.flush()
        text, self.rest = plain(self.rest + data.decode(errors="replace"))
        self.seen += text

    def expect(self, pattern, seconds):
        """Waits for text after what was found last; returns the match."""
        end = time.time() + seconds
        while True:
            found = re.search(pattern, self.seen[self.at:])
            if found:
                self.at += found.end()
                return found
            if time.time() > end or self.qemu.poll() is not None:
                if self.qemu.poll() is None:
                    self.photo(self.log.name + ".png")
                raise SystemExit(f"BAD  waited {seconds} s for: {pattern}\n--- last words\n{self.seen[-1500:]}")
            self._read()

    def say(self, text):
        self.serial.sendall(text.encode() + b"\n")

    def press(self, text):
        """Types on the keyboard; only small letters, digits and KEYS."""
        for c in text:
            self.command("send-key", keys=[{"type": "qcode", "data": KEYS.get(c, c)}])
            time.sleep(0.08)

    def press_key(self, *names):
        """Presses keys together, by QEMU's names for them."""
        self.command("send-key", keys=[{"type": "qcode", "data": name} for name in names])

    def _at(self, x, y):
        wide, tall = self.size
        return int(x * 32767 / wide), int(y * 32767 / tall)

    def drag(self, begin, end, finger=False, seconds=0.3):
        """Moves from one point to another, with the button held or with a finger on the screen."""
        def send(*events):
            answer = self.command("input-send-event", events=list(events))
            if "error" in answer:
                raise SystemExit(f"BAD  no such movement: {answer}")
        def place(x, y):
            x, y = self._at(x, y)
            if finger:
                return [{"type": "mtt", "data": {"type": "data", "slot": 0, "tracking-id": 1, "axis": a, "value": v}} for a, v in (("x", x), ("y", y))]
            return [{"type": "abs", "data": {"axis": a, "value": v}} for a, v in (("x", x), ("y", y))]
        def hold(down):
            if finger:
                # A finger is lifted by the number -1; with any other it stays down for good and blocks the pointer.
                return {"type": "mtt", "data": {"type": "begin" if down else "end", "slot": 0, "tracking-id": 1 if down else -1, "axis": "x", "value": 0}}
            return {"type": "btn", "data": {"button": "left", "down": down}}
        touch = lambda down: {"type": "btn", "data": {"button": "touch", "down": down}}
        if finger:
            send(hold(True), *place(*begin), touch(True)); time.sleep(0.05)
        else:
            send(*place(*begin)); time.sleep(0.1); send(hold(True))
        steps = max(1, int(seconds / 0.016))
        for i in range(1, steps + 1):
            time.sleep(0.016)
            send(*place(*(a + (b - a) * i / steps for a, b in zip(begin, end))))
        send(hold(False), *([touch(False)] if finger else []))

    def pull_out(self, seconds, i=0):
        """Takes drive i away and gives it back."""
        self.command("device_del", id=f"usb{i}")
        time.sleep(seconds)
        answer = self.command("device_add", driver="usb-storage", id=f"usb{i}", drive=f"d{i}", serial=serial(self.drives[i]))
        if "error" in answer:
            raise SystemExit(f"BAD  the drive did not go back in: {answer}")

    def photo(self, path):
        self.command("screendump", filename=path, format="png")

    def _screen(self):
        path = f"{self.dir}/screen.ppm"
        self.command("screendump", filename=path)
        with open(path, "rb") as f:
            data = f.read()
        head = re.match(rb"P6\s+(\d+)\s+(\d+)\s+255\s", data)
        return int(head.group(1)), int(head.group(2)), data[head.end():]

    def colours(self, *points):
        """What colour the screen has at these points."""
        wide, _, dots = self._screen()
        return [tuple(dots[3 * (y * wide + x):][:3]) for x, y in points]

    def coloured(self, box, much=60):
        """How many points in a box (left, top, right, bottom) are clearly blue, green or the like, not grey."""
        wide, _, dots = self._screen()
        return sum(max(dots[i:i + 3]) - min(dots[i:i + 3]) > much for y in range(box[1], box[3])
                   for i in range(3 * (y * wide + box[0]), 3 * (y * wide + box[2]), 3))

    def dark_box(self, top=36, dark=40):
        """Left, top, right and bottom of what is dark on a light screen, below the notch."""
        wide, tall, dots = self._screen()
        rows = [y for y in range(top, tall) if sum(v < dark for v in dots[3 * y * wide:3 * (y + 1) * wide:3]) > 200]
        if not rows:
            return None
        middle = dots[3 * wide * ((rows[0] + rows[-1]) // 2):][:3 * wide:3]
        across = [x for x, v in enumerate(middle) if v < dark]
        return across[0], rows[0], across[-1], rows[-1]

    def wait_off(self, seconds):
        end = time.time() + seconds
        while self.qemu.poll() is None:
            if time.time() > end:
                raise SystemExit("BAD  the machine did not switch off")
            self._read()

    def stop(self):
        if self.qemu.poll() is None:
            self.command("quit")
        self.qemu.wait()
