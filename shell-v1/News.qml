pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// What programs have to say. With Plasma's panels gone somebody has to take it: until then
// D-Bus holds each message back, and the program that sent it waits.
Singleton {
  id: root
  property bool quiet: false // only what is critical is said, the rest waits in the list
  property var waiting: []
  property var past: [] // the newest first, in memory only
  readonly property Notification now: Launcher.output === "" ? waiting[0] ?? null : null // not while someone types

  function forget(one) { past = past.filter(other => other !== one); }
  NotificationServer {
    bodySupported: true
    onNotification: one => {
      const text = String(one.body).replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim();
      root.past = [{from: one.appName, title: one.summary, text: text, at: new Date()}, ...root.past].slice(0, 30);
      if (root.quiet && one.urgency !== NotificationUrgency.Critical) return;
      one.tracked = true;
      one.closed.connect(() => root.waiting = root.waiting.filter(other => other !== one));
      root.waiting = [...root.waiting.filter(other => other.id !== one.id), one];
    }
  }
  onNowChanged: patience.restart()
  Timer {
    id: patience
    interval: 5000
    onTriggered: if (root.now && root.now.urgency !== NotificationUrgency.Critical) root.now.expire() // that one waits for a hand
  }
}
