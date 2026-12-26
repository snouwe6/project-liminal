import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import Quickshell

// What fits the words in the field: programs, open windows, commands.
Item {
  id: root
  implicitHeight: 48 + Math.max(1, Launcher.rows.length) * Look.row

  Rectangle { // near the chosen row at once, then the last bit as a spring
    visible: Launcher.rows.length > 0
    y: 48 + light.value
    width: parent.width
    height: Look.row
    radius: Look.inner
    color: Look.chosen
    Spring { id: light; to: Launcher.chosen * Look.row; feel: Look.hop; reach: Look.row / 2 }
  }
  Text {
    y: 48
    height: Look.row
    leftPadding: 14
    verticalAlignment: Text.AlignVCenter
    visible: Launcher.rows.length === 0
    text: qsTr("Nothing by that name")
    color: Look.quiet
    font { family: Look.font; pixelSize: 15 }
  }
  Column {
    y: 48
    width: parent.width
    Repeater {
      model: Launcher.rows
      delegate: AbstractButton {
        id: row
        required property var modelData
        required property int index
        readonly property bool chosen: index === Launcher.chosen
        width: root.width
        height: Look.row
        focusPolicy: Qt.NoFocus // the keyboard stays in the field
        text: modelData.name
        onHoveredChanged: if (hovered) Launcher.chosen = index
        onClicked: Launcher.start(modelData)
        background: null
        contentItem: Item {
          Image {
            id: picture
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            width: 24; height: 24
            sourceSize: Qt.size(24 * Screen.devicePixelRatio, 24 * Screen.devicePixelRatio)
            source: Quickshell.iconPath(row.modelData.icon, "application-x-executable")
            layer.enabled: !row.chosen // grey until it is chosen
            layer.effect: MultiEffect { saturation: -1 }
          }
          Text {
            anchors { left: picture.right; leftMargin: 14; right: kind.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            text: row.text
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Look.text
            font { family: Look.font; pixelSize: 15 }
          }
          Text {
            id: kind
            anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            text: row.modelData.window ? qsTr("open window") : ""
            color: Look.quiet
            font { family: Look.font; pixelSize: 13 }
          }
        }
      }
    }
  }
}
