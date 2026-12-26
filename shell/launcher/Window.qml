import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "." as Launcher
import "../keyboard" as Keyboard
import ".."

// One field in the upper third, results below it once something is typed. It lies over the whole
// screen while it is open, so a click beside it closes it.
PanelWindow {
  id: root
  required property string output // `screen` changes while the window appears
  readonly property bool open: Launcher.State.opened === output
  readonly property int rowHeight: 48
  readonly property alias paneHeight: pane.height
  visible: open
  color: "transparent"
  anchors { left: true; right: true; top: true; bottom: true }
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "liminal-launcher"
  WlrLayershell.exclusionMode: ExclusionMode.Ignore
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
  // The keyboard on the screen lies below and is no "click beside it".
  mask: Region { width: root.width; height: root.height - Keyboard.State.height }
  onOpenChanged: if (open) {
    editor.text = Launcher.State.query;
    editor.forceActiveFocus();
  }

  Connections { target: Launcher.State; function onCopiesChanged() { editor.text = Launcher.State.query; } }

  readonly property Item glassBehind: behind.picture
  ScreenBehind { id: behind; window: root; active: root.visible }

  MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: Launcher.State.close() }

  Item {
    id: pane
    x: Math.round((parent.width - width) / 2); y: Math.round(parent.height * 0.22)
    width: Math.min(620, parent.width - 48); height: tall.value
    clip: true
    // The rows are there at once; only the edge follows.
    Spring { id: tall; damping: 1; stiffness: 1400; to: 60 + (list.count ? list.count * root.rowHeight + 10 : 0) }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
    Glass { anchors.fill: parent; radius: 22; hold: 0.34 } // few words, and large

    Image {
      x: 21; y: 20; width: 20; height: 20; sourceSize: Qt.size(40, 40)
      source: Qt.resolvedUrl("../assets/search.svg"); opacity: 0.8
      layer.enabled: true
      layer.effect: MultiEffect { brightness: 1; colorization: 1; colorizationColor: Theme.colors.text }
    }
    TextInput {
      id: editor
      x: 54; width: parent.width - x - 20; height: 60
      verticalAlignment: TextInput.AlignVCenter
      focus: true; clip: true
      color: Theme.colors.text; selectionColor: PanelStyle.accentText; selectedTextColor: Theme.colors.text
      font { family: Theme.fontFamily; pixelSize: 20; weight: Font.Medium }
      Accessible.name: "Search"
      onTextChanged: if (root.open) Launcher.State.query = text
      Keys.onPressed: event => {
        const line = event.modifiers & Qt.ControlModifier;
        if (event.key === Qt.Key_Escape) Launcher.State.close();
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) Launcher.State.pick(!!(event.modifiers & Qt.ShiftModifier));
        else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || line && event.key === Qt.Key_N) Launcher.State.move(1);
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || line && event.key === Qt.Key_P) Launcher.State.move(-1);
        else return;
        event.accepted = true;
      }
      Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: !editor.text && !editor.preeditText
        text: !Launcher.State.copies ? "Search" : Launcher.State.copied ? "What you copied" : "Nothing copied yet"; color: Theme.colors.text; opacity: 0.6; font: editor.font
      }
    }
    Repeater {
      id: list
      model: Launcher.State.rows
      Result {
        required property var modelData
        required property int index
        x: 8; y: 60 + index * root.rowHeight; width: pane.width - 16; height: root.rowHeight
        row: modelData
        chosen: index === Launcher.State.chosen
        sure: chosen && Launcher.State.sure
        onPointed: Launcher.State.choose(index)
        onPicked: Launcher.State.pick(false)
      }
    }
  }
}
