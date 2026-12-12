// 5g: walking through the old village jam spots (between the well and the
// market stalls) from every direction must never leave the golem standing still
// for more than 3 s, in both village states. Also: the player-only wall slide
// rounds an obstacle hit head-on, enemies keep the plain push-out.
import { makeBotWorld } from '../tools/bot/bot';
import type { Entity } from '../src/sim/entity';
import { CAMPS, TERRAIN, WORLD } from '../src/sim/data';
import type { World } from '../src/sim/World';

let bad = 0, n = 0;
const ok = (c: boolean, m: string) => {
  n++;
  console.log(`${c ? 'ok  ' : 'FAIL'} stuck: ${m}`);
  if (!c) bad++;
};

/** Old jam spots (5f device / bot): stall pockets south-east of the village centre. */
const SPOTS = [
  { name: 'kuyu-tezgâh (20,8, -13,6)', x: 20.76, z: -13.55 },
  { name: 'tezgâh cebi (19,0, -12,3)', x: 19.0, z: -12.28 },
  { name: 'kuzey (19,5, -10,4)', x: 19.5, z: -10.4 },
];
const DIRS = 16, STILL_TICKS = 90, MAX_TICKS = 30 * 20;

/** Point along (ux, uz) from the spot standing in the open (0,8 u clear): the farthest within 6 u, else the nearest beyond (the far side of a stall). */
function open(w: World, x: number, z: number, ux: number, uz: number): { x: number; z: number } | null {
  const free = (r: number) => !w.statics!.hits(x + ux * r, z + uz * r, 0.8);
  for (let r = 6; r >= 2.5; r -= 0.5) if (free(r)) return { x: x + ux * r, z: z + uz * r };
  for (let r = 6.5; r <= 16; r += 0.5) if (free(r)) return { x: x + ux * r, z: z + uz * r };
  return null;
}

function emptyWorld(state: 'ruined' | 'clean'): { w: World; p: Entity } {
  const { world, player } = makeBotWorld(7, state, null, WORLD.spawn);
  for (const e of [...world.entities.values()]) if (e.kind === 'enemy') world.entities.delete(e.id);
  return { w: world, p: player };
}

/** Holds the stick toward the goal every tick (re-aimed like a player). Returns the longest still stretch in ticks, and whether it arrived. */
function walk(w: World, p: Entity, from: { x: number; z: number }, to: { x: number; z: number }): { still: number; arrived: boolean } {
  p.pos.x = from.x;
  p.pos.z = from.z;
  w.lastSafe.delete(p.id);
  w.slideMemo.delete(p.id);
  let anchor = { x: p.pos.x, z: p.pos.z, t: 0 }, still = 0;
  for (let t = 1; t <= MAX_TICKS; t++) {
    const dx = to.x - p.pos.x, dz = to.z - p.pos.z, d = Math.hypot(dx, dz);
    if (d < 0.6) return { still, arrived: true };
    w.step([{ type: 'MoveDir', entityId: p.id, x: dx / d, z: dz / d }]);
    if (Math.hypot(p.pos.x - anchor.x, p.pos.z - anchor.z) > 0.15) anchor = { x: p.pos.x, z: p.pos.z, t };
    still = Math.max(still, t - anchor.t);
    if (still > STILL_TICKS) return { still, arrived: false };
  }
  return { still, arrived: false };
}

for (const state of ['ruined', 'clean'] as const) {
  const { w, p } = emptyWorld(state);
  for (const s of SPOTS) {
    let worst = 0, runs = 0;
    const fails: string[] = [];
    for (let a = 0; a < DIRS; a++) {
      const ux = Math.sin((a * 2 * Math.PI) / DIRS), uz = Math.cos((a * 2 * Math.PI) / DIRS);
      const from = open(w, s.x, s.z, -ux, -uz);
      const to = open(w, s.x, s.z, ux, uz);
      if (!from || !to) continue;
      runs++;
      const r = walk(w, p, from, to);
      worst = Math.max(worst, r.still);
      if (r.still > STILL_TICKS || !r.arrived) fails.push(`${(a * 360) / DIRS}° (${r.still} tick, ${r.arrived ? 'vardı' : 'varmadı'})`);
    }
    ok(fails.length === 0, `${state} ${s.name}: ${runs}/${DIRS} yön, en uzun duruş ${(worst / 30).toFixed(2)} sn${fails.length ? ' — ' + fails.join(', ') : ''}`);
  }
}

// Head-on into a lone obstacle: the golem walks around it (wall slide), an enemy pushed the same way stays put.
{
  const { w, p } = emptyWorld('ruined');
  // the well (19.2, -14.4) hit dead centre from the west
  const r = walk(w, p, { x: 14, z: -14.4 }, { x: 21.4, z: -14.4 });
  ok(r.arrived && r.still <= STILL_TICKS, `kuyuya tam karşıdan yürüyen golem etrafından dolanır (en uzun duruş ${(r.still / 30).toFixed(2)} sn)`);
}
{
  const { world: w } = makeBotWorld(7, 'ruined', null, WORLD.spawn);
  const enemy = [...w.entities.values()].find((e) => e.kind === 'enemy')!;
  for (const e of [...w.entities.values()]) if (e.kind === 'enemy' && e !== enemy) w.entities.delete(e.id);
  w.campSleep = false;
  enemy.spawnTicks = 0;
  enemy.ai = undefined as never;
  enemy.pos.x = 16.5;
  enemy.pos.z = -14.4;
  w.lastSafe.delete(enemy.id);
  for (let t = 0; t < 60; t++) {
    enemy.move.dir.x = 1;
    enemy.move.dir.z = 0;
    w.step([]);
  }
  ok(Math.abs(enemy.pos.z + 14.4) < 0.05, `düşman kafa kafaya engelde kaymaz (z ${enemy.pos.z.toFixed(3)}, eski davranış)`);
}

// Aşama 14 (R6): every tree trunk is a sim collider (colliders.json). Around the camps (clearing spread + 12 u)
// the golem walks out through the tree ring in 8 directions, and a free enemy chases a golem standing in the
// trees: neither may stand still for more than 3 s.
{
  for (const c of CAMPS.camps) {
    const { w, p } = emptyWorld('ruined');
    const fails: string[] = [];
    let worst = 0, chaseWorst = 0, runs = 0;
    for (let a = 0; a < 8; a++) {
      const ux = Math.sin((a * Math.PI) / 4), uz = Math.cos((a * Math.PI) / 4);
      const to = open(w, c.x + ux * 18, c.z + uz * 18, ux, uz);
      if (!to || TERRAIN.nearWater(to.x, to.z, 1)) continue; // pond shore: not a tree question
      runs++;
      const r = walk(w, p, { x: c.x, z: c.z }, to);
      worst = Math.max(worst, r.still);
      if (r.still > STILL_TICKS || !r.arrived) fails.push(`yürüme ${a * 45}°`);
      // Chase: the golem stands at `to`, a free enemy starts at the camp centre.
      w.step([{ type: 'MoveDir', entityId: p.id, x: 0, z: 0 }]);
      const e = w.spawnEnemy('warrior', c.x, c.z);
      e.spawnTicks = 0;
      let anchor = { x: e.pos.x, z: e.pos.z, t: 0 }, still = 0, reached = false;
      for (let t = 1; t <= 30 * 15 && !reached; t++) {
        w.step([]);
        p.hp = p.maxHp;
        if (e.attack.windupTicks > 0 || Math.hypot(e.pos.x - p.pos.x, e.pos.z - p.pos.z) < e.attack.range + p.radius + 0.6) reached = true; // in reach: it swings
        if (Math.hypot(e.pos.x - anchor.x, e.pos.z - anchor.z) > 0.15 || e.attack.windupTicks > 0) anchor = { x: e.pos.x, z: e.pos.z, t };
        still = Math.max(still, t - anchor.t);
      }
      chaseWorst = Math.max(chaseWorst, still);
      if (!reached || still > STILL_TICKS) fails.push(`kovalama ${a * 45}° (${reached ? 'ulaştı' : 'ulaşmadı'}, duruş ${(still / 30).toFixed(1)} sn)`);
      w.entities.delete(e.id);
    }
    ok(fails.length === 0, `kamp ${c.id} ağaç halkası: ${runs} yön, golem en uzun duruş ${(worst / 30).toFixed(2)} sn, kovalayan ${(chaseWorst / 30).toFixed(2)} sn${fails.length ? ' — ' + fails.join(', ') : ''}`);
  }
}
console.log(`stuck: ${n - bad}/${n} checks`);

if (bad) process.exit(1);
console.log('stuck: ok');
