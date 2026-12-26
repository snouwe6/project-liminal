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

    def __init__(self, *drives, log, serial_login=False, firmware=None, first=True, maker=None, memory=3072):
        self.dir, self.drives = tempfile.mkdtemp(), drives
        self.log, self.seen, self.rest, self.at = open(log, "wb"), "", "", 0
        firmware = firmware or f"{self.dir}/vars"
        if not os.path.exists(firmware):
            subprocess.run(["cp", VARS, firmware], check=True)
        cmd = ["qemu-system-x86_64", "-machine", "q35", "-m", str(memory), "-smp", "2",
               "-device", "virtio-vga", "-display", "none", "-device", "qemu-xhci",
               "-drive", f"if=pflash,format=raw,readonly=on,file={OVMF}",
               "-drive", f"if=pflash,format=raw,file={firmware}",
               "-chardev", f"socket,id=s,path={self.dir}/serial,server=on,wait=off", "-serial", "chardev:s",
               "-qmp", f"unix:{self.dir}/qmp,server=on,wait=off", "-no-reboot"]
        if os.access("/dev/kvm", os.W_OK):
            cmd += ["-enable-kvm", "-cpu", "host" + (f",vendor={maker}" if maker else "")]
        for i, drive in enumerate(drives):
            cmd += ["-blockdev", f"driver=raw,node-name=d{i},file.driver=file,file.filename={drive}",
                    "-device", f"usb-storage,id=usb{i},drive=d{i},serial={serial(drive)}" + (f",bootindex={i}" if first else "")]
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

    def pull_out(self, seconds, i=0):
        """Takes drive i away and gives it back."""
        self.command("device_del", id=f"usb{i}")
        time.sleep(seconds)
        answer = self.command("device_add", driver="usb-storage", id=f"usb{i}", drive=f"d{i}", serial=serial(self.drives[i]))
        if "error" in answer:
            raise SystemExit(f"BAD  the drive did not go back in: {answer}")

    def photo(self, path):
        self.command("screendump", filename=path, format="png")

    def colours(self, *points):
        """What colour the screen has at these points."""
        path = f"{self.dir}/screen.ppm"
        self.command("screendump", filename=path)
        with open(path, "rb") as f:
            data = f.read()
        head = re.match(rb"P6\s+(\d+)\s+(\d+)\s+255\s", data)
        wide = int(head.group(1))
        return [tuple(data[head.end() + 3 * (y * wide + x):][:3]) for x, y in points]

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
