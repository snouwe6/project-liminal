import QtQuick
import QtQuick.Shapes

// One stroke, one family, drawn here: 24 x 24 units.
Item {
  id: root
  property string name
  property color color: Look.text
  property int size: 20
  readonly property var lines: ({
    open: "M17 11A6 6 0 1 1 5 11A6 6 0 1 1 17 11M15.4 15.4L20 20",
    windows: "M5 5H14A2 2 0 0 1 16 7V13A2 2 0 0 1 14 15H5A2 2 0 0 1 3 13V7A2 2 0 0 1 5 5M8 19H18A2 2 0 0 0 20 17V9",
    controls: "M4 8H13M17 8H20M4 16H7M11 16H20M17 8A2 2 0 1 1 13 8A2 2 0 1 1 17 8M11 16A2 2 0 1 1 7 16A2 2 0 1 1 11 16",
    messages: "M5 6H19M5 12H19M5 18H13",
    today: "M7 5H17A3 3 0 0 1 20 8V17A3 3 0 0 1 17 20H7A3 3 0 0 1 4 17V8A3 3 0 0 1 7 5M4 10H20M9 3V7M15 3V7",
    wifi: "M3 9A13 13 0 0 1 21 9M6.5 13A8 8 0 0 1 17.5 13M10 16.5A3 3 0 0 1 14 16.5M12 20V20.1",
    bluetooth: "M7 8L17 16L12 20V4L17 8L7 16",
    quiet: "M6 16V11A6 6 0 0 1 18 11V16L19.5 18H4.5ZM4 4L20 20",
    sound: "M4 10V14H8L13 18V6L8 10ZM17 9A4 4 0 0 1 17 15",
    silent: "M4 10V14H8L13 18V6L8 10ZM17 10L21 14M21 10L17 14",
    settings: "M12 8.5A3.5 3.5 0 1 1 12 15.5A3.5 3.5 0 1 1 12 8.5M12 3V5.5M12 18.5V21M3 12H5.5M18.5 12H21M5.6 5.6L7.4 7.4M16.6 16.6L18.4 18.4M5.6 18.4L7.4 16.6M16.6 7.4L18.4 5.6",
    close: "M7 7L17 17M17 7L7 17",
    back: "M14 7L9 12L14 17", next: "M10 7L15 12L10 17",
    earlier: "M18 6L10 12L18 18ZM7 6V18", later: "M6 6L14 12L6 18ZM17 6V18", play: "M8 5L18 12L8 19Z", pause: "M9 6V18M15 6V18",
    lock: "M7 11H17A2 2 0 0 1 19 13V18A2 2 0 0 1 17 20H7A2 2 0 0 1 5 18V13A2 2 0 0 1 7 11M8 11V8A4 4 0 0 1 16 8V11",
    sleep: "M19 14A8 8 0 1 1 10 4A6.5 6.5 0 0 0 19 14Z",
    leave: "M10 5H6V19H10M10 12H20M16 8L20 12L16 16",
    restart: "M18.5 9A7.5 7.5 0 1 0 19.5 12M19 4V9H14",
    off: "M12 4V12M7 7A7 7 0 1 0 17 7"
  })
  implicitWidth: size
  implicitHeight: size
  Accessible.ignored: true
  Shape {
    width: 24; height: 24
    scale: root.size / 24
    transformOrigin: Item.TopLeft
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: root.color
      strokeWidth: 1.7
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      joinStyle: ShapePath.RoundJoin
      PathSvg { path: root.lines[root.name] ?? "" }
    }
  }
}
