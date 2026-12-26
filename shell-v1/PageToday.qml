import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets

// What plays, and the month.
Column {
  id: root
  readonly property var player: Mpris.players.values.find(one => one.isPlaying) ?? Mpris.players.values[0] ?? null
  property int months: 0 // how far from this month
  readonly property date first: new Date(clock.date.getFullYear(), clock.date.getMonth() + months, 1)
  readonly property int lead: (first.getDay() - Qt.locale().firstDayOfWeek + 7) % 7
  readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
  spacing: 14
  SystemClock { id: clock; precision: SystemClock.Minutes }

  Item {
    visible: root.player !== null
    width: parent.width
    height: 72
    ClippingRectangle {
      id: cover
      x: 8
      anchors.verticalCenter: parent.verticalCenter
      width: 60; height: 60
      radius: Look.inner - 2
      color: Look.off
      Image { anchors.fill: parent; source: root.player?.trackArtUrl ?? ""; asynchronous: true; sourceSize: Qt.size(120, 120); fillMode: Image.PreserveAspectCrop }
    }
    Column {
      anchors { left: cover.right; leftMargin: 14; right: keys.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
      spacing: 4
      Text { width: parent.width; text: root.player?.trackTitle || root.player?.identity || ""; textFormat: Text.PlainText; elide: Text.ElideRight; color: Look.text; font { family: Look.font; pixelSize: 15; weight: Font.Medium } }
      Text { width: parent.width; text: root.player?.trackArtist ?? ""; textFormat: Text.PlainText; elide: Text.ElideRight; color: Look.quiet; font { family: Look.font; pixelSize: 13 } }
      Lights { width: parent.width; height: 6; count: 40; live: false; name: qsTr("How far the song is"); value: root.player && root.player.length > 0 ? root.player.position / root.player.length : 0 }
    }
    Row {
      id: keys
      anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
      Press { named: false; size: 44; sign: "earlier"; text: qsTr("Previous song"); enabled: root.player?.canGoPrevious ?? false; onClicked: root.player.previous() }
      Press { named: false; size: 44; on: true; sign: root.player?.isPlaying ? "pause" : "play"; text: root.player?.isPlaying ? qsTr("Pause") : qsTr("Play"); onClicked: root.player.togglePlaying() }
      Press { named: false; size: 44; sign: "later"; text: qsTr("Next song"); enabled: root.player?.canGoNext ?? false; onClicked: root.player.next() }
    }
    Timer { running: root.player?.isPlaying ?? false; interval: 1000; repeat: true; onTriggered: root.player.positionChanged() }
  }

  Item {
    width: parent.width
    height: 40
    Text {
      x: 14
      anchors.verticalCenter: parent.verticalCenter
      text: Qt.locale().standaloneMonthName(root.first.getMonth()) + " " + root.first.getFullYear()
      color: Look.text
      font { family: Look.font; pixelSize: 17; weight: Font.Medium }
    }
    Row {
      anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
      spacing: 4
      Press { named: false; size: 38; sign: "back"; text: qsTr("Month before"); onClicked: root.months-- }
      Press { named: false; size: 38; sign: "next"; text: qsTr("Month after"); onClicked: root.months++ }
    }
  }
  Grid {
    id: month
    readonly property real one: width / 7
    width: parent.width
    columns: 7
    Repeater {
      model: 7
      Text {
        required property int index
        width: month.one; height: 24
        horizontalAlignment: Text.AlignHCenter
        text: Qt.locale().standaloneDayName((Qt.locale().firstDayOfWeek + index) % 7, Locale.NarrowFormat)
        color: Look.quiet
        font { family: Look.font; pixelSize: 13 }
      }
    }
    Repeater {
      model: Math.ceil((root.lead + root.days) / 7) * 7
      Item {
        id: day
        required property int index
        readonly property int number: index - root.lead + 1
        readonly property bool today: root.months === 0 && number === clock.date.getDate()
        width: month.one; height: 32
        Rectangle { anchors.centerIn: parent; width: 32; height: 32; radius: 16; visible: day.today; color: Look.on }
        Text {
          anchors.centerIn: parent
          visible: day.number > 0 && day.number <= root.days
          text: day.number
          color: day.today ? Look.textOn : Look.text
          font { family: Look.font; pixelSize: 14; weight: day.today ? Font.DemiBold : Font.Normal }
        }
      }
    }
  }
}
