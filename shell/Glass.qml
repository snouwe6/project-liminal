import QtQuick
import Quickshell
import "settings/appearance" as Appearance

// A pane of glass, clear or frosted, lying behind whatever it is put into. See glass.frag.
// It bends the picture its window offers as `glassBehind`, see ScreenBehind.qml. Without one,
// or with onWallpaper, it bends the wallpaper.
Item {
  id: root
  property real radius: Theme.sidebarCardRadius
  property color tint: Theme.colors.glassTint
  // The brightest it may be on average. Lower where there is much to read.
  property real hold: 0.42
  property bool onWallpaper: false
  property real lip: 0
  readonly property Item behind: onWallpaper ? null : window?.glassBehind ?? null
  readonly property bool ready: behind !== null || picture.status === Image.Ready
  readonly property var window: QsWindow.window

  // Moves with every item above it; naming their places is what makes this follow.
  readonly property point place: {
    for (let item = root; item; item = item.parent) item.x + item.y + item.scale;
    const corner = root.window?.glassCorner ?? Qt.point(0, 0); // of a window smaller than the screen
    const at = root.mapToItem(null, 0, 0);
    return Qt.point(at.x + corner.x, at.y + corner.y);
  }

  Image {
    id: picture
    visible: false
    source: !root.behind && Appearance.State.wallpaperMode === "custom" ? Appearance.State.wallpaperUrl : ""
    sourceSize.width: root.window ? Math.ceil(root.window.screen.width * root.window.devicePixelRatio) : 0
    asynchronous: true
    mipmap: true // no layer: Qt then shares one texture among all panes of a window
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
    property real frost: Theme.frosted ? 26 : 0
    property real lip: root.behind ? root.lip : 0
    property size size: Qt.size(width, height)
    property point place: root.place
    property size screen: root.window ? Qt.size(root.window.screen.width, root.window.screen.height) : Qt.size(1, 1)
    property size picture_: root.behind ? screen : Qt.size(picture.implicitWidth, picture.implicitHeight)
    property color tint: root.tint
    property real calm: root.behind ? 1 : 0
    fragmentShader: Qt.resolvedUrl("glass.frag.qsb")
  }
}
