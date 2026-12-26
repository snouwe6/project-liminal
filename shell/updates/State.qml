pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../installs" as Installs
import "../notch" as Notch
import "../settings" as Settings

// Knows whether something is new and follows `liminal update`, which runs in a terminal: there
// it can show what it does and ask for the password.
Singleton {
  id: root
  property string status: ""   // "", available, updating, complete, restart
  property string pending: ""  // what to do when it is done: reboot or shutdown
  property int waiting: 0      // how many packages are new
  property bool asked: false   // the last look got an answer
  property bool daily: true    // look by itself
  readonly property bool looking: check.running
  readonly property real before: Number(beforeFile.text()) * 1000 // when the earlier system was kept
  readonly property bool earlier: startLine.text().includes("subvol=@before")
  readonly property string summary: status === "updating" ? "Updating" : status === "restart" ? "Restart to finish"
      : looking ? "Looking" : waiting > 0 ? waiting + (waiting === 1 ? " update" : " updates")
      : asked ? "Up to date" : ""

  function look() { if (!check.running && status !== "updating") check.running = true; }
  function start() {
    if (status !== "available") return;
    pending = "";
    _run("update");
  }
  function goBack() { _run("undo"); }
  function _run(what) {
    Settings.State.close();
    Quickshell.execDetached(["bash", Quickshell.shellDir + "/launcher/start.sh", "Updates", "",
                            "kitty", "--class", "liminal-update", "--hold", "liminal", what]);
  }
  function after(action) {
    pending = pending === action ? "" : action;
    afterFile.setText(pending);
  }
  function setDaily(on) {
    daily = on;
    choices.setText(JSON.stringify({daily: on}) + "\n");
    if (on) look();
  }

  // `liminal update` calls refresh() whenever it has written a new line into its file.
  IpcHandler {
    target: "updates"
    function refresh(): void { statusFile.reload(); }
    function look(): void { root.look(); }
    function state(): string {
      return JSON.stringify({status: root.status, waiting: root.waiting, summary: root.summary, before: root.before});
    }
  }

  Process {
    id: check
    command: ["checkupdates", "--nocolor"]
    stdout: StdioCollector { id: found }
    // 0: something is new, 2: nothing is, else it got no answer.
    onExited: code => {
      root.asked = code === 0 || code === 2;
      if (!root.asked) return;
      root.waiting = code === 0 ? found.text.trim().split("\n").length : 0;
      if (root.status === "" || root.status === "available") root.status = root.waiting > 0 ? "available" : "";
    }
  }
  // Twice a day; without an answer, as before the network is up, again soon.
  Timer {
    interval: root.asked ? 12 * 60 * 60 * 1000 : 5 * 60 * 1000
    running: root.daily; repeat: true
    onTriggered: root.look()
  }
  Timer { interval: 30 * 1000; running: true; onTriggered: if (root.daily) root.look() }

  Timer {
    interval: 60 * 60 * 1000
    running: root.status === "complete"
    onTriggered: root.status = ""
  }

  function _card(title, state) { Installs.State.update("system-update", title, state, -1, ""); }
  FileView {
    id: statusFile
    path: Quickshell.env("XDG_RUNTIME_DIR") + "/liminal-update"
    printErrors: false
    onLoaded: {
      const now = text().trim(), was = root.status;
      if (now === "updating") {
        root.status = now;
        root._card("Updating", "installing");
      } else if (now === "restart" || now === "complete" && was === "updating") {
        root.status = now;
        root.waiting = 0;
        beforeFile.reload();
        if (was === "updating") root._card("Updated", "installed");
      } else if (now === "failed" && was === "updating") {
        root.status = "available";
        root._card("Update failed", "failed");
      }
    }
  }
  FileView {
    id: afterFile
    path: statusFile.path + ".after"
    printErrors: false
    onLoaded: root.pending = text().trim()
  }
  FileView { id: beforeFile; path: "/var/lib/liminal/before"; printErrors: false }
  FileView {
    id: startLine
    path: "/proc/cmdline"
    printErrors: false
    onLoaded: if (root.earlier) Notch.State.say({text: "The system before the last update", detail: "liminal undo keeps it"})
  }
  FileView {
    id: choices
    path: Quickshell.env("HOME") + "/.config/liminal/updates.json"
    printErrors: false
    onLoaded: {
      try { root.daily = JSON.parse(text()).daily !== false; } catch (error) { console.warn("Updates:", error); }
    }
  }
}
