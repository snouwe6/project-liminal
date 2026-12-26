pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// What programs have to say. With Plasma's panels gone somebody has to take it: until then
// D-Bus holds each message back, and the program that sent it waits.
Singleton {
  id: root
  property var waiting: []
  readonly property Notification now: Launcher.output === "" ? waiting[0] ?? null : null // not while someone types

  NotificationServer {
    bodySupported: true
    onNotification: one => {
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
