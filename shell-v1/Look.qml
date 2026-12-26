pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Every colour, size and time, once. Black glass, greys and white, after NIHIL; the painting has the colour.
Singleton {
  id: root
  // Smoked glass is this over what KWin has blurred; tests/boot.py measures the words on it over a white window.
  readonly property color glass: "#c40a0b0c"
  readonly property color rim: "#26ffffff"
  readonly property color text: "#f4f4f4"
  readonly property color quiet: "#c2f4f4f4"
  readonly property color chosen: "#2cffffff"
  readonly property color on: "#f2f2f2"      // what is on, with textOn in it
  readonly property color textOn: "#0b0b0b"
  readonly property color off: "#1effffff"   // what could be on, and lights that are out
  readonly property color alarm: "#ff5a5f"   // only to interrupt

  readonly property string font: "Onest"
  readonly property string dots: "Doto"
  readonly property int radius: 24
  readonly property int inner: 14
  readonly property int row: 44 // big enough for a finger
  readonly property int gap: 12
  readonly property int wide: 600
  readonly property int head: 60
  readonly property int foot: 66

  // Springs: damping (1 does not bounce) and stiffness (more is faster).
  readonly property var opening: [0.72, 380]
  readonly property var openingWide: [0.82, 330] // height leads, or it looks like a box being scaled
  readonly property var closing: [1, 800]
  readonly property var hop: [0.62, 520]
  readonly property int fade: still ? 0 : 110

  // KDE's own setting for less movement: 0 means none.
  property bool still: false
  FileView {
    path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/kdeglobals"
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: root.still = /^AnimationDurationFactor=0(\.0+)?$/m.test(text())
  }
}
