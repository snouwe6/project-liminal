import QtQuick
import "../.." as Shell

// The desktop's glass (glass.frag), over the lock screen's own picture. A lock surface is no
// ordinary window, so it can't use Glass.qml, which asks its window for what lies behind.
ShaderEffect {
  id: root
  required property Item behind   // as large as the screen
  required property point place   // on it
  property real radius: Shell.Theme.sidebarCardRadius
  property real hold: 0.42
  property real rim: 14
  property real bend: 22
  property var wallpaper: ShaderEffectSource { sourceItem: root.behind; mipmap: true; visible: false }
  property real shine: Shell.Theme.colors.glassShine
  property color tint: Shell.Theme.colors.glassTint
  property real frost: Shell.Theme.frosted ? 26 : 0
  property real calm: 0
  property real lip: 0
  property size size: Qt.size(width, height)
  property size screen: Qt.size(behind.width, behind.height)
  property size picture_: screen
  fragmentShader: Qt.resolvedUrl("../../glass.frag.qsb")
}
