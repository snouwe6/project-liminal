"""Starts the ISO and checks the live system from its serial line: boot.py OUT"""
import sys, time
from machine import Machine

out, bad = sys.argv[1], 0
m = Machine(f"{out}/liminal.iso", log=f"{out}/boot.log", serial_login=True)


def ask(command, seconds=30):
    """What a command prints in the live system."""
    m.say(f'echo "<""<$({command})>"">"')  # in two halves, so that the question is not taken for the answer
    return m.expect(r"(?s)<<(.*?)>>", seconds).group(1).strip()


def check(name, got, want):
    global bad
    ok = want(got) if callable(want) else got == want
    print(f"ok   {name}: {got}" if ok else f"BAD  {name}: {got}", flush=True)
    bad += not ok


try:
    begin = time.time()
    m.expect(r"root@liminal[^\n]*#", 60)
    print(f"console after {time.time() - begin:.0f} s")
    check("system is up", ask("systemctl is-system-running --wait", 120), "running")
    check("failed services", ask("systemctl --failed --no-legend --plain"), "")
    check("kernel", ask("uname -r"), lambda x: "cachyos" in x)
    check("started by UEFI", ask("test -d /sys/firmware/efi && echo yes"), "yes")
    check("network", ask("nm-online -q -t 30 && echo yes", 40), "yes")
    check("root is", ask("findmnt -no FSTYPE /"), "overlay")
    check("root's folder is closed to others", ask("stat -c %a /root"), "750")
    check("whole system is readable", ask("ls /run/archiso/airootfs/usr/bin/pacman"), "/run/archiso/airootfs/usr/bin/pacman")
    m.photo(f"{out}/boot.png")
finally:
    m.stop()
sys.exit(bad > 0)
