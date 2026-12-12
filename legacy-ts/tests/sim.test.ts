// Headless simulation check: the open world with its encounter packs, a
// scripted player that hunts them down, death + respawn, and determinism.
import { STRESS_HALF, STRESS_ROUTE } from '../src/game/stressRoute';
import { CAMPS, DEFAULT_LOADOUT, LIMBS, TERRAIN, WORLD } from '../src/sim/data';
import { Simulation } from '../src/sim/Simulation';
import { World } from '../src/sim/World';

function run(seed: number, strong: boolean) {
  const world = new World(seed);
  world.halfSize = WORLD.halfSize;
  const loadout = strong
    ? (Object.fromEntries(LIMBS.filter((l) => l.rarity === 'legendary').map((l) => [l.slot, l.id])) as typeof DEFAULT_LOADOUT)
    : DEFAULT_LOADOUT;
  const p = world.spawnPlayer(loadout, WORLD.spawn.x, WORLD.spawn.z);
  world.spawnCamps();
  for (const c of world.camps) c.respawnTicks = 1e9; // this test hunts every pack down
  const total = [...world.entities.values()].filter((e) => e.kind === 'enemy').length;
  const sim = new Simulation(world);
  const counts: Record<string, number> = {};
  let ticks = 0;
  let deaths = 0;
  while (ticks < 30 * 300) {
    let tx = 0, tz = 0, best = 1e9;
    for (const e of world.entities.values()) {
      if (e.kind !== 'enemy' || e.deadTicks) continue;
      const d = Math.hypot(e.pos.x - p.pos.x, e.pos.z - p.pos.z);
      if (d < best) { best = d; tx = e.pos.x; tz = e.pos.z; }
    }
    if (best === 1e9) break; // all packs cleared
    const d = best || 1;
    sim.enqueue({ type: 'MoveDir', entityId: p.id, x: best > 1.8 ? (tx - p.pos.x) / d : 0, z: best > 1.8 ? (tz - p.pos.z) / d : 0 });
    if (best < 3) sim.enqueue({ type: 'Attack', entityId: p.id, targetId: 0 });
    if (best < 3) sim.enqueue({ type: 'UseSkill', entityId: p.id, slot: 0 });
    sim.step();
    ticks++;
    for (const ev of world.events) {
      counts[ev.type] = (counts[ev.type] ?? 0) + 1;
      if (ev.type === 'damage' && ev.target === p.id && p.hp < p.maxHp * 0.4) sim.enqueue({ type: 'Dodge', entityId: p.id });
      if (ev.type === 'playerDied') {
        deaths++;
        sim.enqueue({ type: 'Respawn', entityId: p.id, x: WORLD.respawn.x, z: WORLD.respawn.z });
      }
    }
  }
  const left = [...world.entities.values()].filter((e) => e.kind === 'enemy' && !e.deadTicks).length;
  return { ticks, seconds: (ticks / 30).toFixed(1), enemies: total, left, deaths, counts, snapshot: JSON.stringify(world.serialize()).length };
}

const a = run(42, true);
const b = run(42, true);
console.log('strong:', a);
console.log('deterministic:', JSON.stringify(a) === JSON.stringify(b));
const w = run(7, false);
console.log('weak:', w);
if (a.left !== 0 || JSON.stringify(a) !== JSON.stringify(b)) process.exit(1);
if (w.deaths > 0 && !w.counts.respawn) process.exit(1);

// Respawn: a dead golem comes back at the village with full health.
{
  const world = new World(1);
  const p = world.spawnPlayer(DEFAULT_LOADOUT, 0, 0);
  const sim = new Simulation(world);
  p.hp = 0;
  p.deadTicks = 1;
  sim.enqueue({ type: 'Respawn', entityId: p.id, x: WORLD.respawn.x, z: WORLD.respawn.z });
  sim.step();
  const ok = p.deadTicks === 0 && p.hp === p.maxHp && p.pos.x === WORLD.respawn.x && world.events.some((e) => e.type === 'respawn');
  console.log('respawn:', ok);
  if (!ok) process.exit(1);
}

// ---------------------------------------------------------------- terrain (2b)
{
  const fail = (msg: string) => {
    console.log('terrain FAIL:', msg);
    process.exit(1);
  };
  const H = WORLD.halfSize;
  // Height range and slope: soft hills only, so the iso view is never blocked.
  let lo = Infinity, hi = -Infinity, maxSlope = 0;
  for (let x = -H; x <= H; x += 1.5)
    for (let z = -H; z <= H; z += 1.5) {
      const h = TERRAIN.heightAt(x, z);
      lo = Math.min(lo, h);
      hi = Math.max(hi, h);
      const dx = Math.abs(TERRAIN.heightAt(x + 1, z) - h);
      const dz = Math.abs(TERRAIN.heightAt(x, z + 1) - h);
      if (!TERRAIN.nearWater(x, z, 2.5) && TERRAIN.bridges.every((b) => Math.hypot(x - b.x, z - b.z) > b.halfLen + 4)) maxSlope = Math.max(maxSlope, dx, dz);
    }
  console.log(`terrain: height ${lo.toFixed(2)}..${hi.toFixed(2)}  max land slope ${maxSlope.toFixed(2)}`);
  if (hi > 2.2 || lo < -2.2) fail('height out of range');
  if (maxSlope > 0.3) fail('too steep');
  if (TERRAIN.heightAt(12.3, -4.56) !== TERRAIN.heightAt(12.3, -4.56)) fail('not deterministic');

  const dry = (name: string, x: number, z: number) => {
    if (TERRAIN.isWater(x, z)) fail(`${name} (${x}, ${z}) is in water`);
  };
  dry('spawn', WORLD.spawn.x, WORLD.spawn.z);
  dry('respawn', WORLD.respawn.x, WORLD.respawn.z);
  for (const c of CAMPS.camps) dry(`camp ${c.id}`, c.x, c.z);

  // Every road is dry end to end except where the river runs under the bridge, and ends inside the world.
  for (const r of TERRAIN.roads) {
    for (let i = 0; i < r.xs.length; i++) {
      if (Math.abs(r.xs[i]) > H - 4 || Math.abs(r.zs[i]) > H - 4) fail(`road ${r.id} leaves the world`);
      if (TERRAIN.isWater(r.xs[i], r.zs[i])) fail(`road ${r.id} wades through water at (${r.xs[i].toFixed(1)}, ${r.zs[i].toFixed(1)})`);
    }
  }
  if (TERRAIN.bridges.length !== WORLD.terrain.bridges.length) fail('bridge not found');
  for (const b of TERRAIN.bridges) {
    // Deck is above the water and walkable end to end.
    for (let u = -b.halfLen; u <= b.halfLen; u += 0.5) {
      const y = TERRAIN.heightAt(b.x + b.dx * u, b.z + b.dz * u);
      if (Math.abs(y - b.deckY) > 0.02) fail('bridge deck is not flat');
    }
  }
  // The river runs downhill into the pond.
  for (const rv of TERRAIN.rivers) {
    let prev = Infinity;
    for (let i = 0; i < rv.xs.length; i += 4) {
      const w = TERRAIN.riverLevel(rv, rv.s[i]);
      if (w > prev + 1e-6) fail('river runs uphill');
      prev = w;
    }
  }
  // The stress patrol stays inside its world and on dry ground.
  for (const [x, z] of STRESS_ROUTE) {
    if (Math.abs(x) > STRESS_HALF - 4 || Math.abs(z) > STRESS_HALF - 4) fail(`stress route (${x}, ${z}) leaves the stress world`);
    dry('stress route', x, z);
  }
  // Entities follow the ground: walk a golem across the hills and check y every tick.
  const world = new World(5);
  world.halfSize = H;
  const p = world.spawnPlayer(DEFAULT_LOADOUT, 0, 0);
  const sim = new Simulation(world);
  let seen = 0;
  for (let i = 0; i < 30 * 20; i++) {
    sim.enqueue({ type: 'MoveDir', entityId: p.id, x: 0.6, z: 0.8 });
    sim.step();
    if (Math.abs(p.y - TERRAIN.heightAt(p.pos.x, p.pos.z)) > 0.002) fail('entity y differs from terrain');
    if (Math.abs(p.y) > 0.05) seen++;
  }
  if (seen === 0) fail('golem never left y=0 on hilly ground');
  console.log('terrain: ok (entity y follows the ground)');
}
