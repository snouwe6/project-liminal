import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import Liminal.Daylight as Daylight

// The picture the desktop has, sharp; for somebody without one of their own, ours.
Item {
  id: root
  property string mode: "custom"
  property url picture: "file://" + Quickshell.shellDir + "/../wallpapers/storm.jpg"

  FileView {
    path: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/liminal/wallpaper.json"
    printErrors: false
    onLoaded: {
      try {
        const chosen = JSON.parse(text());
        if (chosen.url) root.picture = chosen.url;
        if (chosen.mode) root.mode = chosen.mode;
      } catch (error) { console.warn("Wallpaper of the lock screen:", error); }
    }
  }
  Loader {
    anchors.fill: parent
    active: root.mode === "dynamic" || image.status === Image.Error
    sourceComponent: Daylight.Sky { live: false }
  }
  Image {
    id: image
    anchors.fill: parent
    visible: root.mode !== "dynamic"
    source: visible ? root.picture : ""
    sourceSize.width: width
    fillMode: Image.PreserveAspectCrop
  }
}
