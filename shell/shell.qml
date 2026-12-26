//@ pragma Env QSG_RENDER_LOOP = threaded
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "battery" as Battery
import "calendar" as Calendar
import "settings" as Settings
import "settings/appearance" as Appearance
import "settings/system" as System
import "notifications" as Notifications
import "notch" as Notch
import "keyboard" as Keyboard
import "launcher" as Launcher
import "admin" as Admin
import Liminal.Wallpaper as Wallpaper
import Liminal.System

ShellRoot {
  id: root
  property bool expanded: true

  Shortcuts {}
  Admin.Window {}

  Logind {
    id: logind
    sleepInhibited: true
    onPreparingForSleepChanged: {
      if (preparingForSleep)
        sleepLock.running = true;
      else
        sleepInhibited = true;
    }
    onLockRequested: Quickshell.execDetached(["python3", Quickshell.shellDir + "/settings/session.py", "lock"])
  }

  Variants {
    readonly property var commands: ({
      lock: ["python3", Quickshell.shellDir + "/settings/session.py", "lock"],
      sleep: ["python3", Quickshell.shellDir + "/settings/session.py", "suspend"]
    })
    model: Object.keys(commands).filter(key => System.Idle.current[key] > 0)
        .map(key => ({timeout: System.Idle.current[key], command: commands[key]}))
    delegate: IdleMonitor {
      required property var modelData
      timeout: modelData.timeout
      onIsIdleChanged: if (isIdle) Quickshell.execDetached(modelData.command)
    }
  }

  IdleFade {}

  Process {
    id: sleepLock
    command: ["sh", "-c", "python3 \"$0\" lock; for _ in $(seq 40); do qs -p /usr/share/liminal/shell/lock.qml ipc call lockscreen isSecure 2>/dev/null | grep -qx true && exit; sleep 0.1; done", Quickshell.shellDir + "/settings/session.py"]
    onExited: if (logind.preparingForSleep) logind.sleepInhibited = false
  }

  IpcHandler {
    target: "sidebar"
    function toggle() { root.expanded = !root.expanded; }
  }

  IpcHandler {
    target: "glass"
    function choose(kind: string): void { Theme.chooseGlass(kind); }
    function state(): string { return Theme.glass; }
  }

  IpcHandler {
    target: "awake"
    function toggle(): void { System.Idle.awake = !System.Idle.awake; }
    function choose(on: bool): void { System.Idle.awake = on; }
    function state(): bool { return System.Idle.awake; }
  }

  signal panelRequested(string name)
  IpcHandler {
    target: "panel"
    function toggle(name: string) {
      if (["wifi", "audio", "bluetooth", "notifications", "calendar", "battery"].includes(name)) root.panelRequested(name);
    }
    function hidden(): string { const at = sidebars.instances[0].hiddenAt(); return Math.round(at.x) + " " + Math.round(at.y); }
    function state(): string { return sidebars.instances.map(here => here.showing).find(name => name) ?? ""; }
  }

  property var notches: []
  IpcHandler {
    target: "notch"
    function say(text: string, detail: string): void {
      const share = /^(\d{1,3})%$/.exec(detail);
      Notch.State.say({text: text, detail: detail, level: share ? Number(share[1]) / 100 : -1});
    }
    function toggle(): void { Notch.State.toggle(""); }
    function look(name: string): void { Notch.State.choose(name); }
    function state(): string {
      const here = root.notches.find(n => n.grown) ?? root.notches[0];
      return JSON.stringify({look: Notch.State.look, text: Notch.State.now?.text ?? "", detail: Notch.State.now?.detail ?? "", level: Notch.State.now?.level ?? -1,
                             open: Notch.State.opened !== "", next: here?.placeOfNext(),
                             width: here?.shapeWidth ?? 0, height: here?.shapeHeight ?? 0});
    }
  }

  property var keyboards: []
  IpcHandler {
    target: "keyboard"
    function toggle(): void { Keyboard.State.toggle(); }
    function state(): bool { return Keyboard.State.opened !== ""; }
    function place(key: string): string {
      const here = root.keyboards.find(k => k.open), at = here?.keys.placeOf(key);
      return here ? Math.round(at.x) + " " + Math.round(at.y + here.glassCorner.y) : "-1 -1";
    }
  }

  property var launchers: []
  IpcHandler {
    target: "launcher"
    function toggle(text: string): void { Launcher.State.toggle(text); }
    function copies(): void { Launcher.State.toggleCopies(); }
    function state(): string {
      const here = root.launchers.find(l => l.open) ?? root.launchers[0];
      return JSON.stringify({open: Launcher.State.opened !== "", chosen: Launcher.State.chosen, height: here?.paneHeight ?? 0, rowHeight: here?.rowHeight ?? 0,
                             rows: Launcher.State.rows.map(row => ({kind: row.kind, title: Launcher.State.sure && row.ask ? "Press Enter again to " + row.ask : row.title, hint: row.hint}))});
    }
  }
  Connections {
    target: Compositor
    function onLauncherRequested(outputName) { Launcher.State.open("", outputName); }
  }

  IpcHandler {
    target: "settings"
    function toggle() { Settings.State.toggle(); }
    function open(page: string) {
      if (page && Settings.State.pages.indexOf(page) < 0) return;
      Settings.State.open("", page);
    }
    function close() { Settings.State.close(); }
  }

  Variants {
    model: Quickshell.screens
    delegate: Scope {
      required property var modelData
      Wallpaper.Window {
        screen: modelData
        custom: Appearance.State.wallpaperMode === "custom"
        dimmed: Theme.translucent
        imageSource: Appearance.State.wallpaperUrl
      }
      Settings.Window { menuScreen: modelData }
      Launcher.Window {
        id: launcher
        screen: modelData; output: modelData.name
        Component.onCompleted: root.launchers = root.launchers.concat(launcher)
        Component.onDestruction: root.launchers = root.launchers.filter(l => l !== launcher)
      }
      Keyboard.Window {
        id: keyboard
        screen: modelData
        Component.onCompleted: root.keyboards = root.keyboards.concat(keyboard)
        Component.onDestruction: root.keyboards = root.keyboards.filter(k => k !== keyboard)
      }
      Notch.Window {
        id: notch
        screen: modelData
        Component.onCompleted: root.notches = root.notches.concat(notch)
        Component.onDestruction: root.notches = root.notches.filter(n => n !== notch)
      }
    }
  }

  Variants {
    id: sidebars
    model: Quickshell.screens.filter(screen => Displays.hasSidebar(screen.name))
    delegate: Scope {
      required property var modelData
      readonly property string showing: sidebar.showing
      function hiddenAt() { return sidebar.hiddenAt(); }
      Sidebar {
        id: sidebar
        screen: modelData
        expanded: root.expanded
        onToggleRequested: root.expanded = !root.expanded
      }
      Connections {
        target: root
        function onPanelRequested(name) {
          const here = Displays.sidebarFor(Compositor.focusedOutputName);
          if (!here || here === modelData.name) sidebar.toggle(name);
        }
      }
      Notifications.ToastWindow { id: toast; bar: sidebar }
      Notifications.CenterWindow { bar: sidebar }
      Calendar.Window { bar: sidebar }
      Battery.Window { bar: sidebar }
      PanelDismissWindow { bar: sidebar }
    }
  }
}
