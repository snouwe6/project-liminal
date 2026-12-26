import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Shapes
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Wayland
import "spring.js" as Solve

// Hangs from the middle of the upper edge: the time, for a moment what a program says, and five
// pages when it is opened. The surface keeps its size and only the shape in it moves; a click
// beside the shape goes to what lies below.
PanelWindow {
  id: root
  readonly property bool open: Launcher.output === screen.name
  readonly property var news: open || pulled ? null : News.now
  readonly property bool shown: open || pulled || high.value > low + 40 // is there a page to see
  readonly property real low: news ? said.implicitHeight + 24 : 34
  readonly property real slim: news ? Math.min(420, said.implicitWidth + 48) : time.implicitWidth * time.small + 40 + (weak ? 74 : 0)
  readonly property real full: Look.head + pageHigh + Look.gap + Look.foot
  property real pageHigh: 224
  readonly property real part: Math.max(0, Math.min(1, (high.value - 34) / (full - 34))) // how far it is open

  readonly property UPowerDevice battery: UPower.displayDevice
  readonly property bool charged: battery.ready && battery.isLaptopBattery
  readonly property bool weak: charged && UPower.onBattery && battery.percentage < 0.2 && !news

  // A finger, or a held button, has the shape: it goes exactly where that goes.
  property bool pulled: false
  function pull(by) {
    const from = open ? full : 34, to = from + by;
    pulled = true;
    high.running = wide.running = false;
    high.value = to > full ? full + Solve.rubber(to - full, 60) : Math.max(34, to);
    wide.value = slim + (Look.wide - slim) * Math.min(1, Math.max(0, (high.value - 34) / 160));
  }
  function drop(speed) {
    const stay = Solve.opens(high.value, speed, 34, full);
    high.speed = speed; wide.speed = 0;
    if (stay && !open) Launcher.begin(screen.name); else if (!stay && open) Launcher.close();
    pulled = false;
    high.go(); wide.go();
  }
  Spring { id: high; to: root.open ? root.full : root.low; feel: root.open ? Look.opening : Look.closing }
  Spring { id: wide; to: root.open ? Look.wide : root.slim; feel: root.open ? Look.openingWide : Look.closing }

  anchors.top: true
  implicitWidth: Look.wide + 80
  implicitHeight: 640
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  // Below a window that fills the screen, such as a film, until it is asked for.
  WlrLayershell.layer: open || pulled ? WlrLayer.Overlay : WlrLayer.Top
  WlrLayershell.namespace: "liminal-notch"
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  mask: Region { item: shape }
  // KWin hears of a new blur before it has the picture that belongs to it. So a growing notch blurs
  // what was drawn last, and a shrinking one what comes next.
  property size drawn: Qt.size(0, 0)
  Connections {
    target: shape.Window.window
    function onFrameSwapped() { if (root.drawn.width !== shape.width || root.drawn.height !== shape.height) root.drawn = Qt.size(shape.width, shape.height); }
  }
  // The upper corners lie above the screen, so the glass comes straight out of its edge.
  BackgroundEffect.blurRegion: Region {
    readonly property real across: Math.min(root.drawn.width, shape.width)
    x: Math.round((root.width - across) / 2); y: -Look.radius
    width: Math.round(across); height: Math.round(Math.min(root.drawn.height, shape.height)) + Look.radius
    radius: Math.round(glass.corner)
  }

  // A click or a tap beside the open notch closes it.
  PanelWindow {
    visible: root.open
    screen: root.screen
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "liminal-beside"
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: Launcher.close() }
  }

  Shape { // the glass, with the small curves that join it to the edge of the screen
    id: glass
    readonly property real corner: Math.min(Look.radius, shape.height / 2)
    readonly property real join: 10
    x: shape.x - join
    width: shape.width + 2 * join
    height: shape.height
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: Look.rim
      strokeWidth: 1
      fillColor: Look.glass
      startX: 0; startY: -1
      PathQuad { x: glass.join; y: glass.join; controlX: glass.join; controlY: 0 }
      PathLine { x: glass.join; y: glass.height - glass.corner }
      PathArc { x: glass.join + glass.corner; y: glass.height; radiusX: glass.corner; radiusY: glass.corner; direction: PathArc.Counterclockwise }
      PathLine { x: glass.width - glass.join - glass.corner; y: glass.height }
      PathArc { x: glass.width - glass.join; y: glass.height - glass.corner; radiusX: glass.corner; radiusY: glass.corner; direction: PathArc.Counterclockwise }
      PathLine { x: glass.width - glass.join; y: glass.join }
      PathQuad { x: glass.width; y: -1; controlX: glass.width - glass.join; controlY: 0 }
    }
  }

  Item {
    id: shape
    anchors.horizontalCenter: parent.horizontalCenter
    width: wide.value
    height: high.value
    clip: true // the edge uncovers what is in it

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Text { // one time in every state: it grows and goes to its place
      id: time
      readonly property real small: 0.56
      x: (shape.width - width) / 2 - (root.weak ? 37 * (1 - root.part) : 0)
      y: (17 + (Look.head / 2 + 2 - 17) * root.part) - height / 2
      scale: small + (1 - small) * root.part
      opacity: root.news ? 0 : 1
      Behavior on opacity { NumberAnimation { duration: Look.fade } }
      renderType: Text.CurveRendering
      text: clock.date.toLocaleTimeString(Qt.locale(), Qt.locale().timeFormat(Locale.ShortFormat).replace(/\s*AP\s*/i, "")) // no room for "PM"
      color: Look.text
      font { family: Look.dots; pixelSize: 36; variableAxes: ({wght: 900, ROND: 100}); features: ({calt: 0, liga: 0}) } // an ordinary colon
    }
    Text {
      visible: root.weak
      anchors { right: parent.right; rightMargin: 20 }
      y: 17 - height / 2
      opacity: 1 - root.part * 3
      text: Math.round(root.battery.percentage * 100) + " %"
      color: Look.alarm
      font { family: Look.font; pixelSize: 14; weight: Font.DemiBold }
    }
    Text {
      x: 22
      y: Look.head / 2 + 2 - height / 2
      opacity: root.part * 2 - 1
      text: clock.date.toLocaleDateString(Qt.locale(), "dddd d MMMM")
      color: Look.quiet
      font { family: Look.font; pixelSize: 14 }
    }
    Text {
      visible: root.charged
      anchors { right: parent.right; rightMargin: 22 }
      y: Look.head / 2 + 2 - height / 2
      opacity: root.part * 2 - 1
      text: Math.round(root.battery.percentage * 100) + " %"
      color: UPower.onBattery && root.battery.percentage < 0.2 ? Look.alarm : Look.quiet
      font { family: Look.font; pixelSize: 14 }
    }

    Column {
      id: said
      anchors.centerIn: parent
      opacity: root.news ? 1 : 0
      visible: opacity > 0
      Behavior on opacity { NumberAnimation { duration: Look.fade } }
      // What it said stays while it fades.
      property var last: null
      Connections { target: root; function onNewsChanged() { if (root.news) { said.last = {title: root.news.summary, text: root.news.body}; run.restart(); } } }
      Text {
        width: Math.min(implicitWidth, 372)
        anchors.horizontalCenter: parent.horizontalCenter
        text: said.last?.title ?? ""
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Look.text
        font { family: Look.font; pixelSize: 15; weight: Font.Medium }
      }
      Text {
        width: Math.min(implicitWidth, 372)
        anchors.horizontalCenter: parent.horizontalCenter
        visible: text !== ""
        text: String(said.last?.text ?? "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ")
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Look.quiet
        font { family: Look.font; pixelSize: 13 }
      }
    }

    // Closed: a tap or a pull opens it.
    TapHandler { enabled: !root.open; onTapped: if (root.news) root.news.dismiss(); else Launcher.toggle(root.screen.name) }
    Grip { enabled: !root.open || root.pulled }

    FocusScope {
      id: panel
      anchors.horizontalCenter: parent.horizontalCenter
      width: Look.wide - 2 * Look.gap
      height: parent.height
      visible: root.shown
      opacity: Math.min(1, root.part * 1.6)

      Item { // the head is a handle too: pushed up, it closes
        width: parent.width; height: Look.head
        Grip { enabled: root.open }
      }
      TextField { // has the keyboard on every page: typing leads back to the search
        id: field
        y: Look.head
        width: parent.width
        height: Look.row
        leftPadding: 14
        focus: true
        opacity: Launcher.page === "open" ? 1 : 0
        text: Launcher.query
        onTextEdited: Launcher.query = text
        placeholderText: qsTr("Type to find")
        placeholderTextColor: Look.quiet
        color: Look.text
        font { family: Look.font; pixelSize: 19 }
        background: null
        Accessible.name: qsTr("Find programs and windows")
        Connections { target: root; function onOpenChanged() { if (root.open) field.forceActiveFocus(); } }
        Keys.onPressed: event => {
          const grid = Launcher.page === "windows", held = event.modifiers & Qt.ControlModifier;
          event.accepted = true;
          if (event.key === Qt.Key_Escape) Launcher.close();
          else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) Launcher.enter();
          else if (held && event.key >= Qt.Key_1 && event.key <= Qt.Key_5) Launcher.show(event.key - Qt.Key_1);
          else if (held && event.key === Qt.Key_Tab) Launcher.show((Launcher.number + 1) % 5);
          else if (held && event.key === Qt.Key_Backtab) Launcher.show((Launcher.number + 4) % 5);
          else if (held && event.key === Qt.Key_W && grid) { if (Tasks.list[Launcher.chosen]) Tasks.end(Tasks.list[Launcher.chosen].id); }
          else if (event.key === Qt.Key_Down) Launcher.move(grid ? Launcher.across : 1);
          else if (event.key === Qt.Key_Up) Launcher.move(grid ? -Launcher.across : -1);
          else if (event.key === Qt.Key_Tab || grid && event.key === Qt.Key_Right) Launcher.move(1);
          else if (event.key === Qt.Key_Backtab || grid && event.key === Qt.Key_Left) Launcher.move(-1);
          else event.accepted = false;
        }
      }

      Item { // the page lies still, the edge uncovers it
        y: Look.head
        width: parent.width
        height: Math.max(0, high.value - Look.head - Look.foot)
        clip: true
        Repeater {
          model: ["PageOpen.qml", "PageWindows.qml", "PageControls.qml", "PageMessages.qml", "PageToday.qml"]
          Loader {
            id: page
            required property string modelData
            required property int index
            readonly property bool current: index === Launcher.number
            width: panel.width
            source: active ? modelData : ""
            active: index === 0 || root.shown && (current || opacity > 0) // the first waits ready: it is opened all day
            enabled: current
            opacity: current ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: page.current ? Look.fade : Look.fade / 2 } }
            x: slide.value
            Spring { id: slide; feel: Look.opening }
            onCurrentChanged: if (current && root.shown && !Look.still) slide.release(28 * Launcher.turned, 0)
            Binding { target: root; property: "pageHigh"; value: page.implicitHeight; when: page.current && page.status === Loader.Ready && page.implicitHeight > 0; restoreMode: Binding.RestoreNone }
          }
        }
      }

      Item { // rides on the lower edge
        id: tabs
        readonly property real one: width / Launcher.pages.length
        y: high.value - Look.foot
        width: parent.width
        height: Look.foot
        Rectangle {
          x: spot.value + (tabs.one - width) / 2
          y: 7
          width: 52; height: 30; radius: 15
          color: Look.on
          Spring { id: spot; to: Launcher.number * tabs.one; feel: Look.hop; reach: tabs.one / 2 }
        }
        Repeater {
          model: Launcher.pages
          AbstractButton {
            id: tab
            required property var modelData
            required property int index
            readonly property bool current: index === Launcher.number
            x: index * tabs.one
            width: tabs.one
            height: tabs.height
            focusPolicy: Qt.NoFocus
            text: modelData.name
            onClicked: Launcher.show(index)
            background: null
            contentItem: Item {
              Sign { x: (tab.width - size) / 2; y: 12; size: 20; name: tab.modelData.id; color: tab.current ? Look.textOn : tab.hovered ? Look.text : Look.quiet }
              Text {
                y: 41
                width: tab.width
                horizontalAlignment: Text.AlignHCenter
                text: tab.text
                color: tab.current || tab.hovered ? Look.text : Look.quiet
                font { family: Look.font; pixelSize: 12 }
              }
            }
          }
        }
        Grip { enabled: root.open }
        WheelHandler { // one page for each swipe sideways
          property bool spent: false
          acceptedDevices: PointerDevice.AllDevices
          orientation: Qt.Horizontal
          onActiveChanged: spent = false
          onWheel: event => {
            if (spent || Math.abs(event.angleDelta.x) < 30) return;
            spent = true;
            Launcher.show(Launcher.number - Math.sign(event.angleDelta.x));
          }
        }
      }
    }

    Connections { target: root; function onOpenChanged() { if (root.open) run.restart(); } }
    Item { // when it opens or a message comes, light runs from the middle along the edge
      id: runner
      property real far: 0
      anchors.fill: parent
      visible: run.running
      NumberAnimation { id: run; target: runner; property: "far"; from: 0; to: 1; duration: Look.still ? 0 : 900; easing.type: Easing.OutCubic }
      Repeater {
        model: [-1, 1]
        Rectangle {
          required property int modelData
          width: 90; height: 2
          y: shape.height - 2
          x: shape.width / 2 - 45 + modelData * runner.far * (shape.width / 2 - 30)
          opacity: 1 - runner.far * runner.far
          gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#00ffffff" }
            GradientStop { position: 0.5; color: "#ffffffff" }
            GradientStop { position: 1; color: "#00ffffff" }
          }
        }
      }
    }
  }

  component Grip: DragHandler {
    target: null
    xAxis.enabled: false
    grabPermissions: PointerHandler.CanTakeOverFromAnything
    property real fast: 0
    onActiveTranslationChanged: if (active) { fast = centroid.velocity.y; root.pull(activeTranslation.y); }
    onActiveChanged: if (!active && root.pulled) root.drop(fast)
    onCanceled: if (root.pulled) root.drop(0) // letting go turns this handler off, which counts as cancelled
  }
}
