import QtQuick
import org.kde.kwin
import org.kde.kirigami as Kirigami
import "file:///usr/share/liminal/shell/spring.js" as Solve
import "../code/row.js" as Row

// Windows stand side by side in a row longer than the screen, one row for each screen. The one in use
// is in the middle. Three fingers pull the row; a key, a click on a neighbour or the notch move it too.
// After Karousel by Peter Fajdiga (GPL-3.0): what is a window for the row, and its traps.
Item {
  id: root
  readonly property int gap: 18
  readonly property int above: 44 // the notch hangs here
  readonly property int below: 14
  readonly property bool still: Kirigami.Units.longDuration <= 1

  property var list: []        // all windows in rows, in their order
  property var widths: new Map() // window: how wide it should be
  property var front: ({})     // screen: the window its row stands at
  property var spot: ({})      // screen: the place in the row that is in the middle now

  function fits(w) {
    return w.managed && w.normalWindow && w.moveable && w.resizeable && !w.transient && !w.skipTaskbar && !w.popupWindow
        && w.resourceClass !== "xwaylandvideobridge";
  }
  function area(o) { return Workspace.clientArea(Workspace.MaximizeArea, o, Workspace.currentDesktop); }
  function row(o) { return list.filter(w => w.output === o && !w.minimized); }
  function centres(windows) { return Row.centres(windows.map(w => widths.get(w)), gap); }
  function centre(o, w) { const all = row(o), i = all.indexOf(w); return i < 0 ? 0 : centres(all)[i]; }

  // Something in the rows changes. Every window begins where it is on the screen and glides to its new
  // place: the row to its window, and each other one over what is `left` of its own way.
  property var ways: ({}) // screen: {left: 1 to 0, off: how far each window has to go}
  function late(o, w) { const one = ways[o.name]; return one ? one.left * (one.off.get(w) ?? 0) : 0; }
  function change(what) {
    const from = new Map();
    for (const o of Workspace.screens) {
      const all = row(o), at = centres(all);
      all.forEach((w, i) => from.set(w, at[i] - (spot[o.name] ?? 0) + late(o, w)));
    }
    what();
    for (const o of Workspace.screens) {
      const all = row(o), w = all.includes(front[o.name]) ? front[o.name]
          : all.includes(Workspace.activeWindow) ? Workspace.activeWindow
          : all.reduce((near, one) => !near || Math.abs(from.get(one) ?? 1e9) < Math.abs(from.get(near) ?? 1e9) ? one : near, null);
      front[o.name] = w;
      delete ways[o.name];
      if (!w) { delete moves[o.name]; spot[o.name] = 0; continue; }
      spot[o.name] = centre(o, w) - (from.get(w) ?? 0);
      const at = centres(all), off = new Map();
      all.forEach((one, i) => { const by = from.has(one) ? from.get(one) - at[i] + spot[o.name] : 0; if (Math.abs(by) > 0.5) off.set(one, by); });
      if (off.size > 0 && !still) { ways[o.name] = {left: 1, off: off, begin: -1}; if (!run.running) run.restart(); }
      if (hand?.output === o) { // the fingers go on with the row as it is now
        hand.step = way(o, hand.way);
        hand.from = spot[o.name] - hand.step * hand.far;
        place(o);
      } else go(o, w, moves[o.name]?.speed ?? 0);
    }
  }
  // How far the row has to go to the next window; at its end it gives a little and comes back.
  function way(o, to) {
    const all = row(o), i = all.indexOf(front[o.name]), at = centres(all);
    return all[i + to] ? at[i + to] - at[i] : to * 60;
  }
  function place(o) {
    const all = row(o), at = centres(all), box = area(o), middle = box.x + box.width / 2 - (spot[o.name] ?? 0);
    const asking = Workspace.stackingOrder.filter(one => one.transientFor);
    all.forEach((w, i) => {
      // A window that fills the screen, or is in somebody's hand, is left alone.
      if (w.fullScreen || w.maximizeMode !== 0 || w.move || w.resize) return;
      const width = widths.get(w), x = Math.round(middle + at[i] + late(o, w) - width / 2);
      w.frameGeometry = Qt.rect(x, box.y + above, width, box.height - above - below);
      w.opacity = 1 - 0.4 * Math.min(1, Math.abs(x + width / 2 - box.x - box.width / 2) / (width / 2));
      follow(asking, w, x);
    });
  }
  // Its questions go with a window, as far from it as they were when they came or were put there.
  property var apart: new Map()
  function follow(asking, w, x) {
    for (const one of asking) {
      if (one.transientFor !== w || one === w || !apart.has(one) || one.move) continue;
      const box = one.frameGeometry, to = x + apart.get(one);
      if (box.x !== to) one.frameGeometry = Qt.rect(to, box.y, box.width, box.height);
      follow(asking, one, to);
    }
  }
  function measure(one) { apart.set(one, one.frameGeometry.x - one.transientFor.frameGeometry.x); }
  // When a program draws itself anew, KWin pulls its window back until 100 points of it are on the
  // screen (XdgToplevelWindow::handleRoleCommit). Such a one goes back to its place, but not for ever,
  // should a program insist.
  property int repairs: 0
  Timer { interval: 1000; running: root.repairs > 0; onTriggered: root.repairs = 0 }
  Timer { id: soon; interval: 1; onTriggered: { for (const o of Workspace.screens) root.place(o); } }
  function moved() { if (!run.running && !hand && repairs < 8) { repairs++; soon.restart(); } }

  // The movement of each screen's row: from where it is, with the speed it has, to a window.
  property var moves: ({})
  FrameAnimation {
    id: run
    running: false
    onTriggered: {
      for (const o of Workspace.screens) {
        const row = root.moves[o.name], rest = root.ways[o.name];
        for (const one of [row, rest]) if (one && one.begin < 0) one.begin = Math.max(0, elapsedTime - 0.016);
        if (row) {
          const now = Solve.at(row.x, row.v, 0.86, 300, elapsedTime - row.begin);
          const there = Math.abs(now.x) < 0.5 && Math.abs(now.v) < 10;
          row.speed = now.v;
          root.spot[o.name] = there ? row.to : row.to + now.x;
          if (there) delete root.moves[o.name];
        }
        if (rest) {
          const now = Solve.at(1, 0, 0.86, 300, elapsedTime - rest.begin); // the row's spring, so who may stay does
          rest.left = now.x;
          if (Math.abs(now.x) < 0.0005 && Math.abs(now.v) < 0.01) delete root.ways[o.name];
        }
        if (row || rest) root.place(o);
      }
      if (!Workspace.screens.some(o => root.moves[o.name] || root.ways[o.name])) stop();
    }
  }
  function go(o, w, speed) {
    front[o.name] = w;
    const to = centre(o, w), x = (spot[o.name] ?? 0) - to;
    if (still || Math.abs(x) < 0.5 && speed === 0) { delete moves[o.name]; spot[o.name] = to; place(o); return; }
    moves[o.name] = {to: to, x: x, v: speed, speed: speed, begin: -1};
    place(o);
    if (!run.running) run.restart();
  }

  // Three fingers. KWin tells how far they went, 0 to 1, for each direction by itself; turning round
  // past the beginning ends one and starts the other.
  property var hand: null
  function pull(to, far) {
    if (far <= 0 && !hand) return;
    const o = hand?.output ?? Workspace.activeScreen, all = row(o);
    if (all.length === 0 || all.some(w => w.fullScreen && w.active)) return;
    if (!hand || hand.way !== to) {
      delete moves[o.name];
      hand = {output: o, way: to, from: spot[o.name] ?? 0, far: 0, when: Date.now(), fast: 0, step: 0};
      const i = all.indexOf(front[o.name]);
      hand.step = all[i + to] ? centre(o, all[i + to]) - hand.from : to * 60; // caught on its way, it still ends on the window
    }
    const now = Date.now();
    if (now > hand.when) hand.fast = 0.6 * (far - hand.far) * 1000 / (now - hand.when) + 0.4 * hand.fast;
    hand.far = far; hand.when = now;
    spot[o.name] = hand.from + hand.step * far;
    place(o);
  }
  function drop() {
    if (!hand) return;
    const h = hand, all = row(h.output);
    hand = null;
    if (all.length === 0) return;
    const fast = Date.now() - h.when > 80 ? 0 : h.fast; // they rested before they were lifted
    const w = all[Row.next(all.indexOf(front[h.output.name]), all.length, h.way, h.far, fast)];
    go(h.output, w, fast * h.step);
    Workspace.activeWindow = w;
  }
  component Swipe: SwipeGestureHandler {
    property int to
    fingerCount: 3
    direction: to > 0 ? SwipeGestureHandler.Direction.Left : SwipeGestureHandler.Direction.Right // the row goes with the fingers
    onProgressChanged: root.pull(to, progress)
    onActivated: root.drop()
    onCancelled: root.drop()
  }
  Swipe { to: 1 }
  Swipe { to: -1 }
  Swipe { to: 1; deviceType: SwipeGestureHandler.Device.Touchscreen }
  Swipe { to: -1; deviceType: SwipeGestureHandler.Device.Touchscreen }

  function walk(way) {
    const o = Workspace.activeScreen, all = row(o), w = all[all.indexOf(front[o.name]) + way];
    if (w) Workspace.activeWindow = w;
  }
  ShortcutHandler { name: "Liminal Row Right"; text: "Go to the window on the right"; sequence: "Meta+Right"; onActivated: root.walk(1) }
  ShortcutHandler { name: "Liminal Row Left"; text: "Go to the window on the left"; sequence: "Meta+Left"; onActivated: root.walk(-1) }

  function add(w) {
    if (w.transient && w.transientFor) {
      measure(w);
      w.frameGeometryChanged.connect(moved);
      w.interactiveMoveResizeFinished.connect(() => { if (w.transientFor) measure(w); });
    }
    if (list.includes(w) || !fits(w)) return;
    w.frameGeometryChanged.connect(moved);
    if (w.maximizeMode !== 0) w.setMaximize(false, false);
    const box = area(w.output);
    widths.set(w, Row.wide(box.width, w.minSize.width, w.maxSize.width));
    // It opens beside the one in use.
    const beside = list.indexOf(front[w.output.name]);
    change(() => list = [...list.slice(0, beside + 1), w, ...list.slice(beside + 1)]);
    const again = () => { if (list.includes(w)) change(() => {}); };
    w.minimizedChanged.connect(again);
    w.fullScreenChanged.connect(again);
    w.maximizedChanged.connect(again);
    w.outputChanged.connect(again);
    w.interactiveMoveResizeFinished.connect(() => {
      if (!list.includes(w) || w.fullScreen || w.maximizeMode !== 0) return;
      change(() => { // let go: it takes the width it was given, and the place it was dropped at
        widths.set(w, Math.round(w.frameGeometry.width));
        const middle = one => one.frameGeometry.x + one.frameGeometry.width / 2;
        const o = w.output, others = row(o).filter(one => one !== w), after = others.filter(one => middle(one) < middle(w)).pop();
        const rest = list.filter(one => one !== w);
        rest.splice(after ? rest.indexOf(after) + 1 : others.length ? rest.indexOf(others[0]) : rest.length, 0, w);
        list = rest;
      });
      go(w.output, w, 0);
    });
    if (w.active) go(w.output, w, moves[w.output.name]?.speed ?? 0);
  }
  function remove(w) { apart.delete(w); if (list.includes(w)) change(() => { list = list.filter(one => one !== w); widths.delete(w); }); }

  Connections {
    target: Workspace
    function onWindowAdded(w) { root.add(w); }
    function onWindowRemoved(w) { root.remove(w); }
    function onWindowActivated(w) {
      while (w && w.transientFor) w = w.transientFor;
      if (w && !w.minimized && root.list.includes(w) && root.front[w.output.name] !== w) root.go(w.output, w, root.moves[w.output.name]?.speed ?? 0);
    }
    function onScreensChanged() { root.change(() => {}); }
    function onVirtualScreenGeometryChanged() { root.change(() => {}); }
  }
  Component.onCompleted: { for (const w of Workspace.stackingOrder) add(w); }
  // Without the row no window may be left beside the screen, where nobody finds it.
  Component.onDestruction: {
    for (const w of list) {
      const box = area(w.output), at = w.frameGeometry;
      w.opacity = 1;
      w.frameGeometry = Qt.rect(Math.max(box.x, Math.min(box.x + box.width - at.width, at.x)), at.y, at.width, at.height);
    }
  }
}
