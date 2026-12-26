// Whether fingers on the touchpad pull the notch open. Run: node tests/pull.mjs
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";
const source = readFileSync(new URL("../shell/notch/pull.js", import.meta.url), "utf8").replace(/^\.pragma.*$/m, "");
const { begin, move, end } = new Function(source + "; return { begin, move, end };")();

for (const [way, opens] of [[100, false], [200, true]]) {
  const pull = begin(300);
  let share;
  for (let i = 1; i <= 20; i++) share = move(pull, 0, way / 20, i * 0.05);
  assert.ok(Math.abs(share - way / 300) < 1e-9, "follows the fingers");
  assert.deepEqual(end(pull, false, 9), { opens, speed: 0 }, "slowly: the nearer side");
}
const flick = () => { const pull = begin(300); for (let i = 0; i < 6; i++) move(pull, 0, 15, i * 0.008); return pull; };
assert.equal(end(flick(), false, 0.045).opens, true, "a flick opens it early");
assert.equal(end(flick(), true, 0.045).opens, false, "a cancelled one goes back");
assert.equal(end(flick(), false, 0.2).opens, false, "fingers that rested before lifting are no flick");
assert.equal(move(begin(300), 9, 1, 0), null, "sideways is not ours");
assert.equal(move(begin(300), 0, -9, 0), null, "up is not ours");
assert.equal(move(begin(300), 0, 2, 0), undefined, "too short to tell");
const left = begin(300); move(left, 9, 1, 0);
assert.equal(move(left, 0, 200, 1), null, "what was not ours stays so");
assert.equal(end(left, false, 1), null);
assert.equal(end(begin(300), false, 1), null, "four fingers that only rested");
const far = begin(300); move(far, 0, 600, 0.1);
assert.ok(move(far, 0, 1, 0.2) < 1.3, "past the end it resists");
console.log("ok   pull");
