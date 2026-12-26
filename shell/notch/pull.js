.pragma library
// Four fingers pull the notch open. Pure, so that it can be tested: tests/pull.mjs.

const FLICK = 0.12;     // a flick adds this many seconds of its speed
const RECENT = 0.09;    // only the last moment of a movement counts as its speed
const STILL = 0.06;     // fingers that rest this long before lifting have stopped
const UNDECIDED = 6;    // movement before it is clear which way the fingers go

// `distance`: how far the fingers travel from closed to open.
function begin(distance) { return {distance: distance, down: 0, side: 0, ours: undefined, trail: []}; }

// How far open the notch should be, a little more than 1 past the end. null: this movement is not
// for us. undefined: too early to tell.
function move(pull, side, down, time) {
  pull.side += side;
  pull.down += down;
  pull.trail = pull.trail.filter(at => time - at.time < RECENT).concat({time: time, down: pull.down});
  if (pull.ours === undefined && Math.hypot(pull.side, pull.down) >= UNDECIDED)
    pull.ours = pull.down > Math.abs(pull.side);
  return pull.ours === undefined ? undefined : pull.ours ? _share(pull) : null;
}
function _share(pull) {
  const share = Math.max(0, pull.down / pull.distance);
  return share <= 1 ? share : 1 + 0.2 * (1 - Math.exp(1 - share));
}

// The fingers let go: does it open, and how fast is it going, in openings per second?
function end(pull, cancelled, time) {
  if (!pull.ours) return null;
  const first = pull.trail[0], last = pull.trail[pull.trail.length - 1];
  const still = time - last.time > STILL || last.time - first.time < 0.001;
  const speed = still ? 0 : (last.down - first.down) / (last.time - first.time) / pull.distance;
  return {opens: !cancelled && _share(pull) + speed * FLICK > 0.5, speed: speed};
}
