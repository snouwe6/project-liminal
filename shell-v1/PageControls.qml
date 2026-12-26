import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire

// What is on and how loud, and the ways out.
Column {
  id: root
  readonly property var speaker: Pipewire.defaultAudioSink
  readonly property var radio: Networking.devices.values.find(one => one.type === DeviceType.Wifi) ?? null
  readonly property var teeth: Bluetooth.defaultAdapter
  topPadding: 6
  bottomPadding: 6
  spacing: 22
  PwObjectTracker { objects: root.speaker ? [root.speaker] : [] }

  Row {
    anchors.horizontalCenter: parent.horizontalCenter
    spacing: 34
    Press {
      visible: root.radio !== null
      sign: "wifi"; text: root.radio?.networks.values.find(one => one.connected)?.name ?? qsTr("Wi-Fi")
      on: Networking.wifiEnabled
      onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
    }
    Press {
      visible: root.teeth !== null
      sign: "bluetooth"; text: qsTr("Bluetooth")
      on: root.teeth?.enabled ?? false
      onClicked: root.teeth.enabled = !root.teeth.enabled
    }
    Press { sign: "quiet"; text: qsTr("Quiet"); on: News.quiet; onClicked: News.quiet = !News.quiet }
    Press {
      sign: "settings"; text: qsTr("Settings")
      onClicked: Launcher.start({run: ["kstart", "--application", "systemsettings"]})
    }
  }
  Row {
    visible: root.speaker?.audio !== undefined && root.speaker !== null
    width: parent.width
    spacing: 14
    Press {
      id: mute
      named: false
      size: 40
      sign: root.speaker?.audio?.muted ? "silent" : "sound"
      text: root.speaker?.audio?.muted ? qsTr("Sound on") : qsTr("Sound off")
      onClicked: root.speaker.audio.muted = !root.speaker.audio.muted
    }
    Lights {
      name: qsTr("Volume")
      width: parent.width - mute.width - level.width - 28
      anchors.verticalCenter: parent.verticalCenter
      value: root.speaker?.audio?.volume ?? 0
      dim: root.speaker?.audio?.muted ?? false
      onMoved: to => { root.speaker.audio.muted = false; root.speaker.audio.volume = to; }
    }
    Text {
      id: level
      width: 46
      anchors.verticalCenter: parent.verticalCenter
      horizontalAlignment: Text.AlignRight
      text: Math.round((root.speaker?.audio?.volume ?? 0) * 100)
      color: Look.text
      font { family: Look.font; pixelSize: 16; weight: Font.Medium }
    }
  }
  Rectangle { width: parent.width - 28; height: 1; anchors.horizontalCenter: parent.horizontalCenter; color: Look.off }
  Row { // the ways out: smaller, apart from what one presses all day
    anchors.horizontalCenter: parent.horizontalCenter
    spacing: 30
    Repeater {
      model: Launcher.commands
      Press { required property var modelData; size: 40; sign: modelData.sign; text: modelData.name; onClicked: Launcher.start(modelData) }
    }
  }
}
