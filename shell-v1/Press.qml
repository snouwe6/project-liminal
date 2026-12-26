import QtQuick
import QtQuick.Controls.Basic

// A sign to press, round, with its name below when it has one. White when it is on.
AbstractButton {
  id: root
  property string sign
  property bool on: false
  property bool named: true
  property int size: 48
  implicitWidth: named ? Math.max(size, name.implicitWidth) : size
  implicitHeight: named ? size + 8 + name.implicitHeight : size
  focusPolicy: Qt.NoFocus
  Accessible.name: text
  Accessible.checkable: checkable
  background: null
  contentItem: Item {
    Rectangle {
      id: disc
      anchors.horizontalCenter: parent.horizontalCenter
      width: root.size; height: root.size; radius: root.size / 2
      color: root.on ? Look.on : root.hovered || root.down ? Look.chosen : Look.off
      scale: press.value
      Spring { id: press; to: root.down ? 0.9 : 1; feel: Look.hop; near: 0.002 }
      Behavior on color { ColorAnimation { duration: Look.fade } }
      Sign { anchors.centerIn: parent; name: root.sign; size: Math.round(root.size * 0.44); color: root.on ? Look.textOn : Look.text }
    }
    Text {
      id: name
      visible: root.named
      anchors { horizontalCenter: parent.horizontalCenter; top: disc.bottom; topMargin: 8 }
      text: root.text
      textFormat: Text.PlainText
      color: Look.quiet
      font { family: Look.font; pixelSize: 13 }
    }
  }
}
