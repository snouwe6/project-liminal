pragma ComponentBehavior: Bound
import QtQuick
import "../.." as Shell

// Switching off, in the corner: a button that opens into two with names, so that nobody
// does it by brushing past.
Pane {
  id: root
  property real unit: 1
  property bool expanded: false
  signal shutdownRequested
  signal restartRequested
  radius: height / 2
  height: 44 * unit
  width: wide.value
  onEnabledChanged: if (!enabled) expanded = false
  Shell.Spring { id: wide; to: root.expanded ? choices.width + 12 * root.unit : root.height; damping: 0.9 }

  component Choice: Item {
    id: choice
    property string label
    property string icon
    signal chosen
    height: root.height
    width: label ? name.implicitWidth + 52 * root.unit : height
    Rectangle {
      anchors { fill: parent; margins: 4 * root.unit }
      radius: height / 2; color: "white"
      opacity: touch.pressed ? 0.22 : touch.containsMouse ? 0.12 : 0
    }
    Image {
      x: 14 * root.unit; anchors.verticalCenter: parent.verticalCenter
      width: 16 * root.unit; height: width; sourceSize: Qt.size(48, 48)
      source: Qt.resolvedUrl("../../assets/settings/" + choice.icon + ".svg")
    }
    Text {
      id: name
      x: 38 * root.unit; anchors.verticalCenter: parent.verticalCenter
      text: choice.label; color: "white"
      font { family: "Onest"; pixelSize: 14 * root.unit }
    }
    MouseArea { id: touch; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: choice.chosen() }
  }
  Item {
    anchors.fill: parent; clip: true
    Choice { visible: !root.expanded; icon: "power"; onChosen: root.expanded = true; Accessible.name: "Restart or switch off" }
    Row {
      id: choices
      x: 6 * root.unit; visible: root.expanded
      Choice { icon: "restart"; label: "Restart"; onChosen: root.restartRequested() }
      Choice { icon: "power"; label: "Switch off"; onChosen: root.shutdownRequested() }
    }
  }
}
