import QtQuick
import Quickshell
import "settings/appearance" as Appearance

// A pane of clear glass, lying behind whatever it is put into. See glass.frag.
// Only for things that lie directly on the wallpaper: it bends the picture itself.
Item {
  id: root
  property real radius: Theme.sidebarCardRadius
  property color tint: Theme.colors.glassTint
  readonly property bool ready: wallpaper.status === Image.Ready
  readonly property var window: QsWindow.window

  // Moves with every item above it; naming their places is what makes this follow.
  readonly property point place: {
    for (let item = root; item; item = item.parent) item.x + item.y;
    return root.mapToItem(null, 0, 0);
  }

  Image {
    id: wallpaper
    visible: false
    source: Appearance.State.wallpaperMode === "custom" ? Appearance.State.wallpaperUrl : ""
    sourceSize.width: root.window ? Math.ceil(root.window.screen.width * root.window.devicePixelRatio) : 0
    asynchronous: true
    mipmap: true
    layer { enabled: true; mipmap: true; smooth: true }
  }
  ShaderEffect {
    anchors.fill: parent
    visible: root.ready
    property var wallpaper: wallpaper
    property real radius: Math.min(root.radius, width / 2, height / 2)
    property real rim: 14
    property real bend: 22
    property real shine: Theme.colors.glassShine
    property real hold: 0.42
    property size size: Qt.size(width, height)
    property point place: root.place
    property size screen: root.window ? Qt.size(root.window.screen.width, root.window.screen.height) : Qt.size(1, 1)
    property size picture: Qt.size(wallpaper.implicitWidth, wallpaper.implicitHeight)
    property color tint: root.tint
    fragmentShader: Qt.resolvedUrl("glass.frag.qsb")
  }
}
