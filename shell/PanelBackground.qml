import QtQuick
import Quickshell

Rectangle {
  id: root
  // Stacked pages use the surface and border painted by CardLayer.
  property bool stacked: false
  property Gradient fill: PanelStyle.panelGradient
  readonly property Region blurRegion: Region {
    item: root
    radius: root.radius
  }
  color: stacked || fill || glass.ready ? "transparent" : PanelStyle.panelSurface
  radius: PanelStyle.radius
  border.color: PanelStyle.panelBorder
  border.width: stacked || Theme.translucent ? 0 : 1
  antialiasing: true
  clip: true
  Glass { id: glass; anchors.fill: parent; radius: root.radius; hold: PanelStyle.glassHold; visible: Theme.translucent && !root.stacked }
  GradientFill { fill: root.stacked || glass.ready ? null : root.fill }
  PanelBorder { visible: Theme.translucent && !root.stacked; radius: root.radius }
}
