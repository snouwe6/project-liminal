"""One row of windows under three fingers. Used by boot.py on a finished ISO and by try.py while building."""
import base64, json, pathlib, time, zlib


def run(m, ask, check, picture):
    # The touchpad goes into the machine over its serial line.
    tool = base64.b64encode(zlib.compress(pathlib.Path(__file__).with_name("pad.py").read_bytes(), 9)).decode()
    ask("rm -f /tmp/pad.b64")
    for i in range(0, len(tool), 700):
        ask(f"printf %s {tool[i:i + 700]} >> /tmp/pad.b64")
    ask("python3 -c 'import base64, zlib; open(\"/tmp/pad.py\", \"wb\").write(zlib.decompress(base64.b64decode(open(\"/tmp/pad.b64\").read())))'; "
        "modprobe uinput; systemd-run -q -u pad python3 /tmp/pad.py /tmp/pad"); time.sleep(2)
    check("there is a touchpad", ask("systemctl is-active pad"), "active")
    swipe = lambda fingers, right, down=0, seconds=0.3, hold=0: ask(f"echo {fingers} {right} {down} {seconds} {hold} > /tmp/pad")

    # KWin itself says where windows are.
    ask("echo 'console.error(\"SEE \" + JSON.stringify(workspace.stackingOrder.filter(w => w.normalWindow).map(w => "
        "[w.resourceClass + (w.transient ? \"?\" : \"\"), Math.round(w.x), Math.round(w.y), Math.round(w.width), Math.round(w.height), w.active])))' > /tmp/see.js")
    def windows():
        ask("n=$(busctl --user -M guest@ -j call org.kde.KWin /Scripting org.kde.kwin.Scripting loadScript s /tmp/see.js | grep -oE '[0-9]+' | tail -1); "
            "busctl --user -M guest@ call org.kde.KWin /Scripting/Script$n org.kde.kwin.Script run; busctl --user -M guest@ call org.kde.KWin /Scripting org.kde.kwin.Scripting unloadScript s /tmp/see.js; sleep 0.2")
        said = ask("journalctl -b _UID=1000 --no-pager -o cat | grep -a 'SEE \\[' | tail -1 | sed 's/.*SEE //'")
        try:
            return {w[0].split(".")[-1]: w[1:] for w in json.loads(said) if w[0] != "quickshell"}
        except ValueError:
            print("   windows:", said)
            return {}
    start = lambda c: ask(f"systemd-run -q --user -M guest@ {c}")
    wide, tall = m.size
    middle = lambda w: abs(w[0] + w[2] / 2 - wide / 2) < 3
    front = lambda all: [name for name, w in all.items() if w[4]]

    start("dolphin"); time.sleep(4); start("kwi"); time.sleep(3); start("systemsettings"); time.sleep(5)
    all = windows()
    check("three windows, the last in the middle", all, lambda a: len(a) == 3 and middle(a["systemsettings"]) and front(a) == ["systemsettings"])
    check("side by side, in the order they came", all, lambda a: len(a) == 3 and a["dolphin"][0] + a["dolphin"][2] < a["kwi"][0] + 1 and a["kwi"][0] + a["kwi"][2] < a["systemsettings"][0])
    check("the neighbour shows at the side", all, lambda a: "kwi" in a and 0 < a["kwi"][0] + a["kwi"][2] < wide * 0.15)
    picture("row")

    # Held halfway, let go, back, and further.
    swipe(3, 10, seconds=0.4, hold=6); time.sleep(1.5)  # 21 mm are one window
    held = windows(); picture("row-held")
    check("three fingers hold it between two windows", held, lambda a: "systemsettings" in a and 100 < a["systemsettings"][0] - all["systemsettings"][0] < 900)
    time.sleep(6)
    m.press_key("meta_l", "right"); time.sleep(1.2)
    swipe(3, 45, seconds=0.25); time.sleep(1.5)
    check("a swipe goes one window on", windows(), lambda a: len(a) == 3 and front(a) != ["systemsettings"] and middle(a[front(a)[0]]))
    m.press_key("meta_l", "right"); time.sleep(1.2)
    m.press_key("meta_l", "right"); time.sleep(1.2)
    check("Meta+Right goes to the last", windows(), lambda a: front(a) == ["systemsettings"] and middle(a["systemsettings"]))
    swipe(3, -45, seconds=0.25); time.sleep(1.5)
    check("beyond the last there is nothing", windows(), lambda a: front(a) == ["systemsettings"] and middle(a["systemsettings"]))
    swipe(3, 5, seconds=0.4, hold=0.3); time.sleep(1.5)
    check("a small pull falls back", windows(), lambda a: front(a) == ["systemsettings"] and middle(a["systemsettings"]))
    m.drag((30, 400), (30, 400), seconds=0.05); time.sleep(1.5)
    check("a click on the neighbour brings it", windows(), lambda a: front(a) == ["kwi"] and middle(a["kwi"]))
    picture("row-neighbours")
    ask("busctl --user -M guest@ call org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component invokeShortcut s 'Window Fullscreen'"); time.sleep(1.2)
    check("a film fills the screen", windows(), lambda a: a["kwi"][:4] == [0, 0, wide, tall])
    swipe(3, 45); time.sleep(1.2)
    check("and three fingers leave it alone", windows(), lambda a: a["kwi"][:4] == [0, 0, wide, tall] and front(a) == ["kwi"])
    ask("busctl --user -M guest@ call org.kde.kglobalaccel /component/kwin org.kde.kglobalaccel.Component invokeShortcut s 'Window Fullscreen'"); time.sleep(1.2)
    check("back from it, it stands in the row", windows(), lambda a: middle(a["kwi"]) and a["kwi"][2] == all["kwi"][2])
    m.press_key("meta_l", "left"); time.sleep(1.2)
    m.press_key("ctrl", "shift", "n"); time.sleep(2)
    asks = windows(); picture("row-question")
    check("a question stands over its window", asks, lambda a: "dolphin?" in a and middle(a["dolphin?"]) and middle(a["dolphin"]))
    swipe(3, -45); time.sleep(1.5)
    check("and goes along with it", windows(), lambda a: "dolphin?" in a and abs((a["dolphin?"][0] - a["dolphin"][0]) - (asks["dolphin?"][0] - asks["dolphin"][0])) < 3 and middle(a["kwi"]))
    m.press_key("meta_l", "left"); time.sleep(1.2); m.press_key("esc"); time.sleep(0.8)
    # How far the neighbour goes in its largest single step tells gliding from jumping.
    ask("echo 'for (const w of workspace.stackingOrder) if (w.normalWindow && w.resourceClass != \"quickshell\" && w.resourceClass != \"org.kde.kwi\") { let x = w.x; "
        "w.frameGeometryChanged.connect(() => { console.error(\"STEP \" + Math.round(Math.abs(w.x - x))); x = w.x; }); }' > /tmp/step.js; "
        "n=$(busctl --user -M guest@ -j call org.kde.KWin /Scripting org.kde.kwin.Scripting loadScript s /tmp/step.js | grep -oE '[0-9]+' | tail -1); "
        "busctl --user -M guest@ call org.kde.KWin /Scripting/Script$n org.kde.kwin.Script run")
    m.press_key("meta_l", "right"); time.sleep(1.2)
    ask("journalctl --sync; date +%s.%N > /tmp/when; pkill -x kwi"); time.sleep(1.5)
    check("the row glides together when one closes, largest step", ask("journalctl -b _UID=1000 --since @$(cat /tmp/when) --no-pager -o cat | grep -a 'STEP' | grep -oE '[0-9]+$' | sort -n | tail -1") or "0",
          lambda x: 0 < int(x) < 400)
    check("one closes and another takes its place", windows(), lambda a: len(a) == 2 and len(front(a)) == 1 and middle(a[front(a)[0]]))
    swipe(3, 10, seconds=0.4, hold=4); time.sleep(0.8); start("kwi"); time.sleep(6)
    late = windows()
    check("one that opens during a swipe finds its place", late, lambda a: len(a) == 3 and len(front(a)) == 1 and middle(a[front(a)[0]])
          and sorted(w[0] for w in a.values())[1] - sorted(w[0] for w in a.values())[0] == 1042 == sorted(w[0] for w in a.values())[2] - sorted(w[0] for w in a.values())[1])
    ask("pkill -x kwi; pkill -x dolphin; pkill -x systemsettings; systemctl stop pad"); time.sleep(1)
