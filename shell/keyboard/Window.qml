import QtQuick
import Quickshell
import Quickshell.Wayland
import "." as Keyboard
import ".."

// At the lower edge, and the windows make room. It never takes the focus: that is where it types.
PanelWindow {
  id: root
  readonly property bool open: Keyboard.State.opened === screen?.name
  readonly property alias keys: keys
  readonly property point glassCorner: Qt.point(0, screen ? screen.height - height : 0)
  visible: open
  color: "transparent"
  anchors { left: true; right: true; bottom: true }
  implicitHeight: pane.height + 10
  exclusiveZone: implicitHeight
  mask: Region { item: pane }
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "liminal-keyboard"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  onOpenChanged: Keyboard.State.height = open ? implicitHeight : 0

  Card {
    id: pane
    anchors.horizontalCenter: parent.horizontalCenter
    width: Math.min(860, root.width - 20); height: keys.height + 20
    radius: 20; hold: PanelStyle.glassHold
    Board {
      id: keys
      x: 10; y: 10; width: parent.width - 20
      onTyped: (text, ctrl) => Keyboard.State.type(text, ctrl)
      onPressed: (key, ctrl) => Keyboard.State.press(key, ctrl)
      onHideRequested: Keyboard.State.opened = ""
    }
  }
}
