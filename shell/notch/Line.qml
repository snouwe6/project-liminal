import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import ".."

// One piece of news: a sign or a cover, then words or a level.
Row {
  id: root
  property var news: null
  property real maximum: 400
  // Stays while it fades out.
  property var shown: ({text: "", detail: "", icon: "", picture: "", level: -1, colour: "white"})
  onNewsChanged: if (news) shown = news
  readonly property bool pictured: shown.picture !== ""
  spacing: 10

  ClippingRectangle {
    visible: root.pictured
    anchors.verticalCenter: parent.verticalCenter
    width: 26; height: 26; radius: 6; color: "transparent"
    Image { anchors.fill: parent; source: root.shown.picture; sourceSize: Qt.size(52, 52); fillMode: Image.PreserveAspectCrop; asynchronous: true }
  }
  Image {
    id: sign
    visible: !root.pictured && root.shown.icon !== ""
    anchors.verticalCenter: parent.verticalCenter
    width: 18; height: 18; sourceSize: Qt.size(36, 36); fillMode: Image.PreserveAspectFit
    source: root.shown.icon
    layer.enabled: visible
    layer.effect: MultiEffect { brightness: 1; colorization: 1; colorizationColor: root.shown.colour }
  }
  Text {
    id: words
    visible: text !== ""
    anchors.verticalCenter: parent.verticalCenter
    width: Math.min(implicitWidth, root.maximum - 36 - (detail.visible ? detail.width + root.spacing : 0)
        - (bar.visible ? bar.width + root.spacing : 0))
    text: root.shown.text; textFormat: Text.PlainText; elide: Text.ElideRight
    color: root.shown.colour
    font { family: Theme.fontFamily; pixelSize: 15; weight: Font.Medium }
  }
  Rectangle {
    id: bar
    visible: root.shown.level >= 0
    anchors.verticalCenter: parent.verticalCenter
    width: 150; height: 5; radius: 2.5
    color: Qt.alpha(Theme.colors.text, 0.22)
    Rectangle {
      width: Math.max(height, parent.width * Theme.clamp01(root.shown.level)); height: parent.height; radius: parent.radius
      visible: root.shown.level > 0
      color: root.shown.colour
    }
  }
  Text {
    id: detail
    visible: text !== ""
    anchors.verticalCenter: parent.verticalCenter
    // A level keeps its place while the number grows.
    width: root.shown.level >= 0 ? Math.max(40, implicitWidth) : Math.min(implicitWidth, 160)
    horizontalAlignment: root.shown.level >= 0 ? Text.AlignRight : Text.AlignLeft
    text: root.shown.detail; textFormat: Text.PlainText; elide: Text.ElideRight
    color: Qt.alpha(Theme.colors.text, 0.75)
    font { family: Theme.fontFamily; pixelSize: 15; features: ({"tnum": 1}) }
  }
}
