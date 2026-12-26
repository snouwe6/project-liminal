import QtQuick
import Quickshell
import "settings/appearance" as Appearance

// A pane of clear glass, lying behind whatever it is put into. See glass.frag.
// On the wallpaper it bends the wallpaper. A window that can lie over others offers a still
// picture of the screen as `glassBehind`, see settings/Window.qml.
Item {
  id: root
  property real radius: Theme.sidebarCardRadius
  property color tint: Theme.colors.glassTint
  // The brightest it may be on average. Lower where there is much to read.
  property real hold: 0.42
  readonly property Item behind: window?.glassBehind ?? null
  readonly property bool ready: behind !== null || picture.status === Image.Ready
  readonly property var window: QsWindow.window

  // Moves with every item above it; naming their places is what makes this follow.
  readonly property point place: {
    for (let item = root; item; item = item.parent) item.x + item.y + item.scale;
    return root.mapToItem(null, 0, 0);
  }

  Image {
    id: picture
    visible: false
    source: !root.behind && Appearance.State.wallpaperMode === "custom" ? Appearance.State.wallpaperUrl : ""
    sourceSize.width: root.window ? Math.ceil(root.window.screen.width * root.window.devicePixelRatio) : 0
    asynchronous: true
    mipmap: true
    layer { enabled: true; mipmap: true; smooth: true }
  }
  ShaderEffect {
    anchors.fill: parent
    visible: root.ready
    property var wallpaper: root.behind ?? picture
    property real radius: Math.min(root.radius, width / 2, height / 2)
    property real rim: 14
    property real bend: 22
    property real shine: Theme.colors.glassShine
    property real hold: root.hold
    property size size: Qt.size(width, height)
    property point place: root.place
    property size screen: root.window ? Qt.size(root.window.screen.width, root.window.screen.height) : Qt.size(1, 1)
    property size picture_: root.behind ? screen : Qt.size(picture.implicitWidth, picture.implicitHeight)
    property color tint: root.tint
    property real calm: root.behind ? 0.6 : 0
    fragmentShader: Qt.resolvedUrl("glass.frag.qsb")
  }
}
