"""Starts the ISO and checks the live system from its serial line: boot.py OUT
   OUT/desktop.png and OUT/program.png show its screen: look at them, no check here sees what they look like."""
import sys, time
from machine import Machine

out, bad = sys.argv[1], 0
m = Machine(f"{out}/liminal.iso", log=f"{out}/boot.log", serial_login=True, memory=4096)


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
    check("its name", ask(". /etc/os-release; echo $PRETTY_NAME, $ID_LIKE"), "Project Liminal, arch")
    check("language", ask("locale 2>&1 | head -1"), "LANG=en_US.UTF-8")

    check("room for changes, GB", ask("df -BG --output=size / | tail -1 | tr -dc 0-9"), lambda x: int(x) >= 1)

    # What installing copies. Nobody may get into it without a password: that is only for the stick.
    image = "/run/archiso/airootfs"
    check("image: root is locked", ask(f"grep ^root: {image}/etc/shadow | cut -d: -f2"), "!*")
    check("image: no person in it", ask(f"awk -F: '$3 >= 1000 && $3 < 60000' {image}/etc/passwd"), "")
    check("image: nobody signed in by itself", ask(f"grep -rilE 'autologin' {image}/etc | tr '\\n' ' '"), "")
    check("image: nothing without a password", ask(f"grep -rs '^[^#]*NOPASSWD' {image}/etc"), "")

    # The desktop, as the guest who is signed in on the stick.
    ask("for i in $(seq 90); do systemctl --user -M guest@ -q is-active plasma-plasmashell && break; sleep 1; done", 120)
    print(f"desktop after {time.time() - begin:.0f} s")
    time.sleep(8)  # until it has drawn itself
    check("session", ask("loginctl show-session $(loginctl show-seat seat0 -P ActiveSession) -P Name -P Type -P Desktop | xargs"), "guest KDE wayland")
    check("KWin answers", ask("busctl --user -M guest@ call org.kde.KWin /KWin org.kde.KWin supportInformation | grep -o 'Operation Mode: [A-Za-z]*'"), "Operation Mode: Wayland")
    check("KWin draws", ask("busctl --user -M guest@ call org.kde.KWin /KWin org.kde.KWin supportInformation | grep -o 'Compositing is active'"), "Compositing is active")
    check("Plasma's panels", ask("systemctl --user -M guest@ is-active plasma-plasmashell"), "active")
    check("sound", ask("systemctl --user -M guest@ is-active pipewire pipewire-pulse.socket wireplumber | xargs"), "active active active")
    check("services of the guest that failed", ask("systemctl --user -M guest@ --failed --no-legend --plain"), "")
    check("services that failed since", ask("systemctl --failed --no-legend --plain"), "")
    check("the guest may install", ask("runuser -u guest -- sudo -n id -un"), "root")
    check("Bluetooth is ready", ask("systemctl is-enabled bluetooth"), "enabled")
    check("KDE's terminal", ask("runuser -u guest -- kreadconfig6 --file kdeglobals --group General --key TerminalApplication"), "kitty")
    check("Quickshell fits the Qt that is here", ask("runuser -u guest -- qs --version 2>&1 | tail -1"), lambda x: x.lower().startswith("quickshell"))
    m.photo(f"{out}/desktop.png")
    ask("systemd-run -q --user -M guest@ kitty --hold sh -c 'cat /etc/os-release; uname -r'"); time.sleep(4)
    check("a program stays open", ask("pgrep -xc kitty"), "1")
    m.photo(f"{out}/program.png")
    print("memory in use:", ask("free -m | awk '/Mem/ {print $3}'"), "MB")
    print("start:", ask("systemd-analyze | head -1"))
    print("programs that crashed:", ask("coredumpctl --no-legend --no-pager 2>/dev/null | awk '{print $(NF-1)}' | xargs") or "none")
    print("complaints:\n" + ask("journalctl -b -p err --no-pager -o cat | sort | uniq -c | sort -rn | head -25"))
finally:
    m.stop()
sys.exit(bad > 0)
