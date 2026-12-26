pragma Singleton
import QtQuick
import Quickshell
import "search.js" as Search

// What the launcher finds, and what happens on Enter.
Singleton {
  id: root
  property string output: "" // the screen it is open on, or none
  property string query: ""
  property int chosen: 0
  readonly property int most: 6

  function toggle(where) {
    const known = Quickshell.screens.some(screen => screen.name === where);
    query = "";
    output = output !== "" ? "" : known ? where : Quickshell.screens[0].name;
  }
  function close() { output = ""; }
  Connections { // its screen was unplugged
    target: Quickshell
    function onScreensChanged() { if (!Quickshell.screens.some(screen => screen.name === root.output)) root.close(); }
  }

  // Plasma's own dialog asks once more before it ends anything.
  function ask(what) { return ["busctl", "--user", "call", "org.kde.LogoutPrompt", "/LogoutPrompt", "org.kde.LogoutPrompt", what]; }
  readonly property var commands: [
    {id: "lock", name: qsTr("Lock"), words: ["screen"], icon: "system-lock-screen", run: ["loginctl", "lock-session"]},
    {id: "sleep", name: qsTr("Sleep"), words: ["suspend"], icon: "system-suspend", run: ["systemctl", "suspend"]},
    {id: "leave", name: qsTr("Log out"), words: ["leave"], icon: "system-log-out", run: ask("promptLogout")},
    {id: "restart", name: qsTr("Restart"), words: ["reboot"], icon: "system-reboot", run: ask("promptReboot")},
    {id: "off", name: qsTr("Power off"), words: ["shutdown", "shut"], icon: "system-shutdown", run: ask("promptShutDown")}
  ]
  readonly property var programs: DesktopEntries.applications.values.map(entry => ({
    id: entry.id, name: entry.name, words: [entry.genericName, ...entry.keywords], icon: entry.icon,
    run: ["kstart", "--application", entry.id] // KDE starts it in a scope of its own, so it outlives this shell
  }))
  // Before anything is typed: always these, always in this order.
  readonly property var first: ["org.kde.kwi", "org.kde.dolphin", "zen", "systemsettings"]
      .map(id => programs.find(program => program.id === id)).filter(program => program)
  readonly property var rows: query.trim() === "" ? first
      : Search.order([...programs, ...commands], query, {}, []).slice(0, most)
  onRowsChanged: chosen = 0

  function move(steps) { if (rows.length) chosen = (chosen + steps + rows.length) % rows.length; }
  function start(row) {
    if (!row) return;
    close();
    Quickshell.execDetached(row.run);
  }
}
