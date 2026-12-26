"""One look for everything: programs, frames, lock, leaving. Used by boot.py on a finished ISO and by try.py while building."""
import time


def run(m, ask, check, picture):
    start = lambda c: ask(f"systemd-run -q --user -M guest@ {c}")
    check("window frames", ask("busctl --user -M guest@ call org.kde.KWin /KWin org.kde.KWin supportInformation | grep -oE 'Plugin: org[^\\\\]*' | head -1"), "Plugin: org.kde.darkly")

    # Windows have no title bar, so all four corners have to be round by themselves: over a white
    # window the very corner of a dark one shows white.
    ask("echo 'import QtQuick; Window { visible: true; visibility: Window.FullScreen; color: \"white\" }' > /tmp/white.qml")
    start("-u white /usr/lib/qt6/bin/qml /tmp/white.qml"); time.sleep(3)
    start("dolphin"); time.sleep(5); picture("dolphin")
    box = m.dark_box()
    check("Dolphin is seen", box, lambda b: b and b[2] - b[0] > 400)
    if box:
        l, t, r, b = box
        for name, at in (("top left", (l + 1, t + 1)), ("top right", (r - 1, t + 1)), ("bottom left", (l + 1, b - 1)), ("bottom right", (r - 1, b - 1))):
            check(f"its corner {name} is round", m.colours(at)[0], lambda c: min(c) > 110)
    ask("systemctl --user -M guest@ stop white; pkill -x dolphin"); time.sleep(1)

    start("kwi"); time.sleep(3); m.press("ls /\n"); time.sleep(1); picture("kwi")
    # The names of folders come in blue unless the terminal has our colours.
    check("the terminal has no blue", m.coloured((145, 125, 980, 145)), 0); ask("pkill -x kwi")
    start("systemsettings"); time.sleep(6); picture("settings"); ask("pkill -x systemsettings")
    # Qt reads a short font line on an older scale, and all words came out black.
    ask("echo 'import QtQuick; Item { Component.onCompleted: { console.log(Qt.application.font.family, Qt.application.font.weight); Qt.quit() } }' > /tmp/font.qml")
    check("the letters", ask("systemd-run -q --user -M guest@ --pipe --wait env QT_FORCE_STDERR_LOGGING=1 /usr/lib/qt6/bin/qml /tmp/font.qml 2>&1 | tail -1"), lambda x: x.endswith("Onest 400"))
    ask("busctl --user -M guest@ call org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt promptShutDown"); time.sleep(3); picture("leaving")
    m.press_key("esc"); time.sleep(1)
    ask("loginctl lock-sessions"); time.sleep(4); picture("lock"); ask("loginctl unlock-sessions"); time.sleep(2)
