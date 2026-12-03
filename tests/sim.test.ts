// Headless simulation check: the open world with its encounter packs, a
// scripted player that hunts them down, death + respawn, and determinism.
import { DEFAULT_LOADOUT, LIMBS, WORLD } from '../src/sim/data';
import { Simulation } from '../src/sim/Simulation';
import { World } from '../src/sim/World';

function run(seed: number, strong: boolean) {
  const world = new World(seed);
  world.halfSize = WORLD.halfSize;
  const loadout = strong
    ? (Object.fromEntries(LIMBS.filter((l) => l.rarity === 'legendary').map((l) => [l.slot, l.id])) as typeof DEFAULT_LOADOUT)
    : DEFAULT_LOADOUT;
  const p = world.spawnPlayer(loadout, WORLD.spawn.x, WORLD.spawn.z);
  world.spawnEncounters(WORLD.encounters);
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
