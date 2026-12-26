import QtQuick

// Everything but the doorway. Through it one sees what lies behind this window: the desktop.
ShaderEffect {
  id: root
  property Item background: null
  property rect door // where the door stands while it is shut
  property real open: 0
  property color cover: "black"

  readonly property real over: 60 * open // past the edges, so that no round corner stays
  property vector4d hole: Qt.vector4d(
    door.x * (1 - open) - over, door.y * (1 - open) - over,
    door.width + (width - door.width) * open + 2 * over, door.height + (height - door.height) * open + 2 * over)
  property real radius: Math.min(hole.z / 2, door.width / 2 * (1 - open) + 40 * open)
  property size size: Qt.size(width, height)
  property real covered: background ? 1 : 0
  property var picture: ShaderEffectSource { sourceItem: root.background; hideSource: root.visible; visible: false }
  fragmentShader: Qt.resolvedUrl("../../door.frag.qsb")
}
