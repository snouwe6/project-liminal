pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

// The keyboard on the screen, and the way of its letters into the window that has the focus.
// wtype needs no rights and holds no key down, unlike ydotool, which the others use.
Singleton {
  id: root
  property string opened: "" // the screen it is on, or none
  property real height: 0
  function toggle() { opened = opened ? "" : Compositor.focusedOutputName || Quickshell.screens[0].name; }

  // One after the other: two at once could change places.
  property var waiting: []
  function type(text, ctrl) { send(ctrl ? {arguments: ["-M", "ctrl", "-k", text === " " ? "space" : text.toLowerCase(), "-m", "ctrl"]} : {text: text}); }
  function press(key, ctrl) { send({arguments: ctrl ? ["-M", "ctrl", "-k", key, "-m", "ctrl"] : ["-k", key]}); }
  function send(next) { waiting = [...waiting, next]; work(); }
  function work() {
    if (writer.running || !waiting.length) return;
    const next = waiting[0];
    let count = 1;
    writer.text = next.text ?? "";
    while (next.text && waiting[count]?.text) writer.text += waiting[count++].text;
    waiting = waiting.slice(count);
    // Text by stdin: what stands in a command line can be read by every program.
    writer.command = ["wtype", ...(next.arguments ?? ["-"])];
    writer.stdinEnabled = true;
    writer.running = true;
  }
  Process {
    id: writer
    property string text
    onStarted: { if (text) write(text); text = ""; stdinEnabled = false; }
    onExited: Qt.callLater(root.work)
  }
}
