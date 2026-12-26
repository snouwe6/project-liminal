"""The notch's pages and changing windows. Used by boot.py on a finished ISO and by try.py while building."""
import time


def run(m, ask, shell, check, picture):
    def until(name, wanted, seconds=5):
        end = time.time() + seconds
        while True:
            state = shell()
            if isinstance(state, dict) and wanted(state) or time.time() > end:
                break
            time.sleep(0.2)
        check(name, {k: v for k, v in state.items() if k != "rows"} if isinstance(state, dict) else state,
              lambda _: isinstance(state, dict) and wanted(state))

    def front(name):
        """The window in front, as KWin's own list has it."""
        until(f"{name} is in front", lambda s: [w["name"] for w in s.get("windows", []) if w["front"]] == [name])

    ask("systemd-run -q --user -M guest@ dolphin"); time.sleep(3)
    ask("systemd-run -q --user -M guest@ kwi")
    until("it knows both windows", lambda s: sorted(w["name"] for w in s.get("windows", [])) == ["Dolphin", "Kwi"], 10)
    front("Kwi")

    m.press_key("meta_l")
    until("Meta opens the page Open", lambda s: s.get("launcher") and s.get("page") == "open")
    m.press_key("ctrl", "2")
    until("Ctrl+2 is Windows", lambda s: s.get("page") == "windows")
    time.sleep(2); picture("windows")
    until("the pictures of the windows live", lambda s: s.get("pictures") == 2)
    until("the one before is chosen", lambda s: s.get("chosen") == 1)
    m.press_key("ret")
    until("Enter closes the notch", lambda s: s.get("launcher") is False)
    front("Dolphin")

    m.press_key("meta_l"); time.sleep(0.4)
    m.press("kwi")
    until("the search finds the open window too", lambda s: any(r.startswith("Kwi") for r in s.get("rows", [])) and s.get("kinds", []).count("window") >= 1)
    time.sleep(0.5); picture("open")
    m.press_key("esc"); until("Escape", lambda s: s.get("launcher") is False)

    for key, name in (("3", "controls"), ("4", "messages"), ("5", "today")):
        m.press_key("meta_l"); time.sleep(0.3)
        m.press_key("ctrl", key)
        until(f"Ctrl+{key} is {name}", lambda s: s.get("page") == name)
        time.sleep(0.8); picture(name)
        m.press_key("esc"); until(f"{name} closes", lambda s: s.get("launcher") is False)

    m.press_key("meta_l"); time.sleep(0.3)
    m.press_key("ctrl", "2"); time.sleep(1)
    m.press("k")
    until("typing leads back to the search", lambda s: s.get("page") == "open" and s.get("query") == "k")
    m.press_key("esc"); time.sleep(0.5)

    m.press_key("meta_l"); time.sleep(0.3)
    m.press_key("ctrl", "2"); time.sleep(1)
    m.press_key("ctrl", "w")
    until("Ctrl+W closes the chosen window", lambda s: [w["name"] for w in s.get("windows", [])] == ["Dolphin"], 8)
    m.press_key("esc"); until("and it closes", lambda s: s.get("launcher") is False)

    # By hand: it goes where the finger goes, and where that was going decides.
    for finger in (False, True):
        by = "a finger" if finger else "the pointer"
        m.drag((640, 15), (640, 45), finger); until(f"a short pull with {by} falls back", lambda s: s.get("launcher") is False)
        time.sleep(0.6)
        m.drag((640, 15), (640, 330), finger); until(f"a pull with {by} opens it", lambda s: s.get("launcher") is True)
        time.sleep(0.8)
        m.drag((740, 30), (740, 30), finger, 0.05); until("a tap in the head does nothing", lambda s: s.get("launcher") is True)
        # The tab Windows: from the left second of five.
        state = shell()
        m.drag((524, 60 + 48 + 44 * len(state["rows"]) + 12 + 25), (524, 60 + 48 + 44 * len(state["rows"]) + 12 + 25), finger, 0.05)
        until(f"{by} changes the page", lambda s: s.get("page") == "windows")
        time.sleep(0.8)
        m.drag((740, 40), (740, 2), finger, 0.12); until(f"pushed up with {by} it closes", lambda s: s.get("launcher") is False)
        time.sleep(0.8)
