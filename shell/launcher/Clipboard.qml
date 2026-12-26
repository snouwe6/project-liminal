pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The last fifty texts that were copied, newest first. Kept in memory only: they are gone with the shell.
Singleton {
  id: root
  property var texts: []

  function copy(text) { writer.text = text; writer.running = true; }

  Process {
    id: watcher
    // The kernel ends it with the shell. A program can stall while it hands over a copy, hence the limit.
    command: ["setpriv", "--pdeathsig", "TERM", "wl-paste", "--type", "text", "--watch",
              "timeout", "2", "python3", Quickshell.shellDir + "/launcher/copied.py"]
    running: true
    stdout: SplitParser {
      onRead: line => { const text = JSON.parse(line); root.texts = [text, ...root.texts.filter(old => old !== text)].slice(0, 50); }
    }
    onExited: again.start()
  }
  Timer { id: again; interval: 2000; onTriggered: watcher.running = true }

  // By stdin: what stands in a command line can be read by every program.
  Process {
    id: writer
    property string text
    command: ["wl-copy", "--type", "text/plain;charset=utf-8"]
    onStarted: { write(text); stdinEnabled = false; }
    onExited: { text = ""; stdinEnabled = true; }
    stdinEnabled: true
  }
}
