pragma Singleton
import QtQuick
import Quickshell
import org.kde.taskmanager as KDE

// The open windows, the one used last first. KDE's own list, as in Plasma's taskbar: KWin tells
// ordinary programs nothing about windows.
Singleton {
  id: root
  property var list: []
  property int live: 0 // how many pictures arrive, for the test

  function _read() {
    const role = KDE.AbstractTasksModel, all = [];
    for (let i = 0; i < model.count; i++) {
      const at = model.makeModelIndex(i), of = what => model.data(at, what);
      if (!of(role.IsWindow)) continue;
      const id = String(of(role.AppId) ?? "").replace(/\.desktop$/, "");
      const entry = DesktopEntries.heuristicLookup(id);
      all.push({id: String((of(role.WinIdList) ?? [])[0] ?? ""), title: String(model.data(at, 0) ?? ""), // 0: display
                name: entry?.name ?? String(of(role.AppName) ?? id), icon: entry?.icon ?? id,
                front: of(role.IsActive) === true, hidden: of(role.IsMinimized) === true});
    }
    root.list = all;
  }
  function _find(id) {
    for (let i = 0; i < model.count; i++) {
      const at = model.makeModelIndex(i);
      if (String((model.data(at, KDE.AbstractTasksModel.WinIdList) ?? [])[0] ?? "") === id) return at;
    }
    return null;
  }
  function bring(id) { const at = _find(id); if (at) model.requestActivate(at); }
  function end(id) { const at = _find(id); if (at) model.requestClose(at); }

  KDE.TasksModel {
    id: model
    groupMode: KDE.TasksModel.GroupDisabled
    sortMode: KDE.TasksModel.SortLastActivated
    onDataChanged: Qt.callLater(root._read)
    onRowsInserted: Qt.callLater(root._read)
    onRowsRemoved: Qt.callLater(root._read)
    onRowsMoved: Qt.callLater(root._read)
    onLayoutChanged: Qt.callLater(root._read)
    onModelReset: Qt.callLater(root._read)
  }
  Component.onCompleted: _read()
}
