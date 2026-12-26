import QtQuick
import Quickshell
import Quickshell.Io

// Liminal's desktop on KWin: the picture and the notch, once for each screen. What only a compositor
// can tell or do is asked for in Launcher.qml and usr/lib/liminal/launcher, nowhere else.
ShellRoot {
  Variants {
    model: Quickshell.screens
    delegate: Scope {
      id: here
      required property ShellScreen modelData
      Wallpaper { screen: here.modelData }
      Notch { screen: here.modelData }
    }
  }

  IpcHandler {
    target: "launcher"
    function toggle(output: string): void { Launcher.toggle(output); }
  }
  IpcHandler {
    target: "shell"
    function state(): string {
      return JSON.stringify({launcher: Launcher.output !== "", rows: Launcher.rows.map(row => row.name),
                             chosen: Launcher.chosen, says: News.now ? News.now.summary : ""});
    }
  }
}
