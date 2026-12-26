pragma Singleton
import QtQuick
import Quickshell
import "search.js" as Search

// The open notch: on which screen, which page, what is chosen, and what happens on Enter.
Singleton {
  id: root
  property string output: "" // the screen it is open on, or none
  property string page: "open"
  property int turned: 1 // which way the last page went
  property string query: ""
  property int chosen: 0
  readonly property int most: 6
  readonly property var pages: [
    {id: "open", name: qsTr("Open")}, {id: "windows", name: qsTr("Windows")}, {id: "controls", name: qsTr("Controls")},
    {id: "messages", name: qsTr("Messages")}, {id: "today", name: qsTr("Today")}]
  readonly property int number: pages.findIndex(one => one.id === page)

  function begin(where) {
    const known = Quickshell.screens.some(screen => screen.name === where);
    query = ""; page = "open"; chosen = 0;
    output = known ? where : Quickshell.screens[0].name;
  }
  function toggle(where) { if (output !== "") close(); else begin(where); }
  function close() { output = ""; }
  Connections { // its screen was unplugged
    target: Quickshell
    function onScreensChanged() { if (!Quickshell.screens.some(screen => screen.name === root.output)) root.close(); }
  }
  function show(at) {
    const to = Math.max(0, Math.min(pages.length - 1, at));
    if (to === number) return;
    turned = to > number ? 1 : -1;
    page = pages[to].id;
    // The one before the window in use: Enter goes back to it, as Alt+Tab does.
    chosen = page === "windows" && Tasks.list.length > 1 ? 1 : 0;
  }

  // Plasma's own dialog asks once more before it ends anything.
  function ask(what) { return ["busctl", "--user", "call", "org.kde.LogoutPrompt", "/LogoutPrompt", "org.kde.LogoutPrompt", what]; }
  readonly property var commands: [
    {id: "lock", sign: "lock", name: qsTr("Lock"), words: ["screen"], icon: "system-lock-screen", run: ["loginctl", "lock-session"]},
    {id: "sleep", sign: "sleep", name: qsTr("Sleep"), words: ["suspend"], icon: "system-suspend", run: ["systemctl", "suspend"]},
    {id: "leave", sign: "leave", name: qsTr("Log out"), words: ["leave"], icon: "system-log-out", run: ask("promptLogout")},
    {id: "restart", sign: "restart", name: qsTr("Restart"), words: ["reboot"], icon: "system-reboot", run: ask("promptReboot")},
    {id: "off", sign: "off", name: qsTr("Power off"), words: ["shutdown", "shut"], icon: "system-shutdown", run: ask("promptShutDown")}
  ]
  readonly property var programs: DesktopEntries.applications.values.map(entry => ({
    id: entry.id, name: entry.name, words: [entry.genericName, ...entry.keywords], icon: entry.icon,
    run: ["kstart", "--application", entry.id] // KDE starts it in a scope of its own, so it outlives this shell
  }))
  readonly property var windows: Tasks.list.map(one => ({
    id: one.id, window: true, name: one.name + ": " + one.title, words: [], icon: one.icon
  }))
  // Before anything is typed: always these, always in this order.
  readonly property var first: ["org.kde.kwi", "org.kde.dolphin", "zen", "systemsettings"]
      .map(id => programs.find(program => program.id === id)).filter(program => program)
  readonly property var rows: query.trim() === "" ? first
      : Search.order([...programs, ...windows, ...commands], query, {}, []).slice(0, most)
  onQueryChanged: { chosen = 0; if (query !== "" && page !== "open") { page = "open"; turned = -1; } }

  readonly property int across: Math.max(2, Math.min(3, Tasks.list.length)) // windows beside each other
  readonly property int count: page === "open" ? rows.length : page === "windows" ? Tasks.list.length : 0
  onCountChanged: if (chosen >= count) chosen = Math.max(0, count - 1)
  function move(steps) { if (count) chosen = (chosen + steps + count) % count; }
  function start(row) {
    if (!row) return;
    close();
    if (row.window) Tasks.bring(row.id); else Quickshell.execDetached(row.run);
  }
  function enter() {
    if (page === "open") start(rows[chosen]);
    else if (page === "windows" && Tasks.list[chosen]) start({window: true, id: Tasks.list[chosen].id});
  }
}
