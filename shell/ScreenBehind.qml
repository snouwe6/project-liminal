import QtQuick
import Quickshell.Wayland

// What lies behind a panel: one still picture of the screen, taken as the panel opens.
// The window offers it to its panes with
//   readonly property Item glassBehind: behind.picture
//   ScreenBehind { id: behind; window: root; active: root.visible }
// Until it is taken, a few milliseconds, the window's things are invisible: otherwise a slow
// machine photographs the window itself. Not for windows that are always there: `waits: false`.
Item {
  id: root
  required property var window
  required property bool active
  readonly property Item picture: active && still.hasContent ? texture : null
  property bool waits: true
  readonly property bool ready: (still.hasContent || late.passed)
  visible: false
  onActiveChanged: late.passed = false
  Binding {
    // Not `visible`: a field would lose the keyboard.
    target: root.window.contentItem; property: "opacity"; value: 0
    when: root.waits && root.active && !root.ready
  }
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
