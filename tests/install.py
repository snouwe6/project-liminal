"""Answers the installer's questions, then signs in to the installed system.
   install.py install|start ISO-OR-- DISK FOLDER-FOR-LOGS
   install.py whole|beside ISO DISK FOLDER-FOR-LOGS [FIRMWARE]   onto the whole drive, or into its free space
   install.py again - DISK LOG [FIRMWARE]    only starts it and waits until it switches itself off"""
import re, sys, time
from machine import Machine

SEES = "lsblk -b -o PATH,TYPE,SIZE,FSTYPE,LABEL,PARTTYPE,MODEL,MOUNTPOINTS"


def why(m):
    """The installer stopped: print what the machine sees, at once and after its drives settled."""
    m.expect("~]#", 20)
    for ask in (SEES, "cat /proc/uptime /proc/partitions", "udevadm settle; " + SEES,
                "dmesg | grep -E 'sd[a-z]|usb-storage|usb [0-9]' | tail -40", "lsblk -J -b -o PATH,TYPE,SIZE,PARTTYPE,MOUNTPOINTS | tr -d ' \\n'"):
        m.say(ask + "; echo en''d")
        print(m.expect(r"(?s)(.*?)\nend", 30).group(1))
    raise SystemExit("BAD  the installer stopped")


OFFERED = {  # the stick is never among them; a whole drive with something on it comes last
    "install": [r"1 +/dev/sd[ab]4 +26 GB +Apple", r"2 +/dev/sd[ab] +28 GB +the whole drive, erased .* on it: ESP, nixos"],
    "whole": [r"1 +/dev/sd[ab] +28 GB +the whole drive, erased .* on it: empty"],
    "beside": [r"1 +/dev/sd[ab] +27 GB +the free space .* beside: SYSTEM, .* stay", r"2 +/dev/sd[ab] +28 GB +the whole drive, erased"],
}
SURE = {"install": "ERASE", "whole": "ERASE ALL", "beside": "INSTALL"}

step, iso, disk, out, *firmware = sys.argv[1:]
firmware = firmware[0] if firmware else None
if step in OFFERED:
    name = "" if step == "install" else "-" + step
    m = Machine(iso, disk, log=f"{out}/install{name}.log", serial_login=True, firmware=firmware,
                maker="AuthenticAMD" if step == "whole" else None)
    try:
        if "Stopped" in m.expect(r"Where to\?|Stopped:.*", 240).group(0):
            why(m)
        choices = m.expect(r"(?s)\s(.*)Number", 60).group(1)
        lines = [x.strip() for x in choices.splitlines() if x.strip()]
        print("offered:", lines)
        # Which of the two drives is sda changes from start to start.
        want = OFFERED[step]
        assert len(lines) == len(want) and all(map(re.search, want, lines)), "BAD  wrong choices"
        m.photo(f"{out}/installer{name}.png")
        m.say("1")
        m.expect("Your name", 30); m.say("Tester")          # refused: capital letter
        m.expect("Your name", 10); m.say("tester")
        m.expect("Password:", 10); m.say("one")
        m.expect("Once more:", 10); m.say("two")
        m.expect("not the same", 10)
        m.expect("Password:", 10); m.say("zebra71")
        m.expect("Once more:", 10); m.say("zebra71")
        m.expect("big city", 10); m.say("paris")
        # GitHub's machines have processors of either kind; one of the ways always has AMD's.
        asked = m.expect(r"Put it in\?|Checking the stick", 20).group(0) == "Put it in?"
        assert asked or step != "whole", "BAD  the AMD processor was not found"
        if asked:
            m.say("")
        m.expect(f"Type {SURE[step]} to", 240); m.say(SURE[step])
        begin = time.time()
        if "normal root" in m.expect("Setting it up|normal root shell", 600).group(0):
            raise SystemExit("BAD  the installer stopped\n" + m.seen[-1500:])
        print(f"written in {time.time() - begin:.0f} s")
        m.expect("Enter to restart", 180)
        print(f"installed in {time.time() - begin:.0f} s")
        m.say("")
        m.wait_off(120)
    finally:
        m.stop()
elif step == "again":
    # With a memory of its own the firmware starts what the installer entered there.
    m = Machine(disk, log=out, firmware=firmware, first=not firmware)
    try:
        m.expect(r"TEST start \w+:", 180)
        m.wait_off(90)
    finally:
        m.stop()
else:
    m = Machine(disk, log=f"{out}/installed.log")
    try:
        m.expect("TEST sign-in", 240)
        time.sleep(3)
        m.photo(f"{out}/sign-in.png")
        m.press("zebra71\n")
        m.expect("TEST press", 240)
        m.command("send-key", keys=[{"type": "qcode", "data": key} for key in ("meta_l", "spc")])
        time.sleep(1)
        m.press("wallp")
        m.expect("TEST launcher ok", 30)
        m.expect("TEST admin asks", 60); time.sleep(1)
        m.press("wrong1\n"); m.expect("TEST admin refuses", 40)
        m.photo(f"{out}/admin.png")
        m.press("zebra71\n"); m.expect("TEST admin: ", 40)
        m.expect("TEST lock closed", 40); time.sleep(2)
        m.photo(f"{out}/lock.png")
        m.press("zebra71\n"); m.expect("TEST lock open", 40)
        m.expect("TEST pull me", 60); m.pull_out(45)
        m.expect("TEST pulled:", 90)
        m.expect("TEST done", 120)
        m.photo(f"{out}/installed.png")
    finally:
        m.stop()
