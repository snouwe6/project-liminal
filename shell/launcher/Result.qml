import QtQuick
import QtQuick.Effects
import ".."

// One result: what it is, its name, and what Enter does with it if that is not plain.
Item {
  id: root
  required property var row
  required property bool chosen
  property bool sure: false
  signal pointed
  signal picked
  Accessible.role: Accessible.ListItem
  Accessible.name: title.text

  Rectangle {
    anchors.fill: parent
    radius: PanelStyle.rowRadius
    color: Qt.alpha(Theme.colors.text, 0.14)
    visible: root.chosen
  }
  Image {
    id: icon
    x: 12; anchors.verticalCenter: parent.verticalCenter
    width: 26; height: 26; sourceSize: Qt.size(52, 52); fillMode: Image.PreserveAspectFit
    source: root.row.icon
    // Our own signs are black drawings; a program's picture keeps its colours.
    layer.enabled: !root.row.iconName
    layer.effect: MultiEffect { brightness: 1; colorization: 1; colorizationColor: Theme.colors.text }
  }
  Text {
    id: title
    anchors { left: icon.right; leftMargin: 14; right: hint.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
    text: root.sure ? "Press Enter again to " + root.row.ask : root.row.title
    textFormat: Text.PlainText; elide: Text.ElideRight; maximumLineCount: 1
    color: Theme.colors.text
    font { family: Theme.fontFamily; pixelSize: 16; weight: Font.Medium }
  }
  Text {
    id: hint
    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
    text: root.row.hint
    color: Theme.colors.text; opacity: 0.7
    font { family: Theme.fontFamily; pixelSize: 13 }
  }
  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    // Rows that appear under a still pointer must not take the choice from the keyboard.
    property point last: Qt.point(-1, -1)
    onEntered: last = mapToItem(null, mouseX, mouseY)
    onPositionChanged: event => {
      const at = mapToItem(null, event.x, event.y);
      if (at.x !== last.x || at.y !== last.y) root.pointed();
      last = at;
    }
    onClicked: { root.pointed(); root.picked(); }
  }
}
