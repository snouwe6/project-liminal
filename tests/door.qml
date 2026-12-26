import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "lockscreen/frontend" as Frontend

// The lock screen's door in an ordinary window, for tests/door.sh: no lock, no password.
// It is copied into a copy of the shell: Quickshell reads nothing outside the folder it starts from.
ShellRoot {
  Frontend.Knock { id: knock }
  QtObject { id: at; property real open: -1; property string word: ""; property bool shown: false; property bool several: false }
  PanelWindow {
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"
    Frontend.DesktopCover { anchors.fill: parent; visible: at.open >= 0; open: Math.max(0, at.open); background: view.background; door: view.doorway }
    Frontend.Layout {
      id: view
      anchors.fill: parent
      controller: knock; aside: at.open >= 0
      displayName: "Ada Lovelace"; hour24: true; now: new Date(2026, 11, 26, 21, 47)
      revealText: at.word; showPassword: at.shown; multipleUsers: at.several
    }
  }
  IpcHandler {
    target: "door"
    function type(count: int): void { knock.syncLength(count); }
    function ask(): void { knock.beginAuthentication(knock.length); }
    function wrong(): void { knock.authenticationFailed(); }
    function right(): void { knock.authenticationSucceeded(); }
    function open(far: real): void { at.open = far; }
    function reveal(word: string): void { at.word = word; at.shown = word !== ""; }
    function several(): void { at.several = true; }
    function state(): string { return knock.phase + " " + knock.length; }
  }
}
