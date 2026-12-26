import QtQuick
import "settings/system" as System

// Says that the computer stays awake, for as long as it does. One tap ends it.
Card {
  id: root
  property real collapseProgress: 0
  visible: System.Idle.awake
  height: 48
  radius: 12
  Accessible.role: Accessible.Button
  Accessible.name: "Stays awake. Allow sleep"
  Accessible.onPressAction: System.Idle.awake = false

  Image {
    id: cup
    x: Math.round(Theme.lerp(Theme.sidebarRowHorizontalPadding, (root.width - width) / 2, Theme.collapseWidth(root.collapseProgress)))
    anchors.verticalCenter: parent.verticalCenter
    width: 18; height: 18; sourceSize: Qt.size(36, 36)
    source: Qt.resolvedUrl("assets/awake.svg")
  }
  Text {
    anchors { left: cup.right; leftMargin: 8; verticalCenter: parent.verticalCenter }
    visible: root.collapseProgress < 0.31
    text: tap.containsMouse ? "Allow sleep" : "Stays awake"
    color: Theme.colors.text
    font { family: Theme.fontFamily; pixelSize: 13; weight: Font.Medium }
  }
  MouseArea {
    id: tap
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: System.Idle.awake = false
  }
}
