import QtQuick
import Quickshell.Wayland

// What lies behind a panel: one still picture of the screen, taken as the panel opens.
// The window offers it to its panes with
//   readonly property Item glassBehind: behind.picture
//   ScreenBehind { id: behind; window: root; active: root.visible }
// A window that is not on the screen before shows its things only when `behind.ready`:
// a slow machine would photograph the window itself.
Item {
  id: root
  required property var window
  required property bool active
  readonly property Item picture: active && still.hasContent ? texture : null
  readonly property bool ready: active && (still.hasContent || late.passed)
  visible: false
  onActiveChanged: late.passed = false
  Timer {
    id: late
    property bool passed: false
    interval: 150; running: root.active; onTriggered: passed = true
  }

  ScreencopyView {
    id: still
    width: root.window.screen?.width ?? 1
    height: root.window.screen?.height ?? 1
    captureSource: root.active ? root.window.screen : null
    live: false
  }
  ShaderEffectSource {
    id: texture
    width: still.width; height: still.height
    sourceItem: still
    mipmap: true
  }
}
