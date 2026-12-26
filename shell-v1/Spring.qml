import QtQuick
import "spring.js" as Solve

// A number on a spring. It follows `to`, may be sent elsewhere at any moment and keeps its speed.
// Solved from the time since its first picture: a late one is still right, and when a page takes long
// to appear the movement waits for it instead of being over. At rest it does nothing.
FrameAnimation {
  id: root
  property real to: 0
  property real value: 0
  property real speed: 0
  property var feel: Look.closing
  property real near: 0.25  // this close is there
  property real reach: -1   // be this near at once and spring only the rest
  property bool snap: false // no movement, such as while nobody sees it
  property var _from: ({x: 0, v: 0})
  property bool _ready: false
  property real _begin: -1

  function land() { running = false; speed = 0; value = to; }
  function go() {
    if (!_ready || snap || Look.still) return land();
    if (reach >= 0 && Math.abs(value - to) > reach) { value = to + Math.sign(value - to) * reach; speed = 0; }
    _from = {x: value - to, v: speed};
    _begin = -1;
    restart();
  }
  // A finger lets go here, this fast.
  function release(at, fast) { value = at; speed = fast; go(); }

  running: false
  onToChanged: go()
  onTriggered: {
    if (_begin < 0) _begin = Math.max(0, elapsedTime - 0.016);
    const now = Solve.at(_from.x, _from.v, feel[0], feel[1], elapsedTime - _begin);
    if (Math.abs(now.x) < near && Math.abs(now.v) / Math.sqrt(feel[1]) < near) return land();
    speed = now.v;
    value = to + now.x;
  }
  Component.onCompleted: { land(); _ready = true; }
}
