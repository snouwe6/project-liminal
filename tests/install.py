"""Answers the installer's questions, then signs in to the installed system.
   install.py install|start ISO-OR-- DISK FOLDER-FOR-LOGS
   install.py again - DISK LOG    only starts it and waits until it switches itself off"""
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


step, iso, disk, out = sys.argv[1:]
if step == "install":
    m = Machine(iso, disk, log=f"{out}/install.log", serial_login=True)
    try:
        if "Stopped" in m.expect(r"Where to\?|Stopped:.*", 240).group(0):
            why(m)
        choices = m.expect(r"(?s)gone\.(.*)Number", 60).group(1)
        lines = [x.strip() for x in choices.splitlines() if x.strip()]
        print("offered:", lines)
        # Which of the two drives is sda changes from start to start.
        assert len(lines) == 1 and re.search(r"/dev/sd[ab]4 +26 GB", lines[0]) and "Apple" in lines[0], "BAD  wrong choices"
        m.photo(f"{out}/installer.png")
        m.say("1")
        m.expect("Your name", 30); m.say("Tester")          # refused: capital letter
        m.expect("Your name", 10); m.say("tester")
        m.expect("Password:", 10); m.say("one")
        m.expect("Once more:", 10); m.say("two")
        m.expect("not the same", 10)
        m.expect("Password:", 10); m.say("zebra71")
        m.expect("Once more:", 10); m.say("zebra71")
        m.expect("big city", 10); m.say("paris")
        m.expect("Type ERASE", 240); m.say("ERASE")
        begin = time.time()
        m.expect("Setting it up", 600)
        print(f"written in {time.time() - begin:.0f} s")
        m.expect("Enter to restart", 180)
        print(f"installed in {time.time() - begin:.0f} s")
        m.say("")
        m.wait_off(120)
    finally:
        m.stop()
elif step == "again":
    m = Machine(disk, log=out)
    try:
        m.expect("TEST start [234]:", 180)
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
