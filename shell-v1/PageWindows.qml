import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import org.kde.taskmanager as KDE
import org.kde.pipewire as Pipe

// The open windows as they are now, moving pictures and all. Grey until one is chosen.
Flickable {
  id: root
  readonly property int across: Launcher.across
  readonly property real one: (width - (across - 1) * Look.gap) / across
  readonly property real tall: Math.round((one - 16) * 0.6) + 46
  implicitHeight: Tasks.list.length === 0 ? 96 : Math.min(2, Math.ceil(Tasks.list.length / across)) * (tall + Look.gap) - Look.gap
  contentHeight: Math.ceil(Tasks.list.length / across) * (tall + Look.gap) - Look.gap
  interactive: contentHeight > height
  clip: interactive
  boundsBehavior: Flickable.DragOverBounds
  contentY: { // the chosen one is in sight
    const row = Math.floor(Launcher.chosen / across) * (tall + Look.gap);
    return Math.max(0, Math.min(contentHeight - height, row - (tall + Look.gap)));
  }

  Text {
    visible: Tasks.list.length === 0
    width: root.width; height: 96
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    text: qsTr("No window is open")
    color: Look.quiet
    font { family: Look.font; pixelSize: 15 }
  }
  Rectangle {
    visible: Tasks.list.length > 0
    x: alongX.value; y: alongY.value
    width: root.one; height: root.tall
    radius: Look.inner + 4
    color: Look.chosen
    Spring { id: alongX; to: Launcher.chosen % root.across * (root.one + Look.gap); feel: Look.hop; reach: root.one / 3 }
    Spring { id: alongY; to: Math.floor(Launcher.chosen / root.across) * (root.tall + Look.gap); feel: Look.hop; reach: root.tall / 3 }
  }
  Repeater {
    model: ScriptModel { values: Tasks.list; objectProp: "id" } // a changed title keeps its picture
    delegate: Item {
      id: card
      required property var modelData
      required property int index
      readonly property bool chosen: index === Launcher.chosen
      x: index % root.across * (root.one + Look.gap)
      y: Math.floor(index / root.across) * (root.tall + Look.gap)
      width: root.one; height: root.tall
      Accessible.role: Accessible.Button
      Accessible.name: modelData.name + ", " + modelData.title

      ClippingRectangle {
        id: glass
        x: 8; y: 8
        width: parent.width - 16
        height: parent.height - 46
        radius: Look.inner - 4
        color: Look.off
        layer.enabled: colour.value < 0.99
        layer.effect: MultiEffect { saturation: colour.value - 1 }
        Spring { id: colour; to: card.chosen ? 1 : 0; near: 0.01 }
        Image {
          anchors.centerIn: parent
          visible: !picture.ready
          width: 40; height: 40
          sourceSize: Qt.size(40 * Screen.devicePixelRatio, 40 * Screen.devicePixelRatio)
          source: Quickshell.iconPath(card.modelData.icon, "application-x-executable")
        }
        // The row makes neighbours see-through, and so are their pictures: on black they stay dark.
        Rectangle { anchors.fill: parent; color: "black"; visible: picture.ready }
        KDE.ScreencastingRequest { id: cast; uuid: card.modelData.hidden ? "" : card.modelData.id }
        Pipe.PipeWireSourceItem {
          id: picture
          anchors.fill: parent
          nodeId: cast.nodeId
          visible: nodeId > 0
          // Shrunk in steps: straight from a whole window to this size, small words turn into grain.
          layer.enabled: ready
          layer.mipmap: true
          layer.smooth: true
          layer.textureSize: streamSize
          onReadyChanged: Tasks.live += ready ? 1 : -1
          Component.onDestruction: if (ready) Tasks.live--
        }
      }
      Text {
        anchors { left: parent.left; leftMargin: 12; right: end.left; rightMargin: 4; verticalCenter: end.verticalCenter }
        text: card.modelData.name
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: card.chosen ? Look.text : Look.quiet
        font { family: Look.font; pixelSize: 14 }
      }
      HoverHandler { onHoveredChanged: if (hovered) Launcher.chosen = card.index }
      TapHandler { onTapped: Launcher.start({window: true, id: card.modelData.id}) }
      TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: Tasks.end(card.modelData.id) }
      Press {
        id: end
        anchors { right: parent.right; rightMargin: 4; bottom: parent.bottom; bottomMargin: 2 }
        named: false
        size: 34
        sign: "close"
        text: qsTr("Close %1").arg(card.modelData.name)
        onClicked: Tasks.end(card.modelData.id)
      }
    }
  }
}
