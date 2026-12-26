import QtQuick
import "../.." as Shell

// The door opening: 0 closed, 1 as wide as the screen. It can be started and held, until the
// desktop behind it is ready to be seen.
Item {
  id: root
  property bool started: false
  property bool animationPaused: false
  readonly property bool running: started && !animationPaused
  readonly property real open: way.value
  signal finished

  function start() { started = true; }
  function reset() { started = false; }

  Shell.Spring {
    id: way
    to: root.running ? 1 : 0
    damping: 1; stiffness: 190; near: 0.002
    onRunningChanged: if (!running && root.running) root.finished()
  }
}
