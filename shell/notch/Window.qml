import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "." as Notch
import ".."

// Hangs from the middle of the screen's upper edge. The surface never changes its size, only the
// shape in it does, and a click beside the shape goes to what lies below.
PanelWindow {
  id: root
  readonly property var news: Notch.State.now?.output === screen.name || !Notch.State.now?.output ? Notch.State.now : null
  readonly property bool open: Notch.State.opened === screen.name
  readonly property bool speaking: news !== null && !open
  readonly property bool pulled: Notch.State.pulledOn === screen.name
  readonly property bool grown: open || speaking || pulled
  readonly property bool listening: Notch.State.listening
  readonly property bool fullscreen: ToplevelManager.activeToplevel !== null && ToplevelManager.activeToplevel.fullscreen
      && ToplevelManager.activeToplevel.screens.some(s => s.name === screen.name)
  readonly property bool glass: Notch.State.look === "glass"
  readonly property color fill: Notch.State.look === "black" ? "#000000" : PanelStyle.surface
  readonly property real radius: Math.min(open ? 24 : 16, high.value * 0.6)
  readonly property real maximum: 460

  color: "transparent"
  implicitWidth: maximum + 60
  implicitHeight: 400
  anchors.top: true
  mask: Region {
    x: Math.floor((root.width - width) / 2)
    width: Math.ceil(Math.max(160, wide.value))
    height: root.fullscreen && !root.grown ? 0 : Math.ceil(Math.max(9, high.value))
  }
  // Takes the keyboard as it opens, and lets it go to a window that is clicked.
  WlrLayershell.keyboardFocus: open ? (taken.running ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand) : WlrKeyboardFocus.None
  Timer { id: taken; interval: 150 }
  onOpenChanged: if (open) taken.restart()
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "liminal-notch"
  WlrLayershell.exclusionMode: ExclusionMode.Ignore

  readonly property Item glassBehind: behind.picture
  readonly property point glassCorner: Qt.point((screen.width - width) / 2, 0)
  // Taken only as it starts from rest, and kept until it rests again: else it would show the notch itself.
  readonly property real resting: listening ? 22 : fullscreen ? 0 : 7
  readonly property bool rests: high.value <= 23 // the taller of the two resting shapes
  property bool looking: false
  property real lip: 0 // how much of the notch is in the picture
  onGrownChanged: if (grown && glass && rests && !looking) { lip = high.value + 2; looking = true; }
  onRestsChanged: if (rests && !grown) looking = false
  ScreenBehind { id: behind; window: root; waits: false; active: root.looking }

  Spring { id: wide; to: root.open ? panel.width + 48 : root.speaking ? Math.min(root.maximum, line.implicitWidth + 36) : root.listening ? 44 : 128 }
  Spring { id: high; to: root.open ? panel.height + 40 : root.speaking ? 42 : root.resting }
  // Under four fingers it follows them, and swings on from there when they let go.
  function between(rest, full) { return rest + (full - rest) * Notch.State.pulled; }
  function follow() {
    if (!pulled) return;
    wide.follow(between(128, panel.width + 48));
    high.follow(between(resting, panel.height + 40));
  }
  onPulledChanged: follow()
  Connections {
    target: Notch.State
    function onPulledChanged() { root.follow(); }
    function onReleased(output, speed) {
      if (output !== root.screen.name) return;
      wide.release(speed * (panel.width + 48 - 128));
      high.release(speed * (panel.height + 40 - root.resting));
    }
  }
  readonly property alias shapeWidth: wide.value
  readonly property alias shapeHeight: high.value
  // Where a button is on the screen, for the tests.
  function placeOfNext() {
    const at = panel.nextButton.mapToItem(null, 20, 20);
    return {x: Math.round(at.x + glassCorner.x), y: Math.round(at.y)};
  }

  // The upper corners lie above the screen, so the pane comes straight out of its edge.
  Glass {
    visible: root.glass && high.value > 0.5
    x: (root.width - width) / 2; y: -root.radius
    width: wide.value; height: high.value + root.radius
    radius: root.radius
    hold: 0.34 // few words, and large
    lip: root.lip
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

  // A click beside the open notch closes it.
  PanelWindow {
    visible: root.open
    screen: root.screen
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "liminal-notch-beside"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: Notch.State.opened = "" }
  }

  Item {
    x: (root.width - width) / 2
    width: wide.value; height: high.value
    clip: true
    focus: true
    Keys.onEscapePressed: Notch.State.opened = ""
    // A click or a tap opens it. Two fingers pull it open and push it shut.
    TapHandler { enabled: !root.open; onTapped: Notch.State.toggle(root.screen.name) }
    WheelHandler {
      acceptedDevices: PointerDevice.TouchPad | PointerDevice.Mouse
      property real pulled: 0
      onActiveChanged: pulled = 0
      onWheel: event => {
        pulled += (event.inverted ? 1 : -1) * event.angleDelta.y;
        if (root.open ? pulled < -120 : pulled > 60) { pulled = 0; Notch.State.toggle(root.screen.name); }
      }
    }
    Notch.Panel {
      id: panel
      anchors.horizontalCenter: parent.horizontalCenter
      y: parent.height - height - 20
      enabled: root.open
      visible: opacity > 0
      opacity: root.open ? 1 : root.pulled ? Theme.clamp01(Notch.State.pulled * 1.5 - 0.25) : 0
      Behavior on opacity { NumberAnimation { duration: root.open ? 100 : 60 } }
    }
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
      visible: root.listening && !root.grown
    }
  }
}
