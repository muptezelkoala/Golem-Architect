// Static collision (2c): trees/rocks/houses/fences block and slide, water blocks, bridges walk,
// closed road ends and the world border hold, enemies get around a house. Needs public/world/meadow.json (npm run world).
import { readFileSync } from 'node:fs';
import { DEFAULT_LOADOUT, TERRAIN, WORLD } from '../src/sim/data';
import { Simulation } from '../src/sim/Simulation';
import { staticRadius } from '../src/sim/systems/collision';
import { World } from '../src/sim/World';
import { applyVillageState, type WorldLayout } from '../src/world/layout';
import { RouteFollower, STRESS_HALF, STRESS_ROUTE } from '../src/game/stressRoute';

// The village (2d) lives in a per-look layer: test the world as played (clean look; village.test.ts covers the ruined one).
const layout = applyVillageState(JSON.parse(readFileSync(new URL('../public/world/meadow.json', import.meta.url), 'utf8')) as WorldLayout, 'clean');
const fail = (m: string): never => {
  console.log('collision FAIL:', m);
  process.exit(1);
};
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} ${m}`);
  if (!c) process.exit(1);
};

function make(x: number, z: number, seed = 1) {
  const world = new World(seed);
  world.halfSize = WORLD.halfSize;
  world.walkHalf = WORLD.walkHalf ?? WORLD.halfSize;
  world.setColliders(layout.colliders);
  const p = world.spawnPlayer(DEFAULT_LOADOUT, x, z);
  return { world, p, sim: new Simulation(world) };
}
/** Walk in direction (dx, dz) for `sec` seconds; calls `each` every tick. */
function walk(t: ReturnType<typeof make>, dx: number, dz: number, sec: number, each?: () => void) {
  const l = Math.hypot(dx, dz);
  for (let i = 0; i < sec * 30; i++) {
    t.sim.enqueue({ type: 'MoveDir', entityId: t.p.id, x: dx / l, z: dz / l });
    t.sim.step();
    each?.();
  }
}

const g = make(0, 0).world.statics!;
ok(g.count > 500, `${g.count} static shapes loaded (${layout.colliders.circles.length / 3} circles, ${layout.colliders.boxes.length / 6} boxes)`);

// 1) Random walks across the whole map: never inside a collider, never in water, never outside the border.
{
  const t = make(0, 0, 3);
  let bad = 0, travelled = 0, lastX = 0, lastZ = 0;
  for (let leg = 0; leg < 60; leg++) {
    const a = t.world.rng.range(0, Math.PI * 2);
    walk(t, Math.cos(a), Math.sin(a), 6, () => {
      const { x, z } = t.p.pos;
      if (g.hits(x, z, staticRadius(t.p.radius) - 0.06) || TERRAIN.isWater(x, z) || Math.abs(x) > t.world.walkHalf || Math.abs(z) > t.world.walkHalf) bad++;
      travelled += Math.hypot(x - lastX, z - lastZ);
      lastX = x;
      lastZ = z;
    });
  }
  ok(bad === 0, `60 random 6 s legs: ${bad} illegal ticks, ${travelled.toFixed(0)} u walked`);
}

// 2) Every house / well / large rock: walking straight into its centre from 12 u away stops outside it.
{
  let n = 0;
  const places = (WORLD as unknown as { theme: string }).theme ? [] : [];
  void places;
  const b = g.boxes;
  for (let i = 0; i < b.length; i += 6) {
    if (b[i + 2] < 1.2 || b[i + 3] < 1.2) continue; // houses only (gate walls are huge, skip those at the border)
    if (Math.abs(b[i]) > 130 || Math.abs(b[i + 1]) > 130) continue;
    const ang = 0.7 + n;
    const t = make(b[i] + Math.cos(ang) * 12, b[i + 1] + Math.sin(ang) * 12, 5);
    walk(t, -Math.cos(ang), -Math.sin(ang), 8);
    const d = Math.hypot(t.p.pos.x - b[i], t.p.pos.z - b[i + 1]);
    if (d < 1.5 || g.hits(t.p.pos.x, t.p.pos.z, staticRadius(t.p.radius) - 0.06)) fail(`walked into box at (${b[i]}, ${b[i + 1]}), d=${d.toFixed(2)}`);
    n++;
  }
  ok(n >= 4, `${n} houses/long boxes: golem stops outside`);
}

// 3) Sliding: run diagonally into a village fence (a thin box, 2.6 u long): blocked across it, slides along it.
{
  const b = g.boxes;
  let k = -1;
  for (let i = 0; i < b.length; i += 6) if (Math.abs(b[i + 2] - 0.13) < 0.02 && Math.abs(b[i + 3] - 1.3) < 0.05) { k = i; break; }
  if (k < 0) fail('no fence box in the layout');
  else {
    const [fx, fz, , , c, s] = b.slice(k, k + 6);
    const nx = c, nz = s; // across the fence
    const ax = -s, az = c; // along the fence
    const t = make(fx - nx * 1.3, fz - nz * 1.3, 5);
    const side0 = (t.p.pos.x - fx) * nx + (t.p.pos.z - fz) * nz;
    walk(t, nx + ax * 0.5, nz + az * 0.5, 0.45);
    const across = (t.p.pos.x - fx) * nx + (t.p.pos.z - fz) * nz;
    const along = (t.p.pos.x - fx) * ax + (t.p.pos.z - fz) * az;
    ok(Math.sign(across) === Math.sign(side0) && along > 0.4, `fence at (${fx}, ${fz}): stays on its side (${across.toFixed(2)}) and slides along it (${along.toFixed(2)} u)`);
  }
}

// 4) Water: pond and brook block, the bridge is walkable end to end.
{
  const pond = WORLD.terrain.ponds[0];
  const t = make(pond.x + 14, pond.z, 5);
  walk(t, -1, 0, 8);
  ok(!TERRAIN.isWater(t.p.pos.x, t.p.pos.z) && Math.hypot(t.p.pos.x - pond.x, t.p.pos.z - pond.z) > pond.radius * 0.7, `pond: golem stops at the shore (${Math.hypot(t.p.pos.x - pond.x, t.p.pos.z - pond.z).toFixed(1)} u from centre)`);
  const br = TERRAIN.bridges[0];
  const ax = -br.dz, az = br.dx; // river-ish side direction: perpendicular to the road
  // across the river away from the bridge: starts 10 u from the bridge along the bank, walks into the water
  const rv = TERRAIN.rivers[0];
  let idx = 0, best = Infinity;
  for (let i = 0; i < rv.xs.length; i++) {
    const d = Math.hypot(rv.xs[i] - br.x, rv.zs[i] - br.z);
    if (d > 14 && d < best) { best = d; idx = i; }
  }
  const tx = rv.xs[idx], tz = rv.zs[idx];
  const t2 = make(tx + ax * 8, tz + az * 8, 5);
  walk(t2, -ax, -az, 10);
  ok(!TERRAIN.isWater(t2.p.pos.x, t2.p.pos.z), `brook: walking into the water stops at the bank`);
  // bridge: from 9 u before to 9 u after, along the road
  const t3 = make(br.x - br.dx * 9, br.z - br.dz * 9, 5);
  walk(t3, br.dx, br.dz, 7);
  const along = (t3.p.pos.x - br.x) * br.dx + (t3.p.pos.z - br.z) * br.dz;
  ok(along > br.halfLen + 1, `bridge: crossed (ends ${along.toFixed(1)} u past the middle, deck half length ${br.halfLen.toFixed(1)})`);
  // bridge rails: walking sideways from the middle stops at the rail on both sides
  for (const side of [-1, 1]) {
    const t4 = make(br.x, br.z, 5);
    walk(t4, ax * side, az * side, 4);
    const across = Math.abs((t4.p.pos.x - br.x) * ax + (t4.p.pos.z - br.z) * az);
    ok(across < br.halfWid + 0.02, `bridge rail (${side > 0 ? '+' : '-'}): stopped ${across.toFixed(2)} u from the centre line (deck half width ${br.halfWid.toFixed(2)})`);
  }
}

// 4b) Roads are walkable end to end: no fence, rock or rail closes a road (centre line and 1.0 u to either side),
// including the approach to and the crossing of the bridge. Walks waypoint to waypoint along the road polyline.
{
  for (const r of TERRAIN.roads) {
    for (const lane of [0, -0.6, 0.3]) {
      const pt = (i: number): [number, number] => {
        const j = Math.min(r.xs.length - 1, Math.max(0, i));
        const k = Math.min(r.xs.length - 1, j + 1), k0 = Math.max(0, k - 1);
        const dx = r.xs[k] - r.xs[k0], dz = r.zs[k] - r.zs[k0], l = Math.hypot(dx, dz) || 1;
        return [r.xs[j] - (dz / l) * lane, r.zs[j] + (dx / l) * lane];
      };
      // stop 8 u before the closed far end (invisible wall there is tested in 5)
      let last = r.xs.length - 1;
      while (last > 0 && r.s[r.xs.length - 1] - r.s[last] < 8) last--;
      const t = make(...pt(0), 5);
      let wp = 1, stuckTicks = 0, worstStuck = 0, lx = t.p.pos.x, lz = t.p.pos.z;
      for (let tick = 0; tick < 30 * 400 && wp <= last; tick++) {
        const [tx, tz] = pt(wp);
        const dx = tx - t.p.pos.x, dz = tz - t.p.pos.z, d = Math.hypot(dx, dz);
        if (d < 1.2) { wp++; continue; }
        t.sim.enqueue({ type: 'MoveDir', entityId: t.p.id, x: dx / d, z: dz / d });
        t.sim.step();
        if (tick % 15 === 14) {
          stuckTicks = Math.hypot(t.p.pos.x - lx, t.p.pos.z - lz) < 0.5 ? stuckTicks + 15 : 0;
          worstStuck = Math.max(worstStuck, stuckTicks);
          lx = t.p.pos.x;
          lz = t.p.pos.z;
        }
      }
      ok(wp > last && worstStuck < 45, `road ${r.id} lane ${lane}: walked to the end (${wp}/${last}), longest stall ${(worstStuck / 30).toFixed(1)} s`);
    }
  }
}

// 4c) Stress bot: follows STRESS_ROUTE in the stress world (3x the clutter) without long stalls, bridge included.
{
  const sl = JSON.parse(readFileSync(new URL('../public/world/meadow_stress.json', import.meta.url), 'utf8')) as WorldLayout;
  const world = new World(5);
  world.halfSize = STRESS_HALF;
  world.walkHalf = STRESS_HALF;
  world.setColliders(sl.colliders);
  const p = world.spawnPlayer(DEFAULT_LOADOUT, STRESS_ROUTE[0][0], STRESS_ROUTE[0][1]);
  p.moveSpeed = 3.4;
  const sim = new Simulation(world);
  const fol = new RouteFollower(STRESS_ROUTE, 3.4, 30);
  const dir: [number, number] = [0, 0];
  let loops = 0, prevWp = 0, stall = 0, worst = 0, roadSkips = 0, prevSkipped = 0, lx = p.pos.x, lz = p.pos.z, bridgeTicks = 0, tick = 0;
  const br = TERRAIN.bridges[0];
  for (; tick < 30 * 600 && loops < 1; tick++) {
    const wp0 = fol.wp;
    fol.step(p.pos.x, p.pos.z, dir);
    if (fol.skipped !== prevSkipped) {
      prevSkipped = fol.skipped;
      if (wp0 < 28) roadSkips++; // the village + north road + bridge part of the route
    }
    sim.enqueue({ type: 'MoveDir', entityId: p.id, x: dir[0], z: dir[1] });
    sim.step();
    if (fol.wp < prevWp) loops++;
    prevWp = fol.wp;
    if (tick % 30 === 29) {
      stall = Math.hypot(p.pos.x - lx, p.pos.z - lz) < 1 ? stall + 1 : 0;
      worst = Math.max(worst, stall);
      lx = p.pos.x;
      lz = p.pos.z;
    }
    if (Math.hypot(p.pos.x - br.x, p.pos.z - br.z) < br.halfLen) bridgeTicks++;
  }
  ok(loops >= 1 && roadSkips === 0 && bridgeTicks > 60, `stress bot: full route in ${(tick / 30).toFixed(0)} s, bridge legs: ${roadSkips} skipped waypoints, ${(bridgeTicks / 30).toFixed(1)} s on the bridge; dense cross-country legs: ${fol.skipped} skipped, longest stall ${worst} s`);
  ok(fol.skipped <= 4 && worst <= 15, 'stress bot: stuck handling frees it (<= 4 skipped waypoints, no stall > 15 s)');
}

// 5) Closed road ends + border.
{
  for (const r of TERRAIN.roads) {
    const n = r.xs.length;
    const ex = r.xs[n - 1], ez = r.zs[n - 1];
    const dx0 = ex - r.xs[n - 6], dz0 = ez - r.zs[n - 6];
    const dl = Math.hypot(dx0, dz0);
    const t = make(r.xs[n - 7], r.zs[n - 7], 5);
    walk(t, dx0 / dl, dz0 / dl, 14);
    const beyond = (t.p.pos.x - ex) * (dx0 / dl) + (t.p.pos.z - ez) * (dz0 / dl);
    ok(beyond < 1.0 && Math.max(Math.abs(t.p.pos.x), Math.abs(t.p.pos.z)) <= t.world.walkHalf, `road ${r.id}: closed end holds (stopped ${beyond.toFixed(2)} u past the road end)`);
  }
  for (const [dx, dz] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
    const t = make(0, 0, 9);
    walk(t, dx + dz * 0.0, dz, 40);
    ok(Math.max(Math.abs(t.p.pos.x), Math.abs(t.p.pos.z)) <= t.world.walkHalf - t.p.radius + 1e-6, `border (${dx},${dz}): stopped at ${Math.max(Math.abs(t.p.pos.x), Math.abs(t.p.pos.z)).toFixed(2)} <= ${t.world.walkHalf - t.p.radius}`);
  }
}

// 6) Enemy behind a house reaches the player (detour), a spawn inside water is moved to dry land.
{
  const b = g.boxes;
  let hi = -1;
  // a free-standing house: both ends and both side corridors open (no garden fence / neighbour in the way; there is no path finding)
  const open = (x: number, z: number) => !g.hits(x, z, 0.6) && !TERRAIN.isWater(x, z);
  for (let i = 0; i < b.length && hi < 0; i += 6) {
    if (!(b[i + 2] > 1.2 && b[i + 3] > 2.5 && Math.abs(b[i]) < 100 && Math.abs(b[i + 1]) < 100)) continue;
    const [x0, z0, hw0, hd0, c0, s0] = b.slice(i, i + 6);
    // at least one side corridor fully open
    const sideOpen = (side: number) => {
      for (let u = -(hd0 + 4); u <= hd0 + 4; u += 0.5) {
        const v = side * (hw0 + 1.6);
        if (!open(x0 - s0 * u + c0 * v, z0 + c0 * u + s0 * v)) return false;
      }
      return true;
    };
    const free = sideOpen(-1) || sideOpen(1);
    if (free && open(x0 - s0 * (hd0 + 4), z0 + c0 * (hd0 + 4)) && open(x0 + s0 * (hd0 + 4), z0 - c0 * (hd0 + 4))) hi = i;
  }
  if (hi < 0) fail('no house box found');
  const [cx, cz, , hd, c, s] = [b[hi], b[hi + 1], b[hi + 2], b[hi + 3], b[hi + 4], b[hi + 5]];
  const t = make(cx - s * (hd + 4), cz + c * (hd + 4), 7); // player on one end of the house
  t.p.hp = t.p.maxHp = 1e9;
  const e = t.world.spawnEnemy('minion', cx + s * (hd + 4), cz - c * (hd + 4)); // enemy on the other end
  e.spawnTicks = 0;
  let reached = -1;
  for (let i = 0; i < 30 * 25 && reached < 0; i++) {
    t.sim.step();
    if (Math.hypot(e.pos.x - t.p.pos.x, e.pos.z - t.p.pos.z) < 2.2) reached = i;
  }
  ok(reached >= 0, `enemy gets around a house to the player (${reached >= 0 ? (reached / 30).toFixed(1) + ' s' : 'never'})`);
  const pond = WORLD.terrain.ponds[0];
  const t2 = make(0, 0, 7);
  const w = t2.world.spawnEnemy('minion', pond.x, pond.z);
  t2.sim.step();
  ok(!TERRAIN.isWater(w.pos.x, w.pos.z), 'enemy spawned in the pond is moved to dry land');
}

// 6b) Narrow gaps: the golem (r 0.6, body 1.2 wide) passes a 1.0 u gap between two trunks and does not jam on a wall corner.
{
  const mk = (circles: number[], boxes: number[], x: number, z: number) => {
    const world = new World(2);
    world.halfSize = 100;
    world.walkHalf = 100;
    world.setColliders({ circles, boxes });
    const p = world.spawnPlayer(DEFAULT_LOADOUT, x, z);
    return { world, p, sim: new Simulation(world) };
  };
  // two trunks (r 0.1) with 1.0 u clear gap between them, centres 1.2 apart on x, at z = 0
  const t = mk([-0.6, 0, 0.1, 0.6, 0, 0.1], [], 0, -4);
  walk(t, 0, 1, 4);
  ok(t.p.pos.z > 2, `1.0 u gap between trunks: passed (z=${t.p.pos.z.toFixed(2)})`);
  // slightly off-centre and diagonal: still gets through, never stuck inside a trunk
  const t2 = mk([-0.6, 0, 0.1, 0.6, 0, 0.1], [], 0.25, -4);
  let inside = 0;
  walk(t2, -0.2, 1, 4, () => { if (t2.world.statics!.hits(t2.p.pos.x, t2.p.pos.z, staticRadius(t2.p.radius) - 0.06)) inside++; });
  ok(t2.p.pos.z > 2 && inside === 0, `off-centre diagonal through the gap: z=${t2.p.pos.z.toFixed(2)}, ${inside} illegal ticks`);
  // wall (box along x, 6 wide) with a diagonal push: keeps sliding along it
  const t3 = mk([], [0, 0, 30, 0.3, 1, 0], 0, -2);
  walk(t3, 0.5, 1, 3);
  ok(t3.p.pos.x > 1.5 && t3.p.pos.z < -0.2, `wall: diagonal push slides along it (x=${t3.p.pos.x.toFixed(2)}, z=${t3.p.pos.z.toFixed(2)})`);
  // concave corner (two walls): does not teleport or jitter out of the corner
  const t4 = mk([], [0, 0, 30, 0.3, 1, 0, 3, 3, 0.3, 30, 1, 0], -2, -2);
  walk(t4, 1, 1, 3);
  ok(Number.isFinite(t4.p.pos.x) && t4.p.pos.x < 3.3 && t4.p.pos.z < 0, `corner: held without teleport (x=${t4.p.pos.x.toFixed(2)}, z=${t4.p.pos.z.toFixed(2)})`);
}

// 7) Determinism with collisions.
{
  const run = () => {
    const t = make(0, 0, 11);
    for (let leg = 0; leg < 10; leg++) walk(t, Math.cos(leg * 1.3), Math.sin(leg * 1.3), 5);
    return `${t.p.pos.x},${t.p.pos.z}`;
  };
  ok(run() === run(), 'deterministic');
}
console.log('collision: ok');
