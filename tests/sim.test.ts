// Headless simulation check: run a stage with a scripted player and verify
// waves spawn, combat resolves, the stage clears and the run is deterministic.
import { DEFAULT_LOADOUT, LIMBS } from '../src/sim/data';
import { Simulation } from '../src/sim/Simulation';
import { World } from '../src/sim/World';

function run(seed: number, stage: string, strong: boolean) {
  const world = new World(seed);
  const loadout = strong
    ? (Object.fromEntries(LIMBS.filter((l) => l.rarity === 'legendary').map((l) => [l.slot, l.id])) as typeof DEFAULT_LOADOUT)
    : DEFAULT_LOADOUT;
  const p = world.spawnPlayer(loadout);
  world.startStage(stage);
  const sim = new Simulation(world);
  const counts: Record<string, number> = {};
  let ticks = 0;
  while (ticks < 30 * 240) {
    // Bot: walk toward nearest enemy, attack, slam and dodge when hit.
    let tx = 0, tz = 0, best = 1e9;
    for (const e of world.entities.values()) {
      if (e.kind !== 'enemy' || e.deadTicks) continue;
      const d = Math.hypot(e.pos.x - p.pos.x, e.pos.z - p.pos.z);
      if (d < best) { best = d; tx = e.pos.x; tz = e.pos.z; }
    }
    if (best < 1e9) {
      const d = best || 1;
      sim.enqueue({ type: 'MoveDir', entityId: p.id, x: best > 1.8 ? (tx - p.pos.x) / d : 0, z: best > 1.8 ? (tz - p.pos.z) / d : 0 });
      if (best < 3) sim.enqueue({ type: 'Attack', entityId: p.id, targetId: 0 });
      if (best < 3) sim.enqueue({ type: 'UseSkill', entityId: p.id, slot: 0 });
    }
    sim.step();
    ticks++;
    for (const ev of world.events) {
      counts[ev.type] = (counts[ev.type] ?? 0) + 1;
      if (ev.type === 'damage' && ev.target === p.id && p.hp < p.maxHp * 0.4) sim.enqueue({ type: 'Dodge', entityId: p.id });
    }
    if (world.stage?.cleared || p.deadTicks) break;
  }
  return { ticks, seconds: (ticks / 30).toFixed(1), hp: `${p.hp}/${p.maxHp}`, cleared: !!world.stage?.cleared, counts, snapshot: JSON.stringify(world.serialize()).length };
}

const a = run(42, 'meadow_test', true);
const b = run(42, 'meadow_test', true);
console.log('strong:', a);
console.log('deterministic:', JSON.stringify(a) === JSON.stringify(b));
console.log('weak:', run(7, 'meadow_test', false));
console.log('crypt strong:', run(3, 'meadow_test', true));
if (!a.cleared) process.exit(1);
