import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
  id: root
  anchors { left: true; right: true; top: true; bottom: true }
  color: "#1c2126"
  WlrLayershell.layer: WlrLayer.Background
  WlrLayershell.namespace: "liminal-wallpaper"
  exclusionMode: ExclusionMode.Ignore
  mask: Region {}

  Image {
    anchors.fill: parent
    source: "file:///usr/share/liminal/wallpapers/storm.jpg"
    // Only as large as the screen can show. One side is enough: the picture keeps its shape.
    sourceSize.height: Math.ceil(Math.max(root.height, root.width * 0.6) * Screen.devicePixelRatio)
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    Accessible.ignored: true
  }
}
