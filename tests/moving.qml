import QtQuick
import Quickshell
import Quickshell.Io

// What a drag in the sidebar's map asks of Umbriel, without the finger. For tests/moving.sh, which copies
// it into a copy of the shell: Quickshell reads nothing outside the folder it starts from.
ShellRoot {
  id: root
  property string result: "none"
  readonly property var rows: Compositor.workspaceRows.count // starts it
  function first(output) { return Compositor.workspaces.filter(w => w.hasWindows)[0].id; }
  function end(ok) { result = ok ? "done" : "refused"; }
  IpcHandler {
    target: "moving"
    function window(id: string): void { root.result = "asked"; Compositor.moveWindow(id, "new:HEADLESS-1", 0, root.end); }
    function back(id: string): void { root.result = "asked"; Compositor.moveWindow(id, root.first(), 1, root.end); }
    function workspace(): void { root.result = "asked"; const all = Compositor.workspaces.filter(w => w.hasWindows); Compositor.moveWorkspace(all[1].id, all[0].id, root.end); }
    function result(): string { return root.result; }
  }
}
