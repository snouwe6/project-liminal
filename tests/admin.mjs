// What the window for the admin password says about a request. Run: node tests/admin.mjs
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";
const source = readFileSync(new URL("../shell/admin/message.js", import.meta.url), "utf8").replace(/^\.pragma.*$/m, "");
const { explain } = new Function(source + "; return { explain };")();

assert.deepEqual(explain("Authentication is needed to run `/usr/bin/pacman -Syu' as the super user"),
  { title: "Run this as administrator?", command: "/usr/bin/pacman -Syu" });
assert.deepEqual(explain("Authentication is required to run '/usr/bin/sh -c 'echo hi'' as user root"),
  { title: "Run this as administrator?", command: "/usr/bin/sh -c 'echo hi'" }, "quotes inside stay");
assert.deepEqual(explain("Authentication is required to set the time zone."), { title: "Set the time zone?", command: "" });
assert.deepEqual(explain("Your password, please"), { title: "Your password, please", command: "" }, "other words stay as they are");
assert.deepEqual(explain(""), { title: "Administrator password", command: "" });
console.log("ok   admin");
