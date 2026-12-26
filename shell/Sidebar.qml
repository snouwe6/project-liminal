import QtQuick
import Quickshell
import Quickshell.Wayland
import "audio" as Audio
import "bluetooth" as Bluetooth
import "settings" as Settings
import "wifi" as Wifi
import "calendar" as Calendar
import "media" as Media
import "minimap" as Minimap
import "notifications" as Notifications
import "installs" as Installs
import Liminal.Screenshot as Screenshot

PanelWindow {
  id: root
  required property bool expanded
  property string popup: ""
  property real collapseProgress: expanded ? 0 : 1
  signal toggleRequested
  readonly property real cardWidth: Theme.lerp(Theme.sidebarCardExpandedWidth,
      Theme.sidebarCardCollapsedWidth, Theme.collapseWidth(collapseProgress))
  readonly property real notificationCardCenterY: mainStack.y + notificationCard.y + 24
  readonly property bool fullscreenCovered: controls.fullscreenCovered

  readonly property real panelX: Theme.sidebarOuterMargin + cardWidth + Theme.sidebarCardGap
  readonly property bool panelOpen: wifiPanel.opened || audioPanel.opened || bluetoothPanel.opened
  readonly property var activePanel: wifiPanel.opened ? wifiPanel : audioPanel.opened ? audioPanel : bluetoothPanel.opened ? bluetoothPanel : null
  property string pendingPanel: ""
  readonly property var panels: ({wifi: wifiPanel, audio: audioPanel, bluetooth: bluetoothPanel})

  readonly property string showing: Object.keys(panels).find(name => panels[name].opened)
      ?? (Notifications.State.panelOpen && Notifications.State.panelOutputName === screen.name ? "notifications" : popup)

  function hiddenAt() { return workspacesCard.placeOfHidden(); }

  function dismissPanels() {
    panelSwitchDelay.stop();
    pendingPanel = "";
    for (const panel of Object.values(panels)) panel.closeAll();
  }

  function togglePanel(name) {
    const panel = panels[name];
    if (!panel) return;
    const wasOpen = panel.opened;
    const wasVisible = Object.values(panels).some(item => item.visible);
    dismissPanels();
    if (wasOpen) return;
    Settings.State.close();
    popup = "";
    Notifications.State.closePanel();
    if (wasVisible) {
      pendingPanel = name;
      panelSwitchDelay.restart();
    } else panel.open();
  }

  function togglePopup(name) {
    dismissPanels();
    Notifications.State.closePanel();
    popup = popup === name ? "" : name;
  }

  // For `liminal wifi` and the like.
  function toggle(name) {
    if (panels[name]) togglePanel(name);
    else if (name === "notifications") { dismissPanels(); Notifications.State.togglePanel(screen.name); }
    else togglePopup(name);
  }

  Timer {
    id: panelSwitchDelay
    interval: 200
    onTriggered: {
      const panel = root.panels[root.pendingPanel];
      if (panel) panel.open();
      root.pendingPanel = "";
    }
  }

  Connections {
    target: Settings.State
    function onOpening() {
      root.dismissPanels();
      root.popup = "";
      Notifications.State.closePanel();
    }
  }
  Connections {
    target: Notifications.State
    function onPanelOpenChanged() { if (Notifications.State.panelOpen) root.popup = ""; }
  }
  Connections {
    target: Bluetooth.State
    function onPanelCommand(command, outputName) {
      if (Displays.sidebarFor(outputName) !== root.screen.name) return;
      if (command === "close") bluetoothPanel.closeAll();
      else if (command === "toggle" || !bluetoothPanel.opened) root.togglePanel("bluetooth");
    }
  }

  // For the panels that open over windows; the cards lie on the wallpaper.
  readonly property Item glassBehind: behind.picture
  ScreenBehind { id: behind; window: root; waits: false; active: root.panels.wifi.visible || root.panels.audio.visible || root.panels.bluetooth.visible }

  color: "transparent"
  BackgroundEffect.blurRegion: Theme.translucent ? cardBlur : null
  onHeightChanged: cardBlur.changed()
  Region {
    id: cardBlur
    regions: [timeCard.blurRegion, workspacesCard.blurRegion, mediaCard.blurRegion,
      notificationCard.blurRegion, installsCard.blurRegion, controls.blurRegion,
      ...(awakeCard.visible ? [awakeCard.blurRegion] : []),
      wifiPanel.blurRegion, audioPanel.blurRegion, bluetoothPanel.blurRegion]
  }
  // Keep compositor resizes out of the card animation; only the input area shrinks.
  implicitWidth: Math.ceil(Math.max(Theme.sidebarOuterMargin + Theme.sidebarCardExpandedWidth + Theme.sidebarFadeWidth,
      wifiPanel.visible ? panelX + wifiPanel.width + 67 : 0,
      audioPanel.visible ? panelX + audioPanel.width + 67 : 0,
      bluetoothPanel.visible ? panelX + bluetoothPanel.width + 67 : 0))
  mask: Region {
    width: root.panelOpen ? root.implicitWidth : Math.ceil(Theme.sidebarOuterMargin + Math.max(root.cardWidth,
        workspacesCard.width, mediaCard.width, controls.width) + 8)
    height: root.height
    // Let the background receive clicks between the card stacks.
    Region {
      y: Math.ceil(mainStack.y + mainStack.height)
      width: root.width
      height: Math.max(0, Math.floor(bottomStack.y) - y)
      intersection: Intersection.Subtract
    }
    // Region.item can retain the opening animation's scaled bounds and leave
    // the close button outside the input mask. Track the panel bounds directly.
    Region {
      x: root.activePanel ? root.activePanel.x : 0
      y: root.activePanel ? root.activePanel.y : 0
      width: root.activePanel ? root.activePanel.width : 0
      height: root.activePanel ? root.activePanel.height : 0
    }
  }
  anchors { left: true; top: true; bottom: true }
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.namespace: "liminal-sidebar"
  // A panel takes the keyboard as it opens, and lets it go to a window that is clicked.
  WlrLayershell.keyboardFocus: workspacesCard.dragSession.active || (panelOpen && taken.running)
      ? WlrKeyboardFocus.Exclusive : panelOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
  WlrLayershell.exclusionMode: ExclusionMode.Normal
  exclusiveZone: Theme.sidebarOuterMargin + (expanded
      ? Theme.sidebarCardExpandedWidth : Theme.sidebarCardCollapsedWidth)
  Timer { id: taken; interval: 150 }
  onPanelOpenChanged: if (panelOpen) taken.restart()
  contentItem.focus: true
  contentItem.Keys.onEscapePressed: dismissPanels()
  Behavior on collapseProgress { Motion {} }

  Column {
    id: mainStack
    x: Theme.sidebarOuterMargin
    y: Theme.sidebarOuterMargin
    spacing: Theme.sidebarCardGap

    Calendar.Clock {
      id: timeCard
      width: root.cardWidth
      collapseProgress: root.collapseProgress
      onClicked: root.togglePopup("calendar")
      onBatteryClicked: root.togglePopup("battery")
    }

    Minimap.Map {
      id: workspacesCard
      screen: root.screen
      collapseProgress: root.collapseProgress
      maximumHeight: Math.max(64,
          bottomStack.y - Theme.sidebarCardGap - mainStack.y
          - timeCard.height - mediaCard.height - notificationCard.height - installsCard.height
          - Theme.sidebarCardGap * (2 + (mediaCard.visible ? 1 : 0) + (installsCard.visible ? 1 : 0)))
      onFocusRequested: workspaceId => Compositor.focusWorkspace(workspaceId)
      onWindowRequested: windowId => Compositor.focusWindow(windowId)
      onAddRequested: workspaceId => Compositor.openLauncher(workspaceId)
    }

    Media.Player {
      id: mediaCard
      collapseProgress: root.collapseProgress
    }

    Notifications.SidebarCard {
      id: notificationCard
      width: root.cardWidth
      collapseProgress: root.collapseProgress
      onPanelRequested: { root.dismissPanels(); Notifications.State.togglePanel(root.screen.name); }
    }

    Installs.SidebarCard {
      id: installsCard
      width: root.cardWidth
      collapseProgress: root.collapseProgress
    }
  }

  TapHandler {
    enabled: root.panelOpen
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
    gesturePolicy: TapHandler.DragThreshold
    property var panelAtPress: null
    onPressedChanged: if (pressed) panelAtPress = root.activePanel
    onTapped: eventPoint => {
      const panel = root.activePanel;
      if (!panel || panel !== panelAtPress) return;
      const point = panel.mapFromItem(null, eventPoint.scenePosition);
      if (!panel.childAt(point.x, point.y))
        root.dismissPanels();
    }
  }

  Wifi.Panel {
    id: wifiPanel
    x: root.panelX
    z: 80
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Theme.sidebarOuterMargin
  }

  Audio.Panel {
    id: audioPanel
    x: root.panelX
    z: 80
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Theme.sidebarOuterMargin
  }

  Bluetooth.Panel {
    id: bluetoothPanel
    x: root.panelX
    z: 80
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Theme.sidebarOuterMargin
  }

  Column {
    id: bottomStack
    onYChanged: cardBlur.changed()
    x: Theme.sidebarOuterMargin
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Theme.sidebarOuterMargin
    width: controls.width
    spacing: Theme.sidebarCardGap
    Screenshot.Preview {
      width: root.cardWidth
      outputName: root.screen.name
      collapsed: root.collapseProgress > 0.5
    }
    AwakeCard {
      id: awakeCard
      width: root.cardWidth
      collapseProgress: root.collapseProgress
    }
    BottomControls {
      id: controls
      collapseProgress: root.collapseProgress
      wifiOpen: wifiPanel.opened
      soundOpen: audioPanel.opened
      settingsOpen: Settings.State.opened && Settings.State.outputName === root.screen.name
      onWifiClicked: root.togglePanel("wifi")
      onSoundClicked: root.togglePanel("audio")
      onSettingsClicked: Settings.State.toggle(root.screen.name)
      onCollapseClicked: root.toggleRequested()
    }
  }
}
