// The arithmetic of the row of windows.
import { readFileSync } from "node:fs";
import assert from "node:assert";
const text = readFileSync(new URL("../iso/airootfs/usr/share/kwin/scripts/liminal-row/contents/code/row.js", import.meta.url), "utf8").replace(".pragma library", "");
const {centres, next, wide} = new Function(text + "; return {centres, next, wide};")();
assert.deepEqual(centres([100, 200, 100], 10), [0, 160, 320], "each stands a gap beside the last");
assert.deepEqual(centres([], 10), []);
// next(where, how many, which way, how far 0..1, how fast in ways per second)
assert.equal(next(1, 3, 1, 0.6, 0), 2, "more than halfway goes on");
assert.equal(next(1, 3, 1, 0.3, 0), 1, "less goes back");
assert.equal(next(1, 3, 1, 0.3, 4), 2, "a flick goes on");
assert.equal(next(1, 3, 1, 0.8, -4), 1, "turned round at the end goes back");
assert.equal(next(2, 3, 1, 1, 9), 2, "nothing beyond the last");
assert.equal(next(0, 3, -1, 1, 9), 0, "nor before the first");
assert.equal(wide(1280, 0, 0), 1024);
assert.equal(wide(1280, 1100, 0), 1100, "never narrower than a program can be");
assert.equal(wide(1280, 0, 600), 600, "nor wider");
console.log("ok   row");
