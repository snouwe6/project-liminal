import QtQuick

// A number that swings to its goal. Worked out from the clock, not step by step: a late frame
// still lands in the right place. A new goal on the way takes over place and speed.
// `follow` puts it somewhere at once, under a finger; `release` lets it swing on from there.
//   Spring { id: wide; to: open ? 300 : 100 }   ->   width: wide.value
FrameAnimation {
  id: root
  property real to: 0
  property real damping: 0.85   // 1 never swings past, lower bounces
  property real stiffness: 500
  property real near: 0.25      // close enough to stop
  property real value: 0

  property real _from: 0
  property real _push: 0        // the speed it started with, per second
  property double _start: 0
  property bool _ready: false

  running: false
  Component.onCompleted: { value = to; _ready = true; }
  onToChanged: {
    if (!_ready) return;
    const now = Date.now(), at = running ? _at((now - _start) / 1000) : {off: value - _goal, speed: 0};
    _from = at.off + _goal - to;
    _push = at.speed;
    _start = now;
    _goal = to;
    running = true;
  }
  function follow(place) { running = false; value = place; }
  function release(speed) {
    _from = value - to;
    _push = speed;
    _start = Date.now();
    _goal = to;
    running = true;
  }

  property real _goal: 0
  on_ReadyChanged: _goal = to
  onTriggered: {
    const at = _at((Date.now() - _start) / 1000);
    if (Math.abs(at.off) < near && Math.abs(at.speed) < near * 20) { value = _goal; stop(); }
    else value = _goal + at.off;
  }

  // How far from the goal, and how fast, after this many seconds.
  function _at(t) {
    const w = Math.sqrt(stiffness), fade = Math.exp(-Math.min(1, damping) * w * t);
    if (damping >= 1) {
      const b = _push + w * _from;
      return {off: (_from + b * t) * fade, speed: (_push - w * b * t) * fade};
    }
    const d = w * Math.sqrt(1 - damping * damping), b = (_push + damping * w * _from) / d;
    const c = Math.cos(d * t), s = Math.sin(d * t);
    return {
      off: (_from * c + b * s) * fade,
      speed: ((b * d - damping * w * _from) * c - (_from * d + damping * w * b) * s) * fade
    };
  }
}
