.pragma library
// Where a spring is, `t` seconds after it was `x` away from its goal with speed `v`. tests/spring.mjs.
function at(x, v, damping, stiffness, t) {
  const w = Math.sqrt(stiffness), e = Math.exp(-damping * w * t);
  if (damping > 0.999) {
    const b = v + w * x;
    return {x: (x + b * t) * e, v: (b - w * (x + b * t)) * e};
  }
  const d = w * Math.sqrt(1 - damping * damping), b = (v + damping * w * x) / d;
  const n = Math.sin(d * t), c = Math.cos(d * t);
  return {x: e * (x * c + b * n), v: e * ((b * d - damping * w * x) * c - (x * d + damping * w * b) * n)};
}
// Past its end a pull gives way less and less, never more than `most`.
function rubber(past, most) { return past <= 0 ? 0 : most * (1 - 1 / (past / most + 1)); }
// Does a pull end open? A flick decides by its direction: from the head there is no room for a
// long way up. A slow hand decides by where it lets go.
function opens(high, speed, closed, open) { return Math.abs(speed) > 150 ? speed > 0 : high > (closed + open) / 2; }
