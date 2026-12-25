"""Answers the installer's questions, then signs in to the installed system.
   install.py install|start ISO-OR-- DISK FOLDER-FOR-LOGS"""
import sys, time
from machine import Machine

step, iso, disk, out = sys.argv[1:]
if step == "install":
    m = Machine(iso, disk, log=f"{out}/install.log", serial_login=True)
    try:
        m.expect(r"Where to\?", 240)
        choices = m.expect(r"(?s)gone\.(.*)Number", 60).group(1)
        lines = [x.strip() for x in choices.splitlines() if x.strip()]
        print("offered:", lines)
        assert len(lines) == 1 and "/dev/sdb4" in lines[0] and "Apple" in lines[0], "BAD  wrong choices"
        m.photo(f"{out}/installer.png")
        m.say("1")
        m.expect("Your name", 30); m.say("Tester")          # refused: capital letter
        m.expect("Your name", 10); m.say("tester")
        m.expect("Password:", 10); m.say("one")
        m.expect("Once more:", 10); m.say("two")
        m.expect("not the same", 10)
        m.expect("Password:", 10); m.say("secret")
        m.expect("Once more:", 10); m.say("secret")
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
else:
    m = Machine(disk, log=f"{out}/installed.log")
    try:
        m.expect("TEST sign-in", 240)
        time.sleep(3)
        m.photo(f"{out}/sign-in.png")
        m.press("tester\n"); time.sleep(2); m.press("secret\n")
        m.expect("TEST done", 240)
        m.photo(f"{out}/installed.png")
    finally:
        m.stop()
