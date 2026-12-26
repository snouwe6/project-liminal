import QtQuick
import Quickshell.Widgets
import "." as Notch
import ".."
import "../audio" as Audio
import "../bluetooth" as Bluetooth
import "../media" as Media
import "../settings/appearance" as Appearance

// The open notch: what is playing, the levels, and the devices that are with you. A part that
// has nothing to offer is not there.
Column {
  id: root
  width: 380
  spacing: 14
  readonly property alias nextButton: next
  readonly property var devices: Bluetooth.State.devices.filter(d => d.connected)
  readonly property bool empty: !Media.State.hasPlayer && !Audio.State.hasOutput
      && !Appearance.State.brightnessAvailable && devices.length === 0

  component Label: Text {
    color: Theme.colors.text; textFormat: Text.PlainText; elide: Text.ElideRight
    font { family: Theme.fontFamily; pixelSize: 15; weight: Font.Medium }
  }
  // Big enough for a finger, small to look at.
  component Button: IconButton {
    width: 40; height: 40; iconWidth: 20; iconHeight: 20; restingOpacity: 0.85
    Accessible.role: Accessible.Button
    Accessible.name: accessibleName
    Accessible.onPressAction: clicked()
  }
  component Level: Row {
    id: level
    property alias icon: sign.iconSource
    property alias name: sign.accessibleName
    property alias value: slider.externalValue
    property alias muted: slider.muted
    signal pressed
    signal moved(real value)
    signal held(bool down)
    spacing: 8
    Button { id: sign; iconWidth: 18; iconHeight: 18; onClicked: level.pressed() }
    Slider {
      id: slider
      anchors.verticalCenter: parent.verticalCenter
      width: root.width - 48
      trackColor: Qt.alpha(Theme.colors.text, 0.2)
      wheelEnabled: true; stepSize: 0.01
      onMoved: level.moved(value)
      onDragStarted: level.held(true)
      onDragFinished: level.held(false)
      Accessible.role: Accessible.Slider
      Accessible.name: level.name
    }
  }

  Row {
    visible: Media.State.hasPlayer
    spacing: 12
    ClippingRectangle {
      width: 56; height: 56; radius: 10; color: Qt.alpha(Theme.colors.text, 0.12)
      Image { anchors.fill: parent; source: Media.State.artUrl; sourceSize: Qt.size(112, 112); fillMode: Image.PreserveAspectCrop; asynchronous: true }
    }
    Column {
      anchors.verticalCenter: parent.verticalCenter
      width: root.width - 56 - 120 - 24
      spacing: 2
      Label { width: parent.width; text: Media.State.title || Media.State.identity }
      Label { width: parent.width; text: Media.State.currentPlayer?.trackArtist ?? ""; opacity: 0.7; font.pixelSize: 13; visible: text !== "" }
    }
    Row {
      anchors.verticalCenter: parent.verticalCenter
      Button { enabled: Media.State.canPrevious; opacity: enabled ? 1 : 0.35; iconSource: Notch.State.icon("media/previous"); accessibleName: "Previous song"; onClicked: Media.State.previous() }
      Button { enabled: Media.State.canPlayPause; opacity: enabled ? 1 : 0.35; iconSource: Notch.State.icon(Media.State.isPlaying ? "media/pause" : "media/play"); accessibleName: Media.State.isPlaying ? "Pause" : "Play"; onClicked: Media.State.playPause() }
      Button { id: next; enabled: Media.State.canNext; opacity: enabled ? 1 : 0.35; iconSource: Notch.State.icon("media/next"); accessibleName: "Next song"; onClicked: Media.State.next() }
    }
  }
  Level {
    visible: Audio.State.hasOutput
    icon: Notch.State.icon(Audio.State.outputMuted ? "volume-mute" : "sound"); name: "Volume"
    value: Audio.State.outputVolume; muted: Audio.State.outputMuted
    onPressed: Audio.State.toggleMuteQuietly()
    onMoved: value => Audio.State.setOutputVolume(value)
  }
  Level {
    visible: Appearance.State.brightnessAvailable
    icon: Notch.State.icon("brightness"); name: "Screen brightness"
    value: Appearance.State.brightness
    onMoved: value => Appearance.State.setBrightness(value)
    onHeld: down => { Appearance.State.draggingBrightness = down; if (!down) Appearance.State.flushBrightness(); }
  }
  Flow {
    visible: root.devices.length > 0
    width: parent.width
    spacing: 8
    Repeater {
      model: root.devices
      Rectangle {
        id: device
        required property var modelData
        width: Math.min(inside.implicitWidth + 24, root.width); height: 34; radius: 12
        color: Qt.alpha(Theme.colors.text, 0.1)
        Row {
          id: inside
          x: 12; anchors.verticalCenter: parent.verticalCenter; spacing: 8
          Image { width: 16; height: 16; sourceSize: Qt.size(32, 32); fillMode: Image.PreserveAspectFit; source: Notch.State.icon("bluetooth/" + device.modelData.icon); anchors.verticalCenter: parent.verticalCenter }
          Label { text: device.modelData.name; font.pixelSize: 13; width: Math.min(implicitWidth, 220) }
          Label { visible: device.modelData.battery >= 0; text: device.modelData.battery + "%"; font.pixelSize: 13; color: device.modelData.battery <= 15 ? "#FF9F67" : Theme.colors.text; opacity: 0.8 }
        }
      }
    }
  }
  Label { visible: root.empty; width: parent.width; height: 40; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: "Nothing is playing"; opacity: 0.7 }
}
