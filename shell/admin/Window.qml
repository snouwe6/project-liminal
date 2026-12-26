import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Polkit
import Quickshell.Wayland
import ".."
import "message.js" as Message

// Asks for the password when a program wants to do something as administrator. It says what, in
// the program's own words; Escape is no. A click beside it does nothing: a "no" should be meant.
PanelWindow {
  id: root
  readonly property var flow: agent.flow
  readonly property bool waiting: flow?.isResponseRequired ?? false
  readonly property var asks: Message.explain(flow?.message)
  property bool again: false // the last answer was wrong

  function answer() {
    if (!waiting || !editor.text) return;
    again = false;
    flow.submit(editor.text);
    editor.text = "";
  }
  function refuse() { editor.text = ""; flow?.cancelAuthenticationRequest(); }

  PolkitAgent {
    id: agent
    onAuthenticationRequestStarted: {
      root.again = false;
      editor.text = "";
      // The first name on the list need not be who sits here.
      const me = flow.identities.find(who => !who.isGroup && who.string === Quickshell.env("USER"));
      if (me && flow.selectedIdentity !== me) flow.selectedIdentity = me;
      editor.forceActiveFocus();
    }
  }
  Connections {
    target: root.flow
    function onAuthenticationFailed() { root.again = true; editor.forceActiveFocus(); }
  }
  IpcHandler {
    target: "admin"
    function state(): string {
      return JSON.stringify({ready: agent.isRegistered, open: root.visible, title: root.asks.title, command: root.asks.command, again: root.again});
    }
  }

  screen: Quickshell.screens.find(one => one.name === Compositor.focusedOutputName) ?? Quickshell.screens[0]
  visible: agent.isActive
  color: "transparent"
  anchors { left: true; right: true; top: true; bottom: true }
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "liminal-admin"
  WlrLayershell.exclusionMode: ExclusionMode.Ignore
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

  readonly property Item glassBehind: behind.picture
  ScreenBehind { id: behind; window: root; active: root.visible }

  Rectangle { anchors.fill: parent; color: "black"; opacity: 0.35 }
  MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

  Item {
    anchors.centerIn: parent
    width: Math.min(460, parent.width - 48); height: words.height + 60
    Glass { anchors.fill: parent; radius: 28; hold: PanelStyle.glassHold }
    Column {
      id: words
      x: 30; y: 30; width: parent.width - 60; spacing: 14
      Text {
        width: parent.width; wrapMode: Text.Wrap
        text: root.asks.title; textFormat: Text.PlainText
        color: Theme.colors.text
        font { family: Theme.titleFontFamily; pixelSize: 26; letterSpacing: -0.4 }
      }
      Text {
        width: parent.width; visible: text !== ""
        wrapMode: Text.WrapAnywhere; maximumLineCount: 4; elide: Text.ElideRight
        text: root.asks.command; textFormat: Text.PlainText
        color: Theme.colors.text; opacity: 0.8
        font { family: "JetBrains Mono"; pixelSize: 13 }
      }
      Rectangle {
        width: parent.width; height: 48; radius: 12
        color: PanelStyle.drawerFill
        border { width: root.again ? 1 : 0; color: "#ffb4ab" }
        TextInput {
          id: editor
          anchors { fill: parent; leftMargin: 16; rightMargin: 16 }
          verticalAlignment: TextInput.AlignVCenter
          focus: true; clip: true
          echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
          color: Theme.colors.text; selectionColor: PanelStyle.accentText
          font { family: Theme.fontFamily; pixelSize: 17 }
          Accessible.name: hint.text
          onTextChanged: if (text) root.again = false
          Keys.onEscapePressed: root.refuse()
          onAccepted: root.answer()
          Text {
            id: hint
            anchors.verticalCenter: parent.verticalCenter
            visible: !editor.text
            text: root.again ? "That was not it. Once more" : root.waiting ? "Password of " + Quickshell.env("USER") : "One moment"
            color: root.again ? "#ffb4ab" : Theme.colors.text; opacity: root.again ? 1 : 0.6
            font: editor.font
          }
        }
      }
      Row {
        anchors.right: parent.right; spacing: 8
        ActionButton { text: "No"; onClicked: root.refuse() }
        ActionButton { text: "Allow"; interactive: root.waiting && editor.text !== ""; onClicked: root.answer() }
      }
    }
  }
}
