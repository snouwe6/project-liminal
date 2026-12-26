.pragma library
// Where the middle of each window is, counted from the middle of the first. tests/row.mjs.
function centres(widths, gap) {
  let at = 0;
  return widths.map((width, i) => i === 0 ? 0 : (at += widths[i - 1] / 2 + gap + width / 2));
}
// Which window the row settles on when the fingers let go, `far` of the way to the next one.
function next(where, count, way, far, fast) {
  const on = Math.abs(fast) > 1.5 ? fast > 0 : far > 0.45;
  return Math.max(0, Math.min(count - 1, on ? where + way : where));
}
// Narrower than the screen, so the neighbours show at its sides.
function wide(screen, least, most) { return Math.round(Math.max(least, Math.min(most > 0 ? most : Infinity, screen * 0.8))); }
