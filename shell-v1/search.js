.pragma library
// What fits a text, in which order, and sums. Nothing here knows the screen: tests/search.mjs.

function plain(text) {
  return String(text || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().trim();
}
function wordsOf(text) { return text.split(/[^\p{L}\p{N}]+/u).filter(word => word); }

// How well a name answers, lower is better; -1 not at all.
function _name(name, query) {
  if (name === query) return 0;
  if (name.startsWith(query)) return 10;
  const words = wordsOf(name), asked = query.split(/\s+/);
  if (asked.every(part => words.some(word => word.startsWith(part)))) return 20;
  if (query.length > 1 && words.map(word => word[0]).join("").startsWith(query)) return 30;
  // One or two letters inside a word are in nearly everything.
  return query.length > 2 && asked.every(part => name.includes(part)) ? 50 : -1;
}
function score(row, text) {
  const query = plain(text);
  if (!query) return -1;
  const found = _name(plain(row.name), query);
  if (found >= 0) return found;
  // Other words it goes by count from their beginning only.
  return (row.words || []).some(word => wordsOf(plain(word)).some(part => part.startsWith(query))) ? 60 : -1;
}

// The better match first, then what was picked for this text, then what was used lately.
function order(rows, text, picked, recent) {
  const chosen = picked[plain(text)];
  const last = id => { const at = recent.indexOf(id); return at < 0 ? recent.length : at; };
  return rows.map(row => ({row: row, score: score(row, text)})).filter(one => one.score >= 0)
      .sort((a, b) => a.score - b.score
          || (b.row.id === chosen) - (a.row.id === chosen)
          || last(a.row.id) - last(b.row.id)
          || a.row.name.localeCompare(b.row.name))
      .map(one => one.row);
}

// The result as text, or null when it is no sum. It reads numbers and signs and never runs anything.
// "200 + 10%" is 220, as on a pocket calculator.
function calculate(text) {
  if (text.length > 100) return null; // so brackets cannot go deep either
  const parts = text.replace(/[×·]/g, "*").replace(/÷/g, "/").replace(/−/g, "-").match(/[\d.,]+|\S/g) || [];
  let at = 0, signs = 0, sum, signed;
  const stop = () => { throw null; };
  const number = part => {
    if (/^\d{1,3}(,\d{3})+(\.\d+)?$/.test(part)) part = part.replace(/,/g, "");
    return /^(\d+([.,]\d*)?|[.,]\d+)$/.test(part) ? Number(part.replace(",", ".")) : stop();
  };
  const single = () => {
    const part = parts[at++];
    if (part === undefined) stop();
    if (part !== "(") return number(part);
    const value = sum();
    return parts[at++] === ")" ? value : stop();
  };
  const power = () => {
    const base = single();
    if (parts[at] !== "^") return base;
    at++; signs++;
    return Math.pow(base, signed());
  };
  signed = () => parts[at] === "-" ? (at++, -signed()) : parts[at] === "+" ? (at++, signed()) : power();
  let share = false; // whether the last product was a bare percentage
  const percent = () => {
    const value = signed();
    share = parts[at] === "%";
    if (!share) return value;
    at++; signs++;
    return value / 100;
  };
  const product = () => {
    let value = percent();
    while (parts[at] === "*" || parts[at] === "/") {
      const times = parts[at++] === "*", next = percent();
      signs++; share = false;
      value = times ? value * next : value / next;
    }
    return value;
  };
  sum = () => {
    let value = product();
    while (parts[at] === "+" || parts[at] === "-") {
      const sign = parts[at++] === "+" ? 1 : -1, next = product();
      signs++;
      value += sign * (share ? value * next : next);
    }
    share = false;
    return value;
  };
  try {
    const value = sum();
    return at === parts.length && signs > 0 && isFinite(value) ? String(Number(value.toPrecision(12))) : null;
  } catch (stopped) {
    if (stopped !== null) throw stopped;
    return null;
  }
}
