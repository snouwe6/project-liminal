import QtQuick
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Wayland

// Hangs from the middle of the upper edge: the time, for a moment what a program says, and the
// launcher when it is opened. The surface keeps its size, only the shape in it grows, and a click
// beside the shape goes to what lies below.
PanelWindow {
  id: root
  readonly property bool open: Launcher.output === screen.name
  readonly property var news: open ? null : News.now
  readonly property real wide: open ? 460 : news ? Math.min(420, said.implicitWidth + 44) : time.implicitWidth + 40
  readonly property real high: open ? panel.implicitHeight + 2 * Look.gap : news ? said.implicitHeight + 22 : 32
  property real shownWide: wide
  property real shownHigh: high
  Behavior on shownWide { NumberAnimation { duration: Look.pace; easing.type: Easing.OutCubic } }
  Behavior on shownHigh { NumberAnimation { duration: Look.pace; easing.type: Easing.OutCubic } }
  readonly property real corner: Math.min(Look.radius, shownHigh / 2)

  anchors.top: true
  implicitWidth: 500
  implicitHeight: 400
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore
  // Below a window that fills the screen, such as a film, until it is asked for.
  WlrLayershell.layer: open ? WlrLayer.Overlay : WlrLayer.Top
  WlrLayershell.namespace: "liminal-notch"
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  mask: Region { item: shape }
  // The upper corners lie above the screen, so the glass comes straight out of its edge.
  BackgroundEffect.blurRegion: Region {
    x: Math.round(shape.x); y: -Look.radius
    width: Math.round(shape.width); height: Math.round(shape.height) + Look.radius
    radius: Math.round(root.corner)
  }

  // A click or a tap beside the open launcher closes it.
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

  Item {
    id: shape
    anchors.horizontalCenter: parent.horizontalCenter
    width: root.shownWide
    height: root.shownHigh
    clip: true // the edge uncovers what is in it

    Rectangle {
      y: -Look.radius
      width: parent.width
      height: parent.height + Look.radius
      radius: root.corner
      color: Look.glass
      border { width: 1; color: Look.rim }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Text {
      id: time
      anchors.centerIn: parent
      visible: !root.open && !root.news
      // The battery only when it is time to look for the charger.
      readonly property UPowerDevice battery: UPower.displayDevice
      readonly property bool low: battery.ready && battery.isLaptopBattery && UPower.onBattery && battery.percentage < 0.2
      text: clock.date.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
          + (low ? qsTr(", battery %1 %").arg(Math.round(battery.percentage * 100)) : "")
      color: Look.text
      font { family: Look.font; pixelSize: 15; weight: Font.Medium }
    }

    Column {
      id: said
      anchors.centerIn: parent
      visible: root.news !== null
      Text {
        width: Math.min(implicitWidth, 376)
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.news?.summary ?? ""
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Look.text
        font { family: Look.font; pixelSize: 15; weight: Font.Medium }
      }
      Text {
        width: Math.min(implicitWidth, 376)
        anchors.horizontalCenter: parent.horizontalCenter
        visible: text !== ""
        text: (root.news?.body ?? "").replace(/\s+/g, " ")
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: Look.quiet
        font { family: Look.font; pixelSize: 13 }
      }
    }

    TapHandler {
      enabled: !root.open
      onTapped: if (root.news) root.news.dismiss(); else Launcher.toggle(root.screen.name)
    }

    FocusScope {
      id: panel
      x: (parent.width - width) / 2
      y: Look.gap
      width: 460 - 2 * Look.gap
      implicitHeight: list.y + list.height
      visible: root.open
      onVisibleChanged: if (visible) field.forceActiveFocus()

      TextField {
        id: field
        width: parent.width
        height: Look.row
        leftPadding: 12
        focus: true
        text: Launcher.query
        onTextEdited: Launcher.query = text
        placeholderText: qsTr("Open")
        placeholderTextColor: Look.quiet
        color: Look.text
        font { family: Look.font; pixelSize: 18 }
        background: null
        Accessible.name: qsTr("Search for a program")
        Keys.onEscapePressed: Launcher.close()
        Keys.onUpPressed: Launcher.move(-1)
        Keys.onDownPressed: Launcher.move(1)
        Keys.onTabPressed: Launcher.move(1)
        Keys.onBacktabPressed: Launcher.move(-1)
        onAccepted: Launcher.start(Launcher.rows[Launcher.chosen])
      }

      Column {
        id: list
        y: field.height
        width: parent.width
        Repeater {
          model: Launcher.rows
          delegate: AbstractButton {
            id: row
            required property var modelData
            required property int index
            width: list.width
            height: Look.row
            focusPolicy: Qt.NoFocus // the keyboard stays in the field
            text: modelData.name
            onClicked: Launcher.start(modelData)
            background: Rectangle {
              radius: Look.radius - Look.gap
              color: Look.chosen
              visible: row.index === Launcher.chosen || row.hovered
            }
            contentItem: Item {
              Image {
                id: picture
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 24; height: 24
                sourceSize: Qt.size(24 * Screen.devicePixelRatio, 24 * Screen.devicePixelRatio)
                source: Quickshell.iconPath(row.modelData.icon, "application-x-executable")
              }
              Text {
                anchors { left: picture.right; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                text: row.text
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Look.text
                font { family: Look.font; pixelSize: 15 }
              }
            }
          }
        }
      }
    }
  }
}
