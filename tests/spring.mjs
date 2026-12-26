// The numbers behind every movement: node tests/spring.mjs
import {readFileSync} from "node:fs";
import assert from "node:assert";
const text = readFileSync(new URL("../shell-v1/spring.js", import.meta.url), "utf8").replace(".pragma library", "");
const {at, rubber, opens} = new Function(text + "; return {at, rubber, opens};")();
for (const [z, k] of [[1, 800], [0.72, 380], [0.62, 520]]) {
  const begin = at(100, -300, z, k, 0);
  assert(Math.abs(begin.x - 100) < 1e-9 && Math.abs(begin.v + 300) < 1e-9, "begins where it is, as fast as it is");
  const half = at(100, -300, z, k, 0.05), on = at(half.x, half.v, z, k, 0.07), whole = at(100, -300, z, k, 0.12);
  assert(Math.abs(on.x - whole.x) < 1e-6, "caught on the way it goes on as if nothing had happened");
  assert(Math.abs(at(100, 0, z, k, 0.6).x) < 0.5, "is there after 0.6 s");
}
let least = 0;
for (let t = 0; t < 1; t += 0.001) least = Math.min(least, at(100, 0, 1, 800, t).x);
assert(least > -1e-6, "closing never goes past its goal");
assert(rubber(1e6, 60) < 60 && rubber(-5, 60) === 0 && rubber(10, 60) < 10);
assert(!opens(290, -316, 34, 322), "a short flick up from the head closes");
assert(!opens(324, -224, 34, 362) && !opens(64, 100, 34, 344), "so does a finger's, which is slower; a short slow pull falls back");
assert(opens(60, 2000, 34, 400) && !opens(300, -2000, 34, 400) && opens(300, 0, 34, 400) && !opens(100, 0, 34, 400));
console.log("ok   spring");
