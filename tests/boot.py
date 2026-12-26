"""Starts the ISO and checks the live system from its serial line: boot.py OUT
   The pictures in OUT show its screen: look at them, no check here sees what they look like."""
import json, sys, time
import look, pages, row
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


def contrast(a, b):
    """How well one colour reads on another, 1 to 21 (WCAG).

    >>> contrast((255, 255, 255), (0, 0, 0))
    21.0
    """
    def light(colour):
        parts = [v / 255 / 12.92 if v <= 10 else ((v / 255 + 0.055) / 1.055) ** 2.4 for v in colour]
        return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]
    dark, bright = sorted((light(a), light(b)))
    return round((bright + 0.05) / (dark + 0.05), 1)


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
    ask("for i in $(seq 90); do systemctl --user -M guest@ -q is-active liminal-shell && break; sleep 1; done", 120)
    print(f"desktop after {time.time() - begin:.0f} s")
    time.sleep(6)  # until it has drawn itself
    check("session", ask("loginctl show-session $(loginctl show-seat seat0 -P ActiveSession) -P Name -P Type -P Desktop | xargs"), "guest KDE wayland")
    check("KWin answers", ask("busctl --user -M guest@ call org.kde.KWin /KWin org.kde.KWin supportInformation | grep -o 'Operation Mode: [A-Za-z]*'"), "Operation Mode: Wayland")
    check("KWin draws", ask("busctl --user -M guest@ call org.kde.KWin /KWin org.kde.KWin supportInformation | grep -o 'Compositing is active'"), "Compositing is active")
    # KWin leaves blur out when it has to draw without a graphics chip, as here.
    check("frosted glass", ask("busctl --user -M guest@ call org.kde.KWin /Effects org.kde.kwin.Effects loadEffect s blur"), "b true")
    check("sound", ask("systemctl --user -M guest@ is-active pipewire pipewire-pulse.socket wireplumber | xargs"), "active active active")
    check("the guest may install", ask("runuser -u guest -- sudo -n id -un"), "root")
    check("Bluetooth is ready", ask("systemctl is-enabled bluetooth"), "enabled")
    check("KDE's terminal", ask("runuser -u guest -- kreadconfig6 --file kdeglobals --group General --key TerminalApplication"), "kwi")

    check("nothing covers it", ask("pgrep -xc ksplashqml"), "0")

    check("the keyboard on the screen is there", ask("busctl --user -M guest@ get-property org.kde.KWin /VirtualKeyboard org.kde.kwin.VirtualKeyboard available"), "b true")

    # Our shell, where Plasma's panels would be.
    def shell():
        """What the shell says about itself: launcher (open or not), rows, chosen, says."""
        try:
            return json.loads(ask("systemd-run -q --user -M guest@ --pipe qs -p /usr/share/liminal/shell ipc call shell state 2>/dev/null"))
        except ValueError:
            return {}

    def until(name, wanted, seconds=5):
        end = time.time() + seconds
        while not wanted(state := shell()) and time.time() < end:
            time.sleep(0.3)
        check(name, state, wanted)

    check("our shell", ask("systemctl --user -M guest@ is-active liminal-shell"), "active")
    check("Plasma's panels stay away", ask("systemctl --user -M guest@ is-active plasma-plasmashell"), "inactive")
    until("it rests", lambda x: x.get("launcher") is False and x.get("says") == "")
    m.photo(f"{out}/desktop.png")
    took = ask("s=$(date +%s%N); busctl --user -M guest@ call org.freedesktop.Notifications /org/freedesktop/Notifications "
               "org.freedesktop.Notifications Notify 'susssasa{sv}i' Test 0 '' 'Headphones connected' 'Battery 80%' 0 0 -- -1 >/dev/null 2>&1; "
               "echo $(( ($(date +%s%N) - s) / 1000000 ))", 40)
    check("a notification is taken at once, ms", took, lambda x: int(x) < 1000)
    until("the notch says it", lambda x: "Headphones connected" in x.get("says", ""))
    time.sleep(0.6); m.photo(f"{out}/says.png")
    until("and is quiet again", lambda x: x.get("says") == "", 12)

    m.press_key("meta_l")
    until("Meta opens the launcher", lambda x: x.get("launcher") is True and len(x.get("rows", [])) >= 4)
    time.sleep(0.6); m.photo(f"{out}/launcher.png")
    m.press_key("esc")
    until("Escape closes it", lambda x: x.get("launcher") is False)
    m.press_key("meta_l"); until("Meta again", lambda x: x.get("launcher") is True)
    m.press("term")
    until("typing finds the terminal", lambda x: (x.get("rows") or [""])[0] == "Kwi")
    time.sleep(0.4); m.photo(f"{out}/search.png")
    m.press_key("ret")
    check("Enter opens it", ask("for i in $(seq 20); do pgrep -x kwi >/dev/null && break; sleep 0.5; done; sleep 2; pgrep -xa kwi"), lambda x: len(x.splitlines()) == 1)
    until("and the launcher is gone", lambda x: x.get("launcher") is False)
    time.sleep(3); m.press("uname -r\n"); time.sleep(1)
    m.photo(f"{out}/program.png")
    ask("busctl --user -M guest@ call org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component invokeShortcut s 'Window Fullscreen'"); time.sleep(1.5)
    m.photo(f"{out}/fullscreen.png") # no notch in it
    m.press_key("meta_l"); until("the launcher comes over a full screen", lambda x: x.get("launcher") is True); time.sleep(0.6)
    m.photo(f"{out}/fullscreen-launcher.png"); time.sleep(0.5); m.press_key("esc")
    until("and goes", lambda x: x.get("launcher") is False)
    # The worst thing glass can lie on is a white window.
    ask("echo 'import QtQuick; Window { visible: true; visibility: Window.FullScreen; color: \"white\" }' > /tmp/white.qml; "
        "systemd-run -q --user -M guest@ -u white /usr/lib/qt6/bin/qml /tmp/white.qml"); time.sleep(3)
    m.press_key("meta_l"); until("the launcher over white", lambda x: x.get("launcher") is True); time.sleep(0.6)
    m.photo(f"{out}/white.png")
    white, glass, chosen = m.colours((100, 600), (780, 175), (780, 130))
    check("the window behind is white", white, (255, 255, 255))
    check("words on the glass", contrast((255, 255, 255), glass), lambda x: x >= 7)
    check("words on the chosen row", contrast((255, 255, 255), chosen), lambda x: x >= 4.5)
    m.press_key("esc"); ask("systemctl --user -M guest@ stop white; pkill -x kwi"); time.sleep(1)
    look.run(m, ask, check, lambda name: m.photo(f"{out}/{name}.png"))
    pages.run(m, ask, shell, check, lambda name: m.photo(f"{out}/{name}.png"))
    ask("pkill -x dolphin"); time.sleep(1)
    row.run(m, ask, check, lambda name: m.photo(f"{out}/{name}.png"))
    check("volume keys have an owner", ask("busctl --user -M guest@ call org.kde.kglobalaccel /component/kmix org.kde.kglobalaccel.Component shortcutNames | grep -o increase_volume | head -1"), "increase_volume")
    print("memory of the shell:", ask("p=$(systemctl --user -M guest@ show -P MainPID liminal-shell); awk '/^Pss:/ {print int($2 / 1024)}' /proc/$p/smaps_rollup"), "MB")
    print("its processor time over 10 s at rest:", ask("p=$(systemctl --user -M guest@ show -P MainPID liminal-shell); t() { awk '{print $14 + $15}' /proc/$p/stat; }; a=$(t); sleep 10; echo $(( ($(t) - a) * 10 ))"), "ms")
    # (Qt asks the portal for a name the connection already has, which nothing here uses, and
    # remarks that UPower started while it looked. KPipeWire speaks of every picture of a window that
    # ends, and there is no Bluetooth in this machine.)
    check("complaints of the shell", ask("journalctl -b _SYSTEMD_USER_UNIT=liminal-shell.service --no-pager -o cat | grep -E 'WARN|ERROR' | grep -vE 'Failed to register with host portal|UPower. had owner|kpipewire_logging|org.bluez' | sort -u | head -8"), "")
    check("services of the guest that failed", ask("systemctl --user -M guest@ --failed --no-legend --plain"), "")
    check("services that failed since", ask("systemctl --failed --no-legend --plain"), "")
    print("memory in use:", ask("free -m | awk '/Mem/ {print $3}'"), "MB")
    print("start:", ask("systemd-analyze | head -1"))
    print("programs that crashed:", ask("coredumpctl --no-legend --no-pager 2>/dev/null | awk '{print $(NF-1)}' | sort | uniq -c | xargs") or "none")
    print("complaints:\n" + ask("journalctl -b -p err --no-pager -o cat | sort | uniq -c | sort -rn | head -25"))
    # Last, because it ends our shell: a computer without any way to open a program is the worst that can happen.
    ask("for i in $(seq 40); do systemctl --user -M guest@ -q is-failed liminal-shell && break; systemctl --user -M guest@ kill -s SEGV liminal-shell 2>/dev/null; sleep 1; done", 60)
    check("when ours keeps failing, Plasma's panels come", ask("for i in $(seq 20); do systemctl --user -M guest@ -q is-active plasma-plasmashell && break; sleep 1; done; systemctl --user -M guest@ is-active plasma-plasmashell", 40), "active")
    time.sleep(6); m.photo(f"{out}/fallback.png")
    ask("systemctl --user -M guest@ stop liminal-fallback")  # as the end of the session does
    check("and the next session tries ours again", ask("ls /run/user/1000/liminal-shell-failed 2>/dev/null"), "")
finally:
    m.stop()
sys.exit(bad > 0)
