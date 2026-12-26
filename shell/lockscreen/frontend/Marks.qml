pragma ComponentBehavior: Bound
import QtQuick
import "../.." as Shell

// The threshold. A mark of light for every character, never which one; while it is asked
// they sink into the line, and the line lights up.
Item {
  id: root
  required property Knock knock
  property real unit: 1
  readonly property bool asking: knock.phase === "asking" || knock.phase === "right"
  readonly property real gap: Math.min(13 * unit, width / Math.max(1, knock.length))
  height: 26 * unit

  Rectangle {
    id: line
    anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
    width: parent.width; height: Math.max(1, 1.5 * root.unit); radius: height / 2
    color: root.knock.phase === "wrong" ? Shell.Theme.colors.errorText : "white"
    opacity: root.asking || root.knock.phase === "wrong" ? 1 : 0.4
    Behavior on opacity { NumberAnimation { duration: 120 } }
  }
  Repeater {
    model: Math.min(root.knock.length, 64)
    Rectangle {
      id: mark
      required property int index
      x: root.width / 2 + (index - (root.knock.length - 1) / 2) * root.gap - width / 2
      Behavior on x { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
      anchors.bottom: line.top; anchors.bottomMargin: 3 * root.unit
      width: Math.max(1.5, Math.min(3 * root.unit, root.gap * 0.6)); radius: width / 2
      height: grown.value * root.unit
      opacity: height > 0.5 ? 1 : 0
      color: line.color
      Shell.Spring {
        id: grown
        damping: 0.6; stiffness: 700; near: 0.1
        Component.onCompleted: { value = 0; to = Qt.binding(() => root.asking ? 0 : 18); }
      }
    }
  }
}
