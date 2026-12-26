// What the launcher finds and in which order, and its sums. Run: node tests/search.mjs
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";
const source = readFileSync(new URL("../shell/launcher/search.js", import.meta.url), "utf8").replace(/^\.pragma.*$/m, "");
const { calculate, score, order } = new Function(source + "; return { calculate, score, order };")();

const sums = {
  "2+2": "4", "2 + 3 * 4": "14", "(2+3)*4": "20", "-3 + 5": "2", "2^3^2": "512", "-2^2": "-4",
  "0.1+0.2": "0.3", "1,5*2": "3", "1,000 * 2": "2000", "7 × 6": "42", "9 ÷ 3": "3", "8/": null,
  "200 + 10%": "220", "50% * 80": "40", "200 - 10%": "180", "10/0": null, "10/4": "2.5",
  "42": null, "-5": null, "i3": null, "python3": null, "2 3": null, "": null, "alert(1)+1": null, "1..2+1": null,
  ["(".repeat(5000) + "1+1"]: null,
};
for (const [text, wanted] of Object.entries(sums)) assert.equal(calculate(text), wanted, text.slice(0, 30));

const app = (name, words = []) => ({ name, words });
const better = (query, first, second) => assert.ok(score(first, query) < score(second, query), `${query}: ${first.name} before ${second.name}`);
better("files", app("Files"), app("Files Archive"));
better("fi", app("Files"), app("Mozilla Firefox"));
better("vsc", app("Visual Studio Code"), app("Novsco"));
better("fire", app("Firefox"), app("Browser", ["firefox"]));
assert.equal(score(app("Zen Browser"), "e"), -1, "one letter inside a word finds nothing");
assert.ok(score(app("Zen Browser"), "browser zen") >= 0, "words in any order");
assert.ok(score(app("Éditeur"), "edit") >= 0, "accents do not matter");
assert.equal(score(app("Files"), "xyz"), -1);
assert.equal(score(app("Files"), "  "), -1);

const rows = ["Settings", "Screen", "Sound"].map(name => ({ ...app(name), id: name }));
const names = (query, picked, recent) => order(rows, query, picked, recent).map(row => row.id);
assert.deepEqual(names("s", {}, []), ["Screen", "Settings", "Sound"], "by name");
assert.deepEqual(names("s", {}, ["Sound"]), ["Sound", "Screen", "Settings"], "used lately");
assert.deepEqual(names("s", { s: "Settings" }, ["Sound"]), ["Settings", "Sound", "Screen"], "picked for this text");
assert.deepEqual(names("sou", { sou: "Settings" }, []), ["Sound"], "what does not match is never shown");
console.log("ok   search");
