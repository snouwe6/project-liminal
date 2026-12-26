"""Tries the shell as it is in this folder, in the ISO that was built last: try.py OUT STEPS
   STEPS is a Python file; it has the machine m, ask(), shell(), picture() and restart()."""
import json, pathlib, sys, time
import pages
from machine import Machine

out, steps = sys.argv[1], pathlib.Path(sys.argv[2])
repo = pathlib.Path(__file__).resolve().parent.parent
m = Machine(f"{out}/liminal.iso", log=f"{out}/try.log", serial_login=True, memory=4096, folder=repo)


def ask(command, seconds=30):
    m.say(f'echo "<""<$({command})>"">"')
    return m.expect(r"(?s)<<(.*?)>>", seconds).group(1).strip()


def shell(call="state", *words):
    said = ask(f"systemd-run -q --user -M guest@ --pipe qs -p /usr/share/liminal/shell ipc call shell {call} {' '.join(words)} 2>&1")
    try:
        return json.loads(said)
    except ValueError:
        return said


def check(name, got, want):
    print("ok  " if (want(got) if callable(want) else got == want) else "BAD ", name + ":", got, flush=True)


def picture(name):
    m.photo(f"{out}/{name}.png")


def restart():
    """Puts this folder's files in and starts the shell anew."""
    ask("systemctl --user -M guest@ stop liminal-shell; cp -r /mnt/iso/airootfs/usr/. /usr/; cp -r /mnt/iso/airootfs/etc/xdg/. /etc/xdg/; rm -rf /usr/share/liminal/shell/*.qml; "
        "cp /mnt/shell-v1/* /usr/share/liminal/shell/; fc-cache; systemctl --user -M guest@ daemon-reload; "
        "systemctl --user -M guest@ restart liminal-shell", 60)
    time.sleep(4)


def said():
    return ask("journalctl -b _SYSTEMD_USER_UNIT=liminal-shell.service --no-pager -o cat | grep -aE 'WARN|ERROR|qml' | grep -vE 'host portal|UPower. had' | tail -15")


try:
    m.expect(r"root@liminal[^\n]*#", 60)
    ask("mount -t 9p -o trans=virtio,ro folder /mnt; for i in $(seq 90); do systemctl --user -M guest@ -q is-active liminal-shell && break; sleep 1; done", 120)
    time.sleep(3)
    ask("busctl --user -M guest@ call org.kde.KWin /Effects org.kde.kwin.Effects loadEffect s blur")
    exec(compile(steps.read_text(), str(steps), "exec"))
finally:
    m.stop()
