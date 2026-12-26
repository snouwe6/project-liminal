import QtQuick
import Quickshell

// What came in, the newest first.
Item {
  id: root
  implicitHeight: News.past.length === 0 ? 96 : Math.min(300, list.contentHeight) + 48

  Text {
    visible: News.past.length === 0
    anchors.centerIn: parent
    text: qsTr("Nothing new")
    color: Look.quiet
    font { family: Look.font; pixelSize: 15 }
  }
  ListView {
    id: list
    width: parent.width
    height: Math.min(300, contentHeight)
    interactive: contentHeight > height
    clip: interactive
    model: ScriptModel { values: News.past }
    delegate: Item {
      id: one
      required property var modelData
      width: list.width
      height: 60
      Column {
        anchors { left: parent.left; leftMargin: 14; right: when.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 3
        Text { width: parent.width; text: one.modelData.title; textFormat: Text.PlainText; elide: Text.ElideRight; color: Look.text; font { family: Look.font; pixelSize: 15; weight: Font.Medium } }
        Text { width: parent.width; visible: text !== ""; text: one.modelData.text; textFormat: Text.PlainText; elide: Text.ElideRight; color: Look.quiet; font { family: Look.font; pixelSize: 13 } }
      }
      Text {
        id: when
        anchors { right: away.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        text: one.modelData.at.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
        color: Look.quiet
        font { family: Look.font; pixelSize: 13 }
      }
      Press {
        id: away
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        named: false; size: 36; sign: "close"
        text: qsTr("Remove %1").arg(one.modelData.title)
        onClicked: News.forget(one.modelData)
      }
    }
  }
  TapHandler { enabled: clear.visible; onTapped: at => { if (clear.contains(clear.mapFromItem(root, at.position))) News.past = []; } }
  Text {
    id: clear
    visible: News.past.length > 0
    anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
    height: 40
    padding: 10
    verticalAlignment: Text.AlignVCenter
    text: qsTr("Clear all")
    color: Look.text
    Accessible.role: Accessible.Button
    font { family: Look.font; pixelSize: 14 }
  }
}
