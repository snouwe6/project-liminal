import QtQuick
import ".." as Settings
import "../.." as Shell
import "../../updates" as Updates

Settings.Modal {
  id: root
  objectName: "updatesPanel"
  title: "Updates"; closeLabel: "Back to System"; bodyTop: 92
  contentHeight: fields.height + 30
  onBackRequested: Settings.State.back()
  Keys.onEscapePressed: Settings.State.back()

  component Words: Text {
    width: parent.width; wrapMode: Text.Wrap
    color: Shell.Theme.colors.text; opacity: 0.7
    font { family: Shell.Theme.fontFamily; pixelSize: 13 }
  }

  Column {
    id: fields
    x: 30; width: root.width - 60; spacing: 8
    Settings.Field {
      objectName: "updatesNow"
      width: parent.width; navigation: true
      title: Updates.State.status === "available" ? "Update now" : "Look for updates"
      value: Updates.State.summary
      onClicked: Updates.State.status === "available" ? Updates.State.start() : Updates.State.look()
    }
    Settings.Field {
      objectName: "updatesDaily"
      width: parent.width; toggle: true
      title: "Look by itself"; checked: Updates.State.daily
      onToggled: checked => Updates.State.setDaily(checked)
    }
    Settings.Field {
      objectName: "updatesBack"
      visible: Updates.State.before > 0
      width: parent.width; navigation: true
      title: Updates.State.earlier ? "Keep this earlier system" : "Go back"
      value: "to " + Qt.formatDateTime(new Date(Updates.State.before), "d MMMM, hh:mm")
      onClicked: Updates.State.goBack()
    }
    Item { width: 1; height: 4 }
    Words {
      text: "Nothing is changed without asking. Before every update the system is remembered; if the new one "
          + "does not start, choose \"Liminal, before the last update\" in the boot menu."
    }
  }
}
