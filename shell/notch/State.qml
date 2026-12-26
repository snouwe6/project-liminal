pragma Singleton
import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import ".."
import "../audio" as Audio
import "../battery" as Battery
import "../bluetooth" as Bluetooth
import "../media" as Media
import "../settings/appearance" as Appearance
import Liminal.System
import "pull.js" as Pull

// What the notch says. It is about now: the newest replaces the one before, and then it is quiet.
// What stays true for a while belongs in the sidebar.
Singleton {
  id: root
  readonly property var looks: ["glass", "black", "interface"]
  property string look: "glass"

  // The screen it is open on, or none.
  property string opened: ""
  function toggle(output) {
    const here = output || Compositor.focusedOutputName || Quickshell.screens[0].name;
    opened = opened === here ? "" : here;
  }
  // ── Four fingers pull it open ──────────────────────────────────────────────
  property string pulledOn: "" // the screen it is being pulled on
  property real pulled: 0      // how far, 0 to 1
  signal released(string output, real speed)
  property var _pull: null
  Connections {
    target: Fingers
    function onBegan(fingers) { root._pull = fingers === 4 && !root.opened ? Pull.begin(300) : null; }
    function onMoved(sideways, down, seconds) {
      const share = root._pull ? Pull.move(root._pull, sideways, down, seconds) : null;
      if (typeof share !== "number") return;
      root.pulled = share;
      if (root.pulledOn) return;
      root.now = null;
      root.pulledOn = Compositor.focusedOutputName || Quickshell.screens[0].name;
    }
    function onEnded(cancelled, seconds) {
      const output = root.pulledOn, result = root._pull ? Pull.end(root._pull, cancelled, seconds) : null;
      root._pull = null;
      if (!output) return;
      if (result?.opens) root.opened = output;
      root.pulledOn = "";
      root.released(output, result?.speed ?? 0);
    }
  }
  Connections {
    target: Compositor
    function onOverviewOpenChanged() { if (Compositor.overviewOpen) root.opened = ""; }
  }

  onOpenedChanged: {
    Appearance.State.notchOutput = opened;
    if (opened) now = null;
  }

  // {text, detail, icon, picture, level, colour, output}. level from 0 to 1 draws a bar.
  property var now: null
  function say(news) {
    if (opened || pulledOn) return; // it shows all of this itself, and what you do there is not news
    now = Object.assign({text: "", detail: "", icon: "", picture: "", level: -1, colour: Theme.colors.text,
                         output: Compositor.focusedOutputName}, news);
    leave.interval = now.level >= 0 ? 1400 : 2600;
    leave.restart();
  }
  Timer { id: leave; onTriggered: root.now = null }

  // The first values after the start are not news.
  property bool awake: false
  Timer { interval: 2000; running: true; onTriggered: { root._connected = root._names(); root.awake = true; } }

  function choose(name) {
    if (!looks.includes(name)) return;
    look = name;
    file.setText(JSON.stringify({look: name}) + "\n");
  }
  FileView {
    id: file
    path: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/liminal/notch.json"
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      try {
        const saved = JSON.parse(text()).look;
        if (root.looks.includes(saved)) root.look = saved;
      } catch (error) { console.warn("Notch:", error); }
    }
  }

  function percent(value) { return Math.round(value * 100) + "%"; }
  function icon(name) { return Qt.resolvedUrl("../assets/" + name + ".svg"); }

  Connections {
    target: Audio.State
    function onKeyboardOutputVolumeChanged(value) {
      const muted = Audio.State.outputMuted;
      root.say({icon: root.icon(muted ? "volume-mute" : "sound"), level: muted ? 0 : value,
                detail: muted ? "Muted" : root.percent(value)});
    }
    function onKeyboardInputMuted(muted) {
      root.say({icon: root.icon(muted ? "notch/microphone-off" : "notch/microphone"),
                text: muted ? "Microphone off" : "Microphone on"});
    }
  }
  Connections {
    target: Appearance.State
    function onKeyboardBrightnessChanged(output, value) {
      root.say({icon: root.icon("brightness"), level: value, detail: root.percent(value), output: output});
    }
  }
  Connections {
    target: Compositor
    function onKeyboardLayoutSwitched() {
      root.say({icon: root.icon("bluetooth/keyboard"), text: Compositor.keyboardLayouts[Compositor.keyboardLayoutIndex]});
    }
  }
  Connections {
    target: Battery.State
    function onChargingChanged() {
      if (root.awake && Battery.State.present)
        root.say({icon: root.icon("battery/bolt"), text: Battery.State.charging ? "Plugged in" : "On battery",
                  detail: Battery.State.level + "%"});
    }
    function onRanLow() {
      root.say({icon: root.icon("battery/bolt"), text: "Battery low", detail: Battery.State.level + "%",
                colour: Battery.State.lowColor});
    }
  }

  // Title and cover of a new song arrive one after the other.
  Connections {
    target: Media.State
    function onTitleChanged() { if (root.awake) song.restart(); }
  }
  Timer {
    id: song
    interval: 400
    onTriggered: if (Media.State.isPlaying && Media.State.title)
      root.say({picture: Media.State.artUrl, text: Media.State.title, detail: Media.State.currentPlayer?.trackArtist ?? ""})
  }

  // A device tells its battery a moment after it has connected.
  property var _connected: []
  property string _arrived: ""
  function _names() { return Bluetooth.State.devices.filter(d => d.connected).map(d => d.path); }
  Connections {
    target: Bluetooth.State
    function onDevicesChanged() {
      if (!root.awake) return;
      const before = root._connected, connected = root._names();
      root._connected = connected;
      const fresh = connected.find(path => !before.includes(path));
      if (fresh) { root._arrived = fresh; greet.restart(); }
    }
  }
  Timer {
    id: greet
    interval: 1200
    onTriggered: {
      const device = Bluetooth.State.deviceFor(root._arrived);
      if (device?.connected)
        root.say({icon: root.icon("bluetooth/" + device.icon), text: device.name,
                  detail: device.battery >= 0 ? device.battery + "%" : ""});
    }
  }

  // Who listens. Programs that only watch what the speakers play do not count.
  readonly property var _recorders: Pipewire.ready ? Pipewire.nodes.values.filter(node =>
      node.isStream && !node.isSink && node.audio && node.name !== "quickshell") : []
  PwObjectTracker { objects: root._recorders }
  readonly property var listeners: _recorders.filter(node => node.properties["stream.capture.sink"] !== "true"
      && node.properties["stream.monitor"] !== "true")
      .map(node => node.properties["application.name"] || node.name)
  // PipeWire takes a new stream away and brings it back within milliseconds, and says only then
  // what it records.
  property bool listening: false
  onListenersChanged: settle.restart()
  Timer { id: settle; interval: 250; onTriggered: root.listening = root.listeners.length > 0 }
  onListeningChanged: if (listening)
    say({icon: icon("notch/microphone"), text: listeners[0], detail: "is listening", colour: "#FFB35C"})
}
