import QtQuick

// A level in small lights, as NIHIL draws them (SegSlider, MIT, poligle). To drag, to scroll, for the keys.
Item {
  id: root
  property real value: 0
  property string name: ""
  property int count: 32
  property bool dim: false
  property bool live: true // false: only to look at
  signal moved(real value)
  readonly property int lit: Math.round(Math.max(0, Math.min(1, value)) * count)
  readonly property real one: (width - (count - 1) * 4) / count
  property real _wheel: 0
  function _to(share) { moved(Math.max(0, Math.min(1, share))); }

  implicitHeight: 14
  Accessible.role: live ? Accessible.Slider : Accessible.ProgressBar
  Accessible.name: name
  Accessible.onIncreaseAction: _to(value + 0.05)
  Accessible.onDecreaseAction: _to(value - 0.05)
  Repeater {
    model: root.count
    Rectangle {
      required property int index
      x: index * (root.one + 4)
      width: root.one
      height: root.height
      radius: Math.min(3, height / 2)
      color: index < root.lit ? (root.dim ? Look.quiet : Look.on) : Look.off
      Behavior on color { ColorAnimation { duration: Look.fade } }
    }
  }
  MouseArea {
    enabled: root.live
    anchors { fill: parent; topMargin: -15; bottomMargin: -15 }
    preventStealing: true
    onPressed: event => root._to(event.x / width)
    onPositionChanged: event => root._to(event.x / width)
    onWheel: event => {
      root._wheel += event.angleDelta.y; // a touchpad sends it in small parts
      const steps = Math.trunc(root._wheel / 120);
      root._wheel -= steps * 120;
      if (steps) root._to(root.value + steps * 0.05);
    }
  }
}
