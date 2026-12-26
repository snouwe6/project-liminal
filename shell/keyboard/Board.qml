pragma ComponentBehavior: Bound
import QtQuick
import ".."

// The keys of the keyboard on the screen. It only says what was tapped: `typed` for a letter,
// `pressed` for a key such as Return. Letters and not key codes, so a label is always what comes.
Column {
  id: root
  property bool extras: true // the row for the terminal, and the key that hides it all
  property color ink: Theme.colors.text
  property int keyHeight: 46
  signal typed(string text, bool ctrl)
  signal pressed(string key, bool ctrl)
  signal hideRequested

  property int shift: 0 // 1 for the next letter, 2 until it is tapped again
  property bool symbols: false
  property bool ctrl: false
  readonly property bool capitals: shift > 0 && !symbols

  readonly property var letters: symbols
      ? shift ? ["~`^|\\{}[]=", "<>€£%*°§•", "äöüßéèñ"] : ["1234567890", "@#$&_-()/", "\"':;!?+"]
      : ["qwertyuiop", "asdfghjkl", "zxcvbnm"]
  readonly property var rows: {
    const row = i => Array.from(letters[i]).map(letter => ({id: letter, letter: letter}));
    return [
      ...(extras ? [[{id: "esc", label: "esc", key: "Escape"}, {id: "tab", label: "tab", key: "Tab"}, {id: "ctrl", label: "ctrl", act: "ctrl"},
                     {id: "left", label: "←", key: "Left"}, {id: "down", label: "↓", key: "Down"}, {id: "up", label: "↑", key: "Up"},
                     {id: "right", label: "→", key: "Right"}, {id: "hide", label: "hide", act: "hide"}]] : []),
      row(0), row(1),
      [{id: "shift", label: symbols ? shift ? "123" : "more" : "⇧", act: "shift", wide: 1.5}, ...row(2), {id: "backspace", label: "⌫", key: "BackSpace", wide: 1.5}],
      [{id: symbols ? "letters" : "symbols", label: symbols ? "abc" : "123", act: "symbols", wide: 1.5}, {id: ",", letter: ","},
       {id: "space", label: "space", letter: " ", wide: 5}, {id: ".", letter: "."}, {id: "enter", label: "⏎", key: "Return", wide: 1.5}]
    ];
  }

  function tap(key) {
    if (key.act === "hide") return hideRequested();
    if (key.act === "ctrl") { ctrl = !ctrl; return; }
    if (key.act === "symbols") { symbols = !symbols; shift = 0; return; }
    if (key.act === "shift") { shift = symbols ? 1 - shift : (shift + 1) % 3; return; }
    if (key.key) pressed(key.key, ctrl);
    else typed(capitals ? key.letter.toUpperCase() : key.letter, ctrl);
    ctrl = false;
    if (shift === 1 && !symbols) shift = 0;
  }
  // Where a key lies in the window, for the tests.
  function placeOf(id) {
    for (const row of children) for (const key of row.children)
      if (key.modelData?.id === id) return key.mapToItem(null, key.width / 2, key.height / 2);
    return Qt.point(-1, -1);
  }

  spacing: 6
  Repeater {
    model: root.rows
    Row {
      id: row
      required property var modelData
      readonly property real one: (root.width - 9 * root.spacing) / 10
      readonly property bool extra: root.extras && modelData[0].id === "esc"
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: root.spacing
      Repeater {
        model: row.modelData
        Rectangle {
          id: key
          required property var modelData
          readonly property bool on: modelData.act === "shift" && root.shift > 0 && !root.symbols || modelData.act === "ctrl" && root.ctrl
          readonly property bool held: finger.active
          width: row.extra ? (root.width - 7 * root.spacing) / 8 : row.one * (modelData.wide ?? 1) + root.spacing * ((modelData.wide ?? 1) - 1)
          height: row.extra ? root.keyHeight * 0.8 : root.keyHeight
          radius: 10
          color: Qt.alpha(root.ink, held ? 0.34 : on ? 0.26 : modelData.letter ? 0.12 : 0.06)
          Accessible.role: Accessible.Button
          Accessible.name: modelData.id
          Accessible.onPressAction: root.tap(modelData)
          Text {
            anchors.centerIn: parent
            text: key.modelData.label ?? (root.capitals ? key.modelData.letter.toUpperCase() : key.modelData.letter)
            textFormat: Text.PlainText
            color: root.ink
            font { family: Theme.fontFamily; weight: Font.Medium; pixelSize: (key.modelData.label?.length ?? 1) > 1 ? 14 : 19; underline: key.modelData.act === "shift" && root.shift === 2 }
          }
          // One for each key: with two thumbs the next key is down before the last is up.
          PointHandler { id: finger; onActiveChanged: if (active) root.tap(key.modelData) }
          Timer { // hold to delete more
            property bool going: false
            running: key.held && !!key.modelData.key
            interval: going ? 50 : 450; repeat: true
            onTriggered: { going = true; root.pressed(key.modelData.key, false); }
            onRunningChanged: if (!running) going = false
          }
        }
      }
    }
  }
}
