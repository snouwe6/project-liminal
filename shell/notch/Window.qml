import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "." as Notch
import ".."

// Hangs from the middle of the screen's upper edge. The surface never changes its size, only the
// shape in it does, and every click goes through to what lies below.
PanelWindow {
  id: root
  readonly property var news: Notch.State.now?.output === screen.name || !Notch.State.now?.output ? Notch.State.now : null
  readonly property bool speaking: news !== null
  readonly property bool listening: Notch.State.listening
  readonly property bool fullscreen: ToplevelManager.activeToplevel !== null && ToplevelManager.activeToplevel.fullscreen
      && ToplevelManager.activeToplevel.screens.some(s => s.name === screen.name)
  readonly property bool glass: Notch.State.look === "glass"
  readonly property color fill: Notch.State.look === "black" ? "#000000" : PanelStyle.surface
  readonly property real radius: Math.min(16, high.value * 0.6)
  readonly property real maximum: 460

  color: "transparent"
  implicitWidth: maximum + 60
  implicitHeight: 72
  anchors.top: true
  mask: Region {}
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "liminal-notch"
  WlrLayershell.exclusionMode: ExclusionMode.Ignore

  readonly property Item glassBehind: behind.picture
  readonly property point glassCorner: Qt.point((screen.width - width) / 2, 0)
  ScreenBehind { id: behind; window: root; active: root.glass && root.speaking }

  Spring { id: wide; to: root.speaking ? Math.min(root.maximum, line.implicitWidth + 36) : root.listening ? 44 : 128 }
  Spring { id: high; to: root.speaking ? 42 : root.listening ? 22 : root.fullscreen ? 0 : 7 }
  readonly property alias shapeWidth: wide.value
  readonly property alias shapeHeight: high.value

  // The upper corners lie above the screen, so the pane comes straight out of its edge.
  Glass {
    visible: root.glass && high.value > 0.5
    x: (root.width - width) / 2; y: -root.radius
    width: wide.value; height: high.value + root.radius
    radius: root.radius
    hold: 0.34 // few words, and large
    lip: 9
  }
  Shape {
    id: solid
    visible: !root.glass && high.value > 0.5
    preferredRendererType: Shape.CurveRenderer
    readonly property real begin: (root.width - wide.value) / 2
    readonly property real end: begin + wide.value
    readonly property real ear: Math.min(8, high.value * 0.4)
    ShapePath {
      fillColor: root.fill
      strokeWidth: -1
      startX: solid.begin - solid.ear; startY: 0
      PathArc { x: solid.begin; y: solid.ear; radiusX: solid.ear; radiusY: solid.ear }
      PathLine { x: solid.begin; y: high.value - root.radius }
      PathArc { x: solid.begin + root.radius; y: high.value; radiusX: root.radius; radiusY: root.radius; direction: PathArc.Counterclockwise }
      PathLine { x: solid.end - root.radius; y: high.value }
      PathArc { x: solid.end; y: high.value - root.radius; radiusX: root.radius; radiusY: root.radius; direction: PathArc.Counterclockwise }
      PathLine { x: solid.end; y: solid.ear }
      PathArc { x: solid.end + solid.ear; y: 0; radiusX: solid.ear; radiusY: solid.ear }
    }
  }

  Item {
    x: (root.width - width) / 2
    width: wide.value; height: high.value
    clip: true
    // Drawn at its final size; the edge uncovers it.
    Line {
      id: line
      anchors.horizontalCenter: parent.horizontalCenter
      y: parent.height - 42
      height: 42
      maximum: root.maximum - 36
      news: root.news
      opacity: root.speaking ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: root.speaking ? 100 : 60 } }
    }
    Image {
      anchors.horizontalCenter: parent.horizontalCenter
      y: parent.height - 18
      width: 14; height: 14; sourceSize: Qt.size(28, 28)
      source: Notch.State.icon("notch/microphone")
      visible: root.listening && !root.speaking
    }
  }
}
