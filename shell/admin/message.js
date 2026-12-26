.pragma library
// Polkit's sentences, as a question. Pure, so that it can be tested: tests/admin.mjs.
function explain(message) {
  const text = String(message || "").trim();
  // The command may hold quotes itself: up to the last one before " as".
  const run = text.match(/^Authentication is (?:needed|required) to run [`']([\s\S]+)[`'] as /i);
  if (run) return {title: "Run this as administrator?", command: run[1]};
  const to = text.match(/^Authentication is (?:needed|required) to ([\s\S]+?)\.?$/i);
  if (to) return {title: to[1][0].toUpperCase() + to[1].slice(1) + "?", command: ""};
  return {title: text || "Administrator password", command: ""};
}
