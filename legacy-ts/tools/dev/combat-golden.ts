// Combat golden data for the Godot port (Aşama 23): fixed-seed TS sim scenarios, recorded step by step, so the
// Godot headless test (godot/tests/test_combat_golden.gd) can check its port gives the same numbers.
//   npx tsx tools/dev/combat-golden.ts   -> docs/golden/combat.json
// Reads only src/ (TS game code unchanged). Integers must match exactly, decimals within 1e-6.
//   duels     golem Sv1/5/10/15 (common/rare/epic/legendary limbs) × each enemy: golem attacks every tick
//   skills    each skill at rank 1 and 3 on a 5-enemy cluster (+ combos: slam→headbutt, quake→slam)
//   chances   blind (Taş Tozu) and knockdown (Deprem) rolls: 50 rooted enemies × 20 zone hits
//   drops     loot tables, 10k rolls per enemy type (+ gold amounts by hash)
//   camps     dormant ↔ active camp transitions with a fight in between
//   math      Math.hypot / atan2 / sin / cos samples (libm parity check)
import { mkdirSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { World } from '../../src/sim/World';
import { CAMPS, ENEMIES, LIMBS, SKILLS, TERRAIN, WORLD, type Loadout } from '../../src/sim/data';
import type { Command } from '../../src/sim/commands';
import type { Entity } from '../../src/sim/entity';
import { rollDrop } from '../../src/sim/systems/loot';
import { goldFor } from '../../src/sim/economy';
import { Rng } from '../../src/sim/rng';

const ROOT = resolve(import.meta.dirname, '../..');
const OUT = join(ROOT, 'docs/golden');
mkdirSync(OUT, { recursive: true });

const TIERS = ['common', 'rare', 'epic', 'legendary'];
const LEVELS = [1, 5, 10, 15];
const TYPES = ['minion', 'rogue', 'warrior', 'mage'];
const loadoutOf = (tier: string): Loadout => {
  const out: Record<string, string> = {};
  for (const l of LIMBS) if (l.id.endsWith('_' + tier)) out[l.slot] = l.id;
  return out as Loadout;
};
const r6 = (v: number) => Math.round(v * 1e6) / 1e6;

// A dry open spot inside the default 40 u arena: every point within 12 u is land.
function dryCenter(): { x: number; z: number } {
  for (let ring = 0; ring < 30; ring++)
    for (let k = 0; k < Math.max(1, ring * 8); k++) {
      const a = (k / Math.max(1, ring * 8)) * Math.PI * 2;
      const x = Math.round(Math.cos(a) * ring * 2), z = Math.round(Math.sin(a) * ring * 2);
      if (Math.abs(x) > 24 || Math.abs(z) > 24) continue;
      let ok = true;
      for (let r = 0; r <= 12 && ok; r += 1)
        for (let j = 0; j < 24 && ok; j++) if (TERRAIN.isWater(x + Math.cos((j / 24) * Math.PI * 2) * r, z + Math.sin((j / 24) * Math.PI * 2) * r)) ok = false;
      if (ok) return { x, z };
    }
  throw new Error('no dry center');
}
const C = dryCenter();

type Rec = Record<string, unknown>;
const ATTACK = (id: number): Command => ({ type: 'Attack', entityId: id });

function damageLog(w: World, ids: Map<number, number>, out: number[][]): void {
  for (const ev of w.events) if (ev.type === 'damage') out.push([w.tick, ids.get(ev.target) ?? -1, ev.amount, ev.crit ? 1 : 0]);
}

// --- duels ---
const duels: Rec[] = [];
for (let li = 0; li < LEVELS.length; li++)
  for (const type of TYPES) {
    const w = new World(101 + li);
    const p = w.spawnPlayer(loadoutOf(TIERS[li]), C.x, C.z, 0, { level: LEVELS[li], xp: 0 });
    const e = w.spawnEnemy(type, C.x + 3, C.z);
    const ids = new Map([[p.id, 0], [e.id, 1]]);
    const dmg: number[][] = [];
    const drops: (string | number)[][] = [];
    let kill = -1;
    for (let t = 0; t < 1800; t++) {
      w.step([ATTACK(p.id)]);
      damageLog(w, ids, dmg);
      for (const ev of w.events) if (ev.type === 'drop') drops.push([ev.material, ev.count, r6(ev.x), r6(ev.z)]);
      if (e.deadTicks > 0 || p.deadTicks > 0) {
        kill = w.tick;
        break;
      }
    }
    duels.push({
      level: LEVELS[li], tier: TIERS[li], enemy: type, killTick: kill, winner: e.deadTicks > 0 ? 'golem' : p.deadTicks > 0 ? 'enemy' : 'none',
      golemHits: dmg.filter((d) => d[1] === 1).length, enemyHits: dmg.filter((d) => d[1] === 0).length,
      golemHp: p.hp, xp: p.xp ?? 0, level2: p.level, damage: dmg, drops, rng: w.rng.state, lootRng: w.lootRng.state,
      golem: [r6(p.pos.x), r6(p.pos.z), r6(p.facing)], enemyPos: [r6(e.pos.x), r6(e.pos.z)],
    });
  }

// --- skills on a 5-enemy cluster ---
function cluster(seed: number, type = 'minion', n = 5, r = 2.5): { w: World; p: Entity; foes: Entity[]; ids: Map<number, number> } {
  const w = new World(seed);
  const p = w.spawnPlayer(loadoutOf('common'), C.x, C.z, 0, { level: 20, xp: 0 });
  const foes: Entity[] = [];
  for (let i = 0; i < n; i++) {
    const a = (i / n) * Math.PI * 2;
    const e = w.spawnEnemy(type, C.x + Math.cos(a) * r, C.z + Math.sin(a) * r);
    e.spawnTicks = 0;
    foes.push(e);
  }
  const ids = new Map<number, number>([[p.id, 0]]);
  foes.forEach((e, i) => ids.set(e.id, i + 1));
  return { w, p, foes, ids };
}
const slotOf = (id: string) => SKILLS.findIndex((s) => s.id === id);
const skills: Rec[] = [];
const plans: { name: string; rank: number; casts: [number, string][] }[] = [];
for (const s of SKILLS) for (const rank of [1, 3]) plans.push({ name: s.id, rank, casts: [[0, s.id]] });
plans.push({ name: 'slam_headbutt', rank: 1, casts: [[0, 'groundSlam'], [4, 'headbutt']] });
plans.push({ name: 'quake_slam', rank: 1, casts: [[0, 'quake'], [40, 'groundSlam']] });
plans.push({ name: 'dust_shield', rank: 1, casts: [[0, 'stoneDust']] });
for (const [pi, plan] of plans.entries()) {
  const { w, p, foes, ids } = cluster(202 + pi, plan.name === 'dust_shield' ? 'warrior' : 'minion');
  p.skillRanks = Object.fromEntries(SKILLS.map((s) => [s.id, plan.rank]));
  // skill cooldowns follow the ranks (as at spawn with these ranks)
  const dmg: number[][] = [];
  const status: Record<string, number> = {};
  let deaths = 0;
  for (let t = 0; t < 150; t++) {
    const cmds: Command[] = plan.casts.filter(([at]) => at === t).map(([, id]) => ({ type: 'UseSkill', entityId: p.id, slot: slotOf(id) }));
    w.step(cmds);
    damageLog(w, ids, dmg);
    for (const ev of w.events) {
      if (ev.type === 'status') status[ev.status] = (status[ev.status] ?? 0) + 1;
      if (ev.type === 'land') status.land = (status.land ?? 0) + 1;
      if (ev.type === 'death') deaths++;
    }
  }
  skills.push({
    name: plan.name, rank: plan.rank, damage: dmg, status, deaths, golemHp: p.hp, rng: w.rng.state,
    foes: foes.map((e) => [r6(e.pos.x), r6(e.pos.z), e.hp, e.deadTicks > 0 ? 1 : 0]),
  });
}

// --- blind / knockdown chances (zones on 50 rooted enemies, 20 hits) ---
function chance(seed: number, kind: 'dustField' | 'quake'): Rec {
  const w = new World(seed);
  const p = w.spawnPlayer(loadoutOf('common'), C.x, C.z, 0, { level: 1, xp: 0 });
  p.hp = p.maxHp = 1e9;
  for (let i = 0; i < 50; i++) {
    const a = i * 2.39996, r = 1.2 + (i % 5) * 0.9;
    const e = w.spawnEnemy('warrior', C.x + Math.cos(a) * r, C.z + Math.sin(a) * r);
    e.spawnTicks = 0;
    e.moveSpeed = 0;
    e.maxHp = e.hp = 1e9;
  }
  const dust = kind === 'dustField';
  w.zones.push({
    owner: p.id, team: p.team, skill: dust ? 'stoneDust' : 'quake', kind, x: p.pos.x, z: p.pos.z, r: 9, follow: dust,
    ticks: 600, next: 0, damage: 0, damageTaken: 1, blindTicks: 90, blindChance: dust ? 0.25 : 0, downTicks: 45, downChance: dust ? 0 : 0.3333,
  });
  let rolls = 0, hits = 0;
  for (let t = 0; t < 600; t++) {
    w.step([]);
    for (const ev of w.events) {
      if (ev.type === 'zoneTick') for (const o of w.entities.values()) if (o.kind === 'enemy' && Math.hypot(o.pos.x - ev.x, o.pos.z - ev.z) - o.radius <= ev.radius) rolls++;
      if (ev.type === 'status' && ev.status === (dust ? 'blind' : 'down')) hits++;
    }
  }
  return { kind, rolls, hits, rate: r6(hits / Math.max(1, rolls)), rng: w.rng.state };
}
const chances = [chance(303, 'dustField'), chance(304, 'quake')];

// --- drop tables, 10k rolls each ---
const drops: Rec[] = [];
for (const type of TYPES) {
  const w = new World(404);
  const e = w.spawnEnemy(type, C.x, C.z);
  const count: Record<string, number> = {};
  const stacks: Record<string, number> = {};
  for (let i = 0; i < 10000; i++) {
    w.events = [];
    w.pickups = [];
    rollDrop(w, e);
    for (const ev of w.events) if (ev.type === 'drop') {
      count[ev.material] = (count[ev.material] ?? 0) + ev.count;
      stacks[ev.material] = (stacks[ev.material] ?? 0) + 1;
    }
  }
  let gold = 0;
  for (let i = 0; i < 10000; i++) gold += goldFor(type, i + 1, i * 7);
  drops.push({ enemy: type, count, stacks, gold, lootRng: w.lootRng.state });
}

// --- camps: dormant <-> active with a fight ---
function campRun(): Rec {
  const w = new World(505);
  w.halfSize = WORLD.halfSize;
  w.walkHalf = WORLD.walkHalf ?? 0;
  const west = CAMPS.camps.find((c) => c.id === 'west')!;
  const far = { x: west.x, z: west.z + 60 }, near = { x: west.x + 1, z: west.z + 6 };
  const p = w.spawnPlayer(loadoutOf('rare'), far.x, far.z, 0, { level: 5, xp: 0 });
  w.spawnCamps(CAMPS.camps);
  const plan: [number, { x: number; z: number } | null][] = [[30, far], [90, near], [360, far], [120, near]];
  const snaps: number[][] = [];
  for (const [ticks, at] of plan) {
    if (at) {
      p.pos.x = at.x;
      p.pos.z = at.z;
    }
    for (let t = 0; t < ticks; t++) {
      w.step(at === near ? [ATTACK(p.id)] : []);
      if (w.tick % 10 === 0) {
        const row: number[] = [w.tick, w.entities.size, p.hp];
        for (const c of w.camps) {
          let alive = 0, timers = 0;
          for (const s of c.slots) {
            const e = s.entityId ? w.entities.get(s.entityId) : undefined;
            if (s.entityId ? !!e && w.isAlive(e) : s.alive) alive++;
            timers += s.timer;
          }
          row.push(c.active ? 1 : 0, alive, timers);
        }
        snaps.push(row);
      }
    }
  }
  return { snaps, rng: w.rng.state, lootRng: w.lootRng.state };
}

// --- libm parity samples ---
function mathSamples(): Rec {
  const r = new Rng(9);
  const out: number[][] = [];
  for (let i = 0; i < 400; i++) {
    const a = (r.next() - 0.5) * 80, b = (r.next() - 0.5) * 80;
    out.push([a, b, Math.hypot(a, b), Math.atan2(a, b), Math.sin(a), Math.cos(b)]);
  }
  return { samples: out };
}

const golden = {
  _doc: 'Aşama 23 combat golden (tools/dev/combat-golden.ts). Godot: godot/tests/test_combat_golden.gd.',
  center: C, enemies: Object.fromEntries(TYPES.map((t) => [t, { hp: ENEMIES[t].hp, damage: ENEMIES[t].attack.damage }])),
  duels, skills, chances, drops, camps: campRun(), math: mathSamples(),
};
writeFileSync(join(OUT, 'combat.json'), JSON.stringify(golden));
console.log(`combat golden: center ${C.x},${C.z}; ${duels.length} duels, ${skills.length} skill runs, ${chances.length} chance runs, ${drops.length} drop tables -> docs/golden/combat.json`);
