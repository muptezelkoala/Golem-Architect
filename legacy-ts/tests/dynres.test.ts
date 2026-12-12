// Dynamic resolution: drops under load, stays put, recovers slowly, does not flicker, respects bounds.
import { COOLDOWN_SEC, DynamicResolution, MIN_RATIO } from '../src/render/DynamicResolution';

const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} dynres: ${m}`);
  if (!c) process.exit(1);
};
/** Run `sec` seconds at a frame rate that depends on the current ratio; returns the number of ratio changes. */
function run(d: DynamicResolution, sec: number, fpsAt: (r: number) => number): number {
  let changes = 0;
  for (let t = 0; t < sec; ) {
    const dt = 1 / fpsAt(d.ratio);
    if (d.update(dt, 60) !== null) changes++;
    t += dt;
  }
  return changes;
}
const d = new DynamicResolution();
d.setMax(0.7);
run(d, 20, () => 60);
ok(d.ratio === 0.7, `full speed keeps the maximum (${d.ratio})`);
run(d, 30, (r) => 30 + r * 20); // slow device: 44 FPS at 0.7, never 60
ok(d.ratio < 0.7 && d.ratio >= MIN_RATIO, `slow device lowers the ratio (${d.ratio})`);
const d2 = new DynamicResolution();
d2.setMax(1.25);
run(d2, 60, (r) => 120 * Math.min(1, 0.5 / (r * r))); // needs r <= 0.8 for 60 fps... settles
const settle = d2.ratio;
const flick = run(d2, 60, (r) => 120 * Math.min(1, 0.5 / (r * r)));
ok(settle < 1.25 && settle >= MIN_RATIO, `settles below the maximum (${settle})`);
ok(flick <= 6, `no flicker once settled (${flick} changes in 60 s)`);
const d3 = new DynamicResolution();
d3.setMax(1);
run(d3, 40, () => 10);
ok(d3.ratio === MIN_RATIO, `lower bound ${MIN_RATIO} (${d3.ratio})`);
run(d3, 60, () => 60);
ok(d3.ratio > MIN_RATIO && d3.ratio <= 1, `recovers with headroom (${d3.ratio})`);
const d4 = new DynamicResolution();
d4.setMax(1);
d4.setEnabled(false);
ok(run(d4, 20, () => 10) === 0 && d4.ratio === 1, 'disabled: never changes');
// Discrete steps, one at a time, a cooldown between changes.
{
  const d5 = new DynamicResolution();
  d5.setMax(1.25);
  const seen: number[] = [];
  let lastT = -99;
  let minGap = 99;
  let t = 0;
  let maxJump = 0;
  for (let i = 0; i < 60 * 120; i++) {
    const dt = 1 / (i % 1200 < 600 ? 25 : 60); // alternating heavy / light minutes
    const prev = d5.level();
    const r = d5.update(dt, 60);
    t += dt;
    if (r !== null) {
      seen.push(r);
      minGap = Math.min(minGap, t - lastT);
      lastT = t;
      maxJump = Math.max(maxJump, Math.abs(d5.level() - prev));
    }
  }
  ok(seen.length > 0 && seen.every((r) => d5.levels.includes(r)), `only discrete levels ${d5.levels.join('/')} (${[...new Set(seen)].join(',')})`);
  ok(maxJump === 1, `one step at a time (max jump ${maxJump})`);
  ok(minGap >= COOLDOWN_SEC - 1e-6, `cooldown >= ${COOLDOWN_SEC} s between changes (min ${minGap.toFixed(2)} s)`);
  ok(d5.levels[0] === 1.25 && d5.levels.every((r) => r >= MIN_RATIO), 'levels start at max, never below MIN_RATIO');
}
