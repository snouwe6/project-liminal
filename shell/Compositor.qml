pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What Umbriel knows about windows, workspaces and keyboards, and the way to ask it for
// something. Umbriel sends the whole state with every change, so nothing is put together
// from pieces here. The names are those Pond's shell uses.
Singleton {
  id: root

  property var workspaces: []
  property var keyboardLayouts: []
  property int keyboardLayoutIndex: 0
  property bool overviewOpen: false
  property var dragOrigin: null
  property ListModel workspaceRows: ListModel {}
  readonly property string focusedOutputName: workspaces.find(w => w.isFocused)?.output ?? ""

  signal keyboardLayoutSwitched
  signal launcherRequested(string outputName)

  property var _windows: ({})
  property var _agents: ({})
  property var _icons: ({})

  // ── Events ─────────────────────────────────────────────────────────────────
  Process {
    id: stream
    command: ["umbriel", "subscribe", "workspaces", "windows", "overview", "keyboard_layout"]
    running: true
    stdout: SplitParser { onRead: line => root._receive(JSON.parse(line)) }
    onExited: again.start()
  }
  Timer { id: again; interval: 1500; onTriggered: stream.running = true }

  function _receive(message) {
    const data = message.data;
    switch (message.event) {
    case "workspaces":
      workspaces = data.map(w => ({
        id: w.id, idx: w.index, name: w.named ? w.name : "", output: w.output || "",
        activeWindowId: w.focused_window || "", hasWindows: w.occupied,
        isActive: w.active, isFocused: w.focused, isUrgent: w.urgent
      })).sort((a, b) => a.output.localeCompare(b.output) || a.idx - b.idx);
      break;
    case "windows":
      _put("hiddenWindows", data.filter(w => w.scratchpad === "hidden").map(w => {
        const info = _appInfo(w.app_id || "");
        return {winId: w.id, title: w.title || "", iconName: info.iconName, iconSource: info.iconSource};
      }));
      _windows = data.filter(w => w.workspace && !w.scratchpad).reduce((all, w) => {
        all[w.id] = {
          id: w.id, pid: w.pid, workspaceId: w.workspace, appId: w.app_id || "", title: w.title || "",
          isFocused: w.active, isFloating: w.floating, isFullscreen: w.fullscreen && w.visible,
          column: w.column, row: w.row
        };
        return all;
      }, {});
      break;
    case "overview":
      overviewOpen = data.open;
      break;
    case "keyboard_layout": {
      const switched = keyboardLayouts.length > 0 && data.current_index !== keyboardLayoutIndex;
      keyboardLayouts = data.names;
      keyboardLayoutIndex = data.current_index;
      if (switched) keyboardLayoutSwitched();
      return;
    }
    }
    _updateRows();
  }

  // ── Requests ───────────────────────────────────────────────────────────────
  // One after another; the first refusal ends the list. Umbriel answers one request on a
  // connection and closes it, so each gets its own.
  property var _queue: []
  property var _done: null
  property bool _waiting: false // for an answer

  function _run(actions, done) {
    if (_done) return false;
    _queue = actions;
    _done = done || (() => {});
    patience.restart();
    _next();
    return true;
  }
  function _next() {
    if (!_queue.length) return _finish(true);
    socket.connected = true;
  }
  function _send() {
    const [action, fields] = _queue.shift();
    _waiting = true;
    socket.write(JSON.stringify(Object.assign({cmd: "action", action: action}, fields)) + "\n");
    socket.flush();
  }
  function _answered(ok) {
    _waiting = false;
    if (!ok) return _finish(false);
    socket.connected = false;
    Qt.callLater(() => { if (_done) _next(); });
  }
  function _finish(ok) {
    const done = _done;
    _done = null;
    _queue = [];
    _waiting = false;
    patience.stop();
    socket.connected = false;
    if (done) done(ok);
  }
  Socket {
    id: socket
    path: Quickshell.env("UMBRIEL_SOCKET")
        || Quickshell.env("XDG_RUNTIME_DIR") + "/umbriel-" + Quickshell.env("WAYLAND_DISPLAY") + ".sock"
    onConnectedChanged: if (connected && root._done) root._send(); else if (root._waiting) root._finish(false)
    // Not at once: Quickshell 0.3.2 still uses the socket after this signal, and closing it here ends the shell.
    onError: { const done = root._done; Qt.callLater(() => { if (done && root._done === done) root._finish(false); }); }
    parser: SplitParser { onRead: line => root._answered(!JSON.parse(line).err) }
  }
  Timer { id: patience; interval: 1500; onTriggered: root._finish(false) }

  function _place(workspace) { return {workspace: workspace.idx, output: workspace.output}; }
  function _workspace(id) { return workspaces.find(w => w.id === id); }

  // Windows put away with "Hide window". Umbriel remembers where each came from.
  property var hiddenWindows: []
  // The same list again must not rebuild the icons under a finger.
  function _put(name, value) { if (JSON.stringify(root[name]) !== JSON.stringify(value)) root[name] = value; }

  function focusWindow(id) {
    const focus = ["window-focus", {window: id}], hidden = {scratchpad: "hidden"};
    if (!hiddenWindows.some(w => w.winId === id)) return _run([focus]);
    // To see one, Umbriel shows them all: the others go away again.
    _run([focus, ["window-restore-from-scratchpad", hidden]]
        .concat(hiddenWindows.length > 1 ? [["scratchpad-toggle", hidden]] : [], [focus]));
  }

  // The row for a new workspace has no workspace yet: Umbriel makes one when it is entered.
  function focusWorkspace(id) {
    const workspace = _workspace(id) ?? _newWorkspace(id);
    if (workspace) _run([["workspace-switch", _place(workspace)]]);
  }
  function _newWorkspace(id) {
    if (!id.startsWith("new:")) return null;
    const output = id.slice(4);
    return {idx: workspaces.filter(w => w.output === output).length + 1, output: output};
  }
  function openLauncher(id) {
    const workspace = _workspace(id) ?? _newWorkspace(id);
    if (!workspace) return;
    _run(workspace.isFocused ? [] : [["workspace-switch", _place(workspace)]],
         ok => { if (ok) launcherRequested(workspace.output); });
  }

  function windowExists(id) { return _windows[id] !== undefined; }
  function onFocusedOutput(id) { return (_workspace(id) ?? _newWorkspace(id))?.output === focusedOutputName; }

  // To a workspace, and there to a place in the row of columns.
  function moveWindow(id, workspaceId, slot, done) {
    const actions = _moveActions(id, workspaceId, slot);
    return actions !== null && _run(actions, done);
  }
  function _moveActions(id, workspaceId, slot) {
    const window = _windows[id], workspace = _workspace(workspaceId) ?? _newWorkspace(workspaceId);
    if (!window || !workspace) return null;
    const actions = [["window-focus", {window: id}]];
    if (window.isFloating) actions.push(["window-toggle-floating", {window: id}]);
    if (window.workspaceId !== workspaceId) actions.push(["window-move-to-workspace", _place(workspace)]);
    else if (_column(window).length > 1) actions.push(["window-consume-or-expel-right", {}]);
    actions.push(["column-move-to-first", {}]);
    for (let i = 0; i < slot; i++) actions.push(["column-move-right", {}]);
    return actions;
  }
  function _column(window) {
    return Object.values(_windows).filter(w => w.workspaceId === window.workspaceId
        && !w.isFloating && w.column === window.column);
  }

  function moveWorkspace(id, targetId, done) {
    const from = _workspace(id), to = _workspace(targetId);
    if (!from || !to || from.output !== to.output) return false;
    const steps = Math.abs(to.idx - from.idx), way = to.idx > from.idx ? "workspace-move-down" : "workspace-move-up";
    return _run([["workspace-switch", _place(from)]].concat(Array(steps).fill([way, {}])), done);
  }

  // While a window is dragged in the sidebar, the overview shows where it would land.
  function showWindowOverview(id, done) {
    const window = _windows[id];
    if (!window || dragOrigin) return false;
    dragOrigin = Object.assign({overviewOpen: overviewOpen}, window);
    return _run([["window-focus", {window: id}], ["overview-open", {}]], done);
  }
  function finishWindowDrag(restore, done) {
    const origin = dragOrigin;
    if (!origin) return false;
    const actions = restore && windowExists(origin.id)
        ? _moveActions(origin.id, origin.workspaceId, Math.max(0, origin.column)) || [] : [];
    if (restore && origin.isFloating) actions.push(["window-toggle-floating", {window: origin.id}]);
    if (!origin.overviewOpen) actions.push(["overview-close", {}]);
    return _run(actions, ok => { dragOrigin = null; _updateRows(); done(ok); });
  }

  // ── Programs and their windows ─────────────────────────────────────────────
  function appMatches(appId, appName, desktopEntry) {
    const plain = text => String(text || "").toLowerCase().replace(/\.desktop$/, "").replace(/[^a-z0-9]+/g, "");
    const wanted = desktopEntry || appName;
    if (!appId || !wanted) return false;
    const entry = DesktopEntries.heuristicLookup(appId), target = DesktopEntries.heuristicLookup(wanted);
    if (entry && target) return entry.id === target.id;
    return [appId, entry?.id, entry?.name].some(name => plain(name) === plain(wanted));
  }
  function windowOf(appName, desktopEntry) {
    return Object.values(_windows).find(w => appMatches(w.appId, appName, desktopEntry));
  }
  function titledWindows() {
    return Object.values(_windows).filter(w => w.title).map(w => ({id: w.id, title: w.title, iconName: _appInfo(w.appId).iconName}))
        .concat(hiddenWindows.filter(w => w.title).map(w => ({id: w.winId, title: w.title, iconName: w.iconName, hidden: true})));
  }
  function focusApp(appName, desktopEntry) {
    const window = windowOf(appName, desktopEntry);
    if (window) focusWindow(window.id);
    return !!window;
  }

  // Programs that work for a while (an agent in a terminal) tell how they are doing.
  IpcHandler {
    target: "agents"
    function status(pid: int, state: string, time: real): void {
      if (root._agents[pid]?.time > time) return;
      root._agents[pid] = {state: state, time: time};
      root._updateRows();
    }
  }

  function _appInfo(appId) {
    if (_icons[appId]) return _icons[appId];
    const small = appId.toLowerCase();
    const entry = appId ? DesktopEntries.heuristicLookup(appId) || DesktopEntries.heuristicLookup(small) : null;
    const name = entry?.icon || small;
    const info = {iconName: name, iconSource: Icons.path(name)};
    if (entry) _icons[appId] = info;
    return info;
  }

  // ── Rows for the map in the sidebar ────────────────────────────────────────
  // Every workspace with windows or in view, and on each screen one row to begin a new one.
  function _updateRows() {
    if (dragOrigin) return; // what is being dragged must not vanish under the finger
    const rows = [];
    for (const output of new Set(workspaces.map(w => w.output))) {
      const here = workspaces.filter(w => w.output === output);
      const shown = here.filter(w => w.hasWindows || w.isActive);
      const empty = shown.find(w => !w.hasWindows);
      if (!empty) shown.push(here.find(w => !w.hasWindows) ?? {id: "new:" + output, output: output});
      shown.forEach((w, i) => {
        const isNew = !w.hasWindows;
        rows.push({
          workspaceId: w.id, outputName: output, isActive: !!w.isActive, isCreationRow: isNew,
          outputHasWindows: here.some(x => x.hasWindows), activeWindowId: w.activeWindowId ?? "",
          windowsJson: JSON.stringify(_windowsOf(w.id)), sidebarRowOrdinal: i,
          sidebarWorkspaceNumber: isNew && !w.isActive ? 0 : i + 1
        });
      });
    }
    _sync(workspaceRows, rows, "workspaceId");
  }
  function _windowsOf(workspaceId) {
    return Object.values(_windows).filter(w => w.workspaceId === workspaceId)
        .sort((a, b) => a.isFloating - b.isFloating || a.column - b.column || a.row - b.row)
        .map((w, i) => {
          const info = _appInfo(w.appId), state = _agents[w.pid]?.state;
          const dot = !state ? "" : state === "blocked" ? "attention" : ["working", "unread"].includes(state) ? state : "read";
          return {winId: w.id, iconName: info.iconName, iconSource: dot ? "" : info.iconSource,
                  dotState: dot, loaderVariant: i % 4 + 1};
        });
  }

  // Changes a list in place, so rows that stay keep their animations.
  function _sync(model, wanted, key) {
    wanted.forEach((row, i) => {
      let at = i;
      while (at < model.count && model.get(at)[key] !== row[key]) at++;
      if (at === model.count) return model.insert(i, row);
      if (at !== i) model.move(at, i, 1);
      const now = model.get(i);
      for (const name in row) if (now[name] !== row[name]) model.setProperty(i, name, row[name]);
    });
    if (model.count > wanted.length) model.remove(wanted.length, model.count - wanted.length);
  }
}
