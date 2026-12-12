// Collision cost: 32 enemies chase a golem on the 3x-dense stress world; prints ms per tick for the collision pass.
//   npx tsx tests/collision-cost.ts
import { readFileSync } from 'node:fs';
import { DEFAULT_LOADOUT } from '../src/sim/data';
import { Simulation } from '../src/sim/Simulation';
import { World } from '../src/sim/World';
import type { WorldLayout } from '../src/world/layout';
import { STRESS_ROUTE } from '../src/game/stressRoute';

const layout = JSON.parse(readFileSync(new URL('../public/world/meadow_stress.json', import.meta.url), 'utf8')) as WorldLayout;
for (const withStatics of [false, true]) {
  const world = new World(424242);
  world.halfSize = world.walkHalf = 100;
  if (withStatics) world.setColliders(layout.colliders);
  world.profile = { ms: 0, max: 0, ticks: 0 };
  const p = world.spawnPlayer(DEFAULT_LOADOUT, 17, -17);
  const sim = new Simulation(world);
  const kinds = ['minion', 'rogue', 'warrior', 'mage'];
  let wp = 0, idle = 0, px = 0, pz = 0;
  const t0 = performance.now();
  for (let t = 0; t < 30 * 120; t++) {
    p.hp = p.maxHp;
    let [tx, tz] = STRESS_ROUTE[wp];
    if (Math.hypot(tx - p.pos.x, tz - p.pos.z) < 2.5) [tx, tz] = STRESS_ROUTE[(wp = (wp + 1) % STRESS_ROUTE.length)];
    if (t % 30 === 0) { idle = Math.hypot(p.pos.x - px, p.pos.z - pz) < 1 ? idle + 1 : 0; px = p.pos.x; pz = p.pos.z; if (idle >= 3) wp = (wp + 1) % STRESS_ROUTE.length; }
    const d = Math.hypot(tx - p.pos.x, tz - p.pos.z) || 1;
    sim.enqueue({ type: 'MoveDir', entityId: p.id, x: (tx - p.pos.x) / d, z: (tz - p.pos.z) / d });
    sim.enqueue({ type: 'Attack', entityId: p.id, targetId: 0 });
    let alive = 0;
    for (const e of world.entities.values()) if (e.kind === 'enemy' && e.deadTicks === 0) alive++;
    for (; alive < 32; alive++) {
      const a = world.rng.range(0, Math.PI * 2), r = 6 + world.rng.range(0, 6);
      world.spawnEnemy(kinds[alive % 4], Math.max(-96, Math.min(96, p.pos.x + Math.cos(a) * r)), Math.max(-96, Math.min(96, p.pos.z + Math.sin(a) * r))).spawnTicks = 0;
    }
    sim.step();
  }
  const total = performance.now() - t0;
  const pr = world.profile!;
  console.log(`${withStatics ? 'çarpışma AÇIK ' : 'çarpışma kapalı'} (${world.statics?.count ?? 0} şekil): tüm sim ${(total / 3600).toFixed(3)} ms/tick, çarpışma geçişi ${(pr.ms / pr.ticks).toFixed(3)} ms/tick (en uzun ${pr.max.toFixed(2)} ms)`);
}
