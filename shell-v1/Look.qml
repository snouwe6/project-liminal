pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Every colour, size and time, once.
Singleton {
  id: root
  // Frosted glass is this over what KWin has blurred. White on it, also on the chosen row, keeps
  // 4.5 : 1 over a white window too.
  readonly property color glass: "#b8101418"
  readonly property color rim: "#24ffffff"
  readonly property color text: "#ffffff"
  readonly property color quiet: "#ccffffff"
  readonly property color chosen: "#2effffff"
  readonly property string font: "Onest"
  readonly property int radius: 22
  readonly property int row: 44 // big enough for a finger
  readonly property int gap: 10

  // KDE's own setting for less movement: 0 means none.
  property bool still: false
  readonly property int pace: still ? 0 : 240
  FileView {
    path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/kdeglobals"
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: root.still = /^AnimationDurationFactor=0(\.0+)?$/m.test(text())
  }
}
