import QtQuick
import Quickshell.Wayland

// What lies behind a panel: one still picture of the screen, taken as the panel opens.
// The window offers it to its panes with
//   readonly property Item glassBehind: behind.picture
//   ScreenBehind { id: behind; window: root; active: root.visible }
Item {
  id: root
  required property var window
  required property bool active
  readonly property Item picture: active && still.hasContent ? texture : null
  visible: false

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
