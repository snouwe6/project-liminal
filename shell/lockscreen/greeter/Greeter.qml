pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Wayland
import "../frontend" as Frontend

// The lock screen's face, asking greetd instead of the desktop: who signs in here gets a desktop.
// It is a real lock, so that no shortcut can start anything before somebody has signed in.
// Started by /usr/lib/liminal/sign-in; tested with tests/sign-in-look.sh.
ShellRoot {
  id: root
  property var people: [] // {name, realName}
  property int chosen: 0
  readonly property var person: people[chosen] ?? null
  property string secret: "" // from Enter until greetd has asked for it

  function choose(step) {
    if (!ui.acceptingInput || people.length < 2) return;
    chosen = (chosen + step + people.length) % people.length;
    ui.resetInput();
  }
  function refuse() { secret = ""; ui.authenticationFailed(); }

  Process {
    running: true
    command: ["getent", "passwd"]
    stdout: StdioCollector {
      // People have numbers from 1000 on; what is above 60000 belongs to the system again.
      onStreamFinished: root.people = text.trim().split("\n").map(line => line.split(":"))
        .filter(one => one[2] >= 1000 && one[2] < 60000 && !/(nologin|false)$/.test(one[6]))
        .map(one => ({name: one[0], realName: one[4].split(",")[0] || one[0]}))
    }
  }

  Frontend.Controller {
    id: ui
    inputBlocked: !root.person
    powerBackend: QtObject {
      function shutdown() { Quickshell.execDetached(["systemctl", "poweroff"]); }
      function reboot() { Quickshell.execDetached(["systemctl", "reboot"]); }
    }
    onInputBlockedChanged: if (!inputBlocked) refocusRequested()
    onSubmitRequested: credential => {
      root.secret = credential;
      Greetd.createSession(root.person.name);
    }
    onSuccessAnimationFinished: { exitTransition.animationPaused = false; exitTransition.start(); }
    onFinished: Greetd.launch(["start-umbriel"], [], false)
  }
  Connections {
    target: Greetd
    function onAuthMessage(message, error, responseRequired, echoResponse) {
      if (!responseRequired) return;
      // It asks for one password. Anything after that has no field here.
      if (!root.secret) { Greetd.cancelSession(); root.refuse(); return; }
      Greetd.respond(root.secret);
      root.secret = "";
    }
    // First out of the lock, then the end: ending while locked is an error to Umbriel, and to
    // /usr/lib/liminal/sign-in that looks like a screen that broke.
    function onLaunched() { lock.locked = false; Qt.callLater(Qt.quit); }
    function onReadyToLaunch() { ui.authenticationSucceeded(); }
    function onAuthFailure(message) { root.refuse(); }
    function onError(error) { console.warn("greetd:", error); root.refuse(); }
  }

  WlSessionLock {
    id: lock
    locked: true
    onSecureChanged: if (secure) Quickshell.execDetached(["touch", Quickshell.env("XDG_RUNTIME_DIR") + "/sign-in-shown"])
    WlSessionLockSurface {
      color: "#0b0d0e"
      Frontend.DesktopCover {
        anchors.fill: parent
        visible: ui.exitTransition.started
        open: ui.exitTransition.open
        background: face.background; door: face.doorway
      }
      Frontend.Screen {
        id: face
        Component.onCompleted: root.face = face
        anchors.fill: parent
        aside: ui.exitTransition.started
        controller: ui
        displayName: root.person?.realName ?? ""
        multipleUsers: root.people.length > 1
        onUserStepRequested: direction => root.choose(direction)
      }
    }
  }
  property var face: null
  IpcHandler {
    target: "sign-in"
    function place(key: string): string { const at = root.face.placeOf(key); return Math.round(at.x) + " " + Math.round(at.y); }
    function state(): string {
      return JSON.stringify({shown: lock.secure, ready: ui.acceptingInput, name: root.person?.realName ?? "", people: root.people.length});
    }
  }
}
