import QtQuick
import Liminal.System
import "../.." as Shell
import "../../keyboard" as Keyboard

// The lock and sign-in screen: an arched door of glass on the lower edge of the screen, with
// the time in it. Typing lights marks on its threshold; the right word opens it.
Item {
  id: root
  required property var controller // a Knock
  property bool aside: false // the door is opening: DesktopCover draws the wall and the hole in it
  property var inputTarget: null
  property string revealText: ""
  property bool showPassword: false
  property bool interactive: true
  property bool powerInteractive: interactive
  property string displayName: ""
  property bool multipleUsers: false
  property bool hour24: false
  property date now: new Date()
  readonly property Item background: backdrop
  readonly property real unit: Math.max(0.6, Math.min(height / 900, width / 900))
  readonly property rect doorway: Qt.rect(door.x, door.y, door.width, door.height)

  // Keys for fingers. The door steps up for them, and down again to open where it stood.
  property bool keysWanted: false
  readonly property bool keysShown: keysWanted && !aside && (controller.phase === "open" || controller.phase === "wrong")
  readonly property alias keys: keys
  signal typed(string text)
  signal eraseRequested
  signal submitRequested
  signal shutdownRequested
  signal restartRequested
  signal userStepRequested(int direction)

  onInteractiveChanged: if (!interactive) showPassword = false
  function refocusInput() { if (inputTarget) inputTarget.forceActiveFocus(); }

  Timer { interval: 1000; repeat: true; running: true; onTriggered: root.now = new Date() }
  Backdrop { id: backdrop; anchors.fill: parent }
  MouseArea { anchors.fill: parent; enabled: root.interactive; hoverEnabled: true; onEntered: root.refocusInput(); onClicked: { corner.expanded = false; root.refocusInput(); } }

  component Words: Text {
    anchors.horizontalCenter: parent.horizontalCenter
    color: "white"; renderType: Text.CurveRendering
    font { family: "Onest"; pixelSize: 15 * root.unit }
  }

  Item {
    id: door
    width: 300 * root.unit
    height: 640 * root.unit + width / 2 // it stands: the lower corners are below the screen
    x: (root.width - width) / 2 + rattle.value
    y: root.height - 640 * root.unit - lift.value

    Shell.Spring { id: lift; damping: 1; to: root.keysShown ? keyPane.height + 10 * root.unit : 0 }

    Shell.Spring { id: rattle; damping: 0.22; stiffness: 1500; near: 0.3 }
    Connections {
      target: root.controller
      function onPhaseChanged() { if (root.controller.phase === "wrong") rattle.release(520 * root.unit); }
    }

    Pane {
      anchors.fill: parent
      behind: backdrop; place: Qt.point(door.x, door.y)
      radius: width / 2; rim: 20 * root.unit; bend: 34 * root.unit; hold: 0.34
      visible: !root.aside
    }
    Rectangle { // small words stand here, on whatever picture
      y: 330 * root.unit; width: parent.width; height: 310 * root.unit; visible: !root.aside
      gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: 0.45; color: "#70000000" } GradientStop { position: 1; color: "#8c000000" } }
    }
    Item {
      anchors { top: parent.top; left: parent.left; right: parent.right }
      height: 640 * root.unit
      opacity: root.controller.phase === "right" ? 0 : 1
      Behavior on opacity { NumberAnimation { duration: 80 } }

      Column { // the largest thing here
        anchors.horizontalCenter: parent.horizontalCenter
        y: 56 * root.unit
        spacing: -86 * root.unit
        Repeater {
          model: [root.hour24 ? Qt.formatTime(root.now, "HH") : String((root.now.getHours() + 11) % 12 + 1), Qt.formatTime(root.now, "mm")]
          Words { required property string modelData; text: modelData; font { family: "Source Serif 4 Display"; pixelSize: 158 * root.unit } }
        }
      }
      Words { y: 400 * root.unit; text: Qt.formatDate(root.now, "dddd, d MMMM"); font.pixelSize: 16 * root.unit; opacity: 0.85 }

      Item { // who
        width: parent.width; height: 44 * root.unit; y: 474 * root.unit
        Words { id: who; anchors.verticalCenter: parent.verticalCenter; text: root.displayName; width: Math.min(implicitWidth, 190 * root.unit); elide: Text.ElideRight; font { family: "Source Serif 4 Display"; pixelSize: 24 * root.unit } }
        Repeater {
          model: root.multipleUsers ? [-1, 1] : []
          Item {
            required property int modelData
            width: 44 * root.unit; height: width
            x: modelData < 0 ? 6 * root.unit : parent.width - width - 6 * root.unit
            Words { anchors.centerIn: parent; anchors.horizontalCenter: undefined; text: parent.modelData < 0 ? "‹" : "›"; font.pixelSize: 26 * root.unit }
            MouseArea { anchors.fill: parent; enabled: root.interactive; cursorShape: Qt.PointingHandCursor; onClicked: root.userStepRequested(parent.modelData) }
          }
        }
      }

      Marks {
        id: marks
        anchors.horizontalCenter: parent.horizontalCenter
        y: 540 * root.unit; width: 176 * root.unit
        unit: root.unit; knock: root.controller
        opacity: root.showPassword ? 0 : 1
      }
      Words { // the word itself, for who asks to see it
        visible: root.showPassword
        anchors.bottom: marks.bottom; anchors.bottomMargin: 6 * root.unit
        width: 176 * root.unit; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideLeft
        text: root.revealText; font.pixelSize: 17 * root.unit
      }
      Item {
        readonly property bool useful: root.controller.length > 0 && root.interactive
        anchors.verticalCenter: marks.verticalCenter; x: marks.x + marks.width + 4 * root.unit
        width: 44 * root.unit; height: width
        opacity: useful ? eye.containsMouse ? 1 : 0.7 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }
        Image { anchors.centerIn: parent; width: 18 * root.unit; height: width; sourceSize: Qt.size(54, 54); source: Qt.resolvedUrl("../../assets/" + (root.showPassword ? "eye-open" : "eye-closed") + ".svg") }
        MouseArea { id: eye; anchors.fill: parent; enabled: parent.useful; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.refocusInput(); root.showPassword = !root.showPassword; } }
      }
      Words { // only what is true and useful now
        y: 582 * root.unit; opacity: 0.85; font.pixelSize: 14 * root.unit
        text: root.controller.phase === "wrong" ? "Wrong password"
          : CapsLock.active ? "Caps Lock is on"
          : root.controller.phase === "asking" ? ""
          : root.controller.length > 0 ? "Enter opens"
          : root.controller.fingerprintAvailable ? "Password or finger" : "Type your password"
        MouseArea { anchors.fill: parent; anchors.margins: -14 * root.unit; enabled: root.interactive && root.controller.length > 0; onClicked: root.submitRequested() }
      }
    }
  }

  Words {
    anchors { horizontalCenter: undefined; left: parent.left; bottom: parent.bottom; margins: 24 * root.unit }
    visible: Battery.present && Battery.percentage <= 20 && !root.aside
    text: "Battery at " + Battery.percentage + "%"
    style: Text.Raised; styleColor: "#80000000"
  }
  Pane {
    id: keyPane
    anchors.horizontalCenter: parent.horizontalCenter
    y: root.height - lift.value
    width: Math.min(760 * root.unit, root.width - 20); height: keys.height + 20
    visible: lift.value > 1
    behind: backdrop; place: Qt.point(x, y)
    radius: 20; hold: Shell.PanelStyle.glassHold
    MouseArea { anchors.fill: parent } // between two keys is not beside them
    Keyboard.Board {
      id: keys
      x: 10; y: 10; width: parent.width - 20
      extras: false; ink: "white"; keyHeight: Math.max(44, 48 * root.unit)
      enabled: root.keysShown
      onTyped: text => root.typed(text)
      onPressed: key => { if (key === "BackSpace") root.eraseRequested(); else root.submitRequested(); }
    }
  }
  Pane {
    id: keysButton
    anchors { right: corner.left; bottom: corner.bottom; rightMargin: 8 * root.unit }
    width: 44 * root.unit; height: width; radius: height / 2
    behind: backdrop; place: Qt.point(x, y)
    visible: !root.aside
    Image { anchors.centerIn: parent; width: 20 * root.unit; height: width; sourceSize: Qt.size(60, 60); source: Qt.resolvedUrl("../../assets/keyboard.svg"); opacity: root.keysWanted ? 1 : 0.8 }
    MouseArea {
      anchors.fill: parent; enabled: root.interactive; cursorShape: Qt.PointingHandCursor
      Accessible.role: Accessible.Button; Accessible.name: "Keyboard on the screen"
      onClicked: { root.keysWanted = !root.keysWanted; root.refocusInput(); }
    }
  }
  // Where a finger has to go, for the tests.
  function placeOf(key) { return key === "keyboard" ? keysButton.mapToItem(null, keysButton.width / 2, keysButton.height / 2) : keys.placeOf(key); }

  Corner {
    id: corner
    anchors { right: parent.right; bottom: parent.bottom; margins: 20 * root.unit }
    unit: root.unit; behind: backdrop; place: Qt.point(x, y)
    enabled: root.powerInteractive; visible: !root.aside
    onShutdownRequested: root.shutdownRequested()
    onRestartRequested: root.restartRequested()
  }
}
