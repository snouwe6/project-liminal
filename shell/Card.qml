import QtQuick
import Quickshell

Rectangle {
  id: root
  default property alias contentData: content.data
  property bool contentClipped: true
  // False for cards that can lie over windows; their window then needs a ScreenBehind.
  property bool onWallpaper: true
  property color classicColor: Theme.sidebarBackground
  property bool animateClassicColor: false
  property alias hold: glass.hold
  readonly property bool cardHovered: cardHover.hovered
  readonly property Region blurRegion: Region {
    item: root
    radius: root.radius
  }
  data: [
    Glass { id: glass; onWallpaper: root.onWallpaper; anchors.fill: parent; radius: root.radius; visible: Theme.translucent },
    Rectangle { anchors.fill: parent; radius: root.radius; color: Theme.sidebarHoverFill; visible: glass.ready && root.cardHovered },
    // Clip the contents without cutting off the outline's antialiasing.
    Item { id: content; anchors.fill: parent; clip: root.contentClipped },
    HoverHandler { id: cardHover }
  ]
  color: Theme.translucent && glass.ready ? "transparent" : Theme.translucent ? (cardHovered ? Theme.sidebarCardHoverFill : Theme.sidebarCardFill) : classicColor
  border.width: Theme.translucent && !glass.ready ? 1 : 0
  border.color: Theme.sidebarCardOutline
  radius: Theme.sidebarCardRadius
  antialiasing: true
  Behavior on color {
    enabled: Theme.translucent || animateClassicColor
    ColorAnimation { duration: 120; easing.type: Easing.OutCubic }
  }
}
