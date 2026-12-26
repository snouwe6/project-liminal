pragma Singleton
import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import ".."
import "../settings/system" as System
import "search.js" as Search

// The launcher: what was typed, what fits it, and what happens on Enter.
Singleton {
  id: root
  readonly property int most: 7
  property string opened: "" // the screen it is open on, or none
  property string query: ""
  // {kind, id, name, title, hint, icon, words}. Changes only with the text, never under the finger.
  property var rows: []
  property int chosen: 0
  property bool sure: false // Enter was pressed once on something that ends the session

  property bool copies: false // it looks through what was copied, not through programs
  readonly property int copied: Clipboard.texts.length

  function open(text, output, among) {
    copies = among === "copies";
    query = text;
    search();
    opened = output || Compositor.focusedOutputName || Quickshell.screens[0].name;
  }
  function close() { opened = ""; }
  function toggle(text) { if (opened && !text) close(); else open(text, ""); }
  function toggleCopies() { if (opened && copies) close(); else open("", opened, "copies"); }
  onQueryChanged: search()

  // ── What there is ──────────────────────────────────────────────────────────
  readonly property var commands: [
    {name: "Settings", run: ["settings"]},
    {name: "Appearance", run: ["settings", "appearance"], words: ["theme", "dark", "light", "glass", "frosted", "notch"]},
    {name: "Wallpaper", run: ["settings", "wallpaper"], words: ["background", "picture"]},
    {name: "Displays", run: ["settings", "display"], words: ["screen", "monitor", "resolution", "scale"]},
    {name: "Mouse and touchpad", run: ["settings", "mouse"], words: ["pointer", "scroll", "gestures"]},
    {name: "Shortcuts", run: ["settings", "keybinds"], words: ["keys", "keybinds"]},
    {name: "Keyboard language", run: ["settings", "keyboard"], words: ["layout"]},
    {name: "Password and fingerprints", run: ["settings", "security"], words: ["security"]},
    {name: "Date and time", run: ["settings", "time"], words: ["clock", "timezone"]},
    {name: "Updates", run: ["settings", "updates"], words: ["upgrade"]},
    {name: "About this computer", run: ["settings", "information"], words: ["system", "information", "memory"]},
    {name: "Wi-Fi", run: ["wifi"], words: ["wifi", "network", "internet"]},
    {name: "Sound", run: ["sound"], words: ["audio", "volume", "speaker", "microphone"]},
    {name: "Bluetooth", run: ["bluetooth"], words: ["headphones", "devices"]},
    {name: "Battery", run: ["battery"], words: ["power"]},
    {name: "Keyboard on the screen", run: ["keyboard"], words: ["touch", "type", "tablet"]},
    {name: "Clipboard", copies: true, words: ["copied", "paste", "history"]},
    {name: "Calendar", run: ["calendar"], words: ["date"]},
    {name: "Notifications", run: ["notifications"], words: ["messages"]},
    {name: System.Idle.awake ? "Allow sleep" : "Stay awake", id: "liminal:awake", run: ["awake"], words: ["caffeine", "sleep", "idle"]},
    {name: "Lock", session: "lock"},
    {name: "Sleep", session: "suspend", words: ["suspend"]},
    {name: "Restart", session: "reboot", ask: "restart", words: ["reboot"]},
    {name: "Power off", session: "shutdown", ask: "power off", words: ["shutdown", "shut"]}
  ].map(one => Object.assign({kind: "command", id: "liminal:" + one.name, title: one.name, hint: "Liminal",
                              icon: Qt.resolvedUrl("../assets/" + (one.session ? "lock" : "settings") + ".svg")}, one))

  // The same program from two sources is one program.
  readonly property var programs: {
    const seen = new Set();
    return DesktopEntries.applications.values.filter(entry => {
      const name = Search.plain(entry.name), known = seen.has(name);
      seen.add(name);
      return name && !known;
    }).map(entry => ({kind: "program", id: entry.id, name: entry.name, title: entry.name, hint: "", entry: entry, iconName: entry.icon,
                      words: [entry.genericName, ...entry.keywords, String(entry.command[0] ?? "").split("/").pop()]}));
  }

  function search() {
    sure = false;
    chosen = 0;
    if (copies) {
      const plain = text => text.replace(/\s+/g, " ").trim(), wanted = plain(query).toLowerCase();
      rows = Clipboard.texts.map((text, i) => ({kind: "copy", id: String(i), text: text, title: plain(text.slice(0, 5000)), hint: "", icon: Qt.resolvedUrl("../assets/copy.svg")}))
          .filter(row => row.title.toLowerCase().includes(wanted)).slice(0, most);
      return;
    }
    const text = query.trim(), sum = Search.calculate(text);
    if (!text) { rows = []; return; }
    const windows = Compositor.titledWindows()
        .map(w => ({kind: "window", id: "window:" + w.id, window: w.id, name: w.title, title: w.title, hint: w.hidden ? "Hidden window" : "Window", iconName: w.iconName}));
    const found = Search.order([...programs, ...commands, ...windows], text, memory.picked, memory.recent);
    rows = (sum === null ? [] : [{kind: "sum", id: "", title: sum, hint: "Copy", icon: Qt.resolvedUrl("../assets/check.svg")}])
        .concat(found).slice(0, most).map(row => Object.assign({}, row, {
          icon: row.icon ?? Icons.path(row.iconName),
          hint: row.kind === "program" && Compositor.windowOf(row.name, row.id) ? "Open" : row.hint
        }));
  }

  // ── What happens ───────────────────────────────────────────────────────────
  function move(steps) { if (rows.length) chosen = (chosen + steps + rows.length) % rows.length; }
  function choose(index) { if (index !== chosen) { chosen = index; sure = false; } }

  // `another` starts a program again although it is open.
  function pick(another) {
    const row = rows[chosen];
    if (!row) return;
    if (row.ask && !sure) { sure = true; return; }
    if (row.kind === "program" || row.kind === "command") remember(row.id);
    if (row.copies) return open("", opened, "copies");
    close();
    if (row.kind === "copy") Clipboard.copy(row.text);
    else if (row.kind === "sum") Quickshell.execDetached(["wl-copy", "--", row.title]);
    else if (row.kind === "window") Compositor.focusWindow(row.window);
    else if (row.session) Quickshell.execDetached(["python3", Quickshell.shellDir + "/settings/session.py", row.session]);
    else if (row.run) Quickshell.execDetached(["liminal", ...row.run]);
    else if (another || !Compositor.focusApp(row.name, row.id)) start(row.entry);
  }
  // Words, never a line for a shell: nothing in a name or a path can be read as a command.
  function start(entry) {
    Quickshell.execDetached(["bash", Quickshell.shellDir + "/launcher/start.sh", entry.name, entry.workingDirectory,
                             ...(entry.runInTerminal ? ["kitty", "--"] : []), ...entry.command]);
  }

  // What was picked for which text, and what was used lately. A hundred of each.
  function remember(id) {
    const text = Search.plain(query), picked = Object.assign({}, memory.picked);
    delete picked[text]; // to the end, as the newest
    picked[text] = id;
    for (const old of Object.keys(picked).slice(0, -100)) delete picked[old];
    memory.picked = picked;
    memory.recent = [id, ...memory.recent.filter(other => other !== id)].slice(0, 100);
    file.writeAdapter();
  }
  FileView {
    id: file
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/liminal/launcher.json"
    printErrors: false
    atomicWrites: true
    JsonAdapter {
      id: memory
      property var picked: ({})
      property var recent: []
    }
  }
}
