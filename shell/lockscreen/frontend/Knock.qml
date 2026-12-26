import QtQuick

// What the door knows of an attempt to get in. The marks on it, its rattle and its opening
// all follow from this, on every screen at once.
QtObject {
  id: root
  property int length: 0
  property string phase: "open" // for typing; then "asking", and "right" or "wrong"
  property bool fingerprintAvailable: false
  readonly property bool acceptingInput: phase === "open"

  signal successAnimationFinished
  signal errorAnimationFinished

  function reset() { pause.stop(); phase = "open"; length = 0; }
  function syncLength(count) { if (acceptingInput) length = count; }
  function beginAuthentication(count) { length = count; phase = "asking"; }
  function authenticationFailed() { if (phase === "asking") _answer("wrong", 420); }
  function authenticationSucceeded() { if (phase === "asking") _answer("right", 90); }

  function _answer(what, wait) { phase = what; pause.interval = wait; pause.restart(); }
  property Timer pause: Timer {
    onTriggered: {
      if (root.phase === "right") return root.successAnimationFinished();
      root.reset();
      root.errorAnimationFinished();
    }
  }
}
