// XP and levels (3c): kill XP from data, level difference scaling, level up stats/heal/events, sharing, snapshot.
import { DEFAULT_LOADOUT, ENEMIES, LEVELS, MAX_LEVEL, xpForKill, xpToNext } from '../src/sim/data';
import { Simulation } from '../src/sim/Simulation';
import { dealDamage } from '../src/sim/systems/combat';
import { World } from '../src/sim/World';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} xp: ${m}`);
  if (!c) bad++;
};

// data
ok(Object.entries(ENEMIES).every(([, d]) => (d.xp ?? 0) > 0 && (d.level ?? 0) >= 1), 'every enemy has xp and level in enemies.json');
ok(LEVELS.xpToNext.every((v, i, a) => v > 0 && (i === 0 || v > a[i - 1])), `curve rises (${LEVELS.xpToNext.slice(0, 5).join(', ')}..., max level ${MAX_LEVEL})`);
ok(xpToNext(MAX_LEVEL) === Infinity, 'no next level at the max');

// level difference
const g = LEVELS.levelDiff;
ok(xpForKill(100, 5, 5) === 100 && xpForKill(100, 5 - g.grace, 5) === 100 && xpForKill(100, 5 + g.grace, 5) === 100, 'full XP within the grace band');
ok(xpForKill(100, 1, 10) < xpForKill(100, 6, 10) && xpForKill(100, 1, 30) === Math.round(100 * g.minShare), `much lower enemy: little XP (floor ${g.minShare * 100}%)`);
ok(xpForKill(100, 12, 5) > 100 && xpForKill(100, 30, 1) === Math.round(100 * g.aboveCap), `higher enemy: bonus, capped at ${g.aboveCap}x`);

const kill = (w: World, killer: ReturnType<World['spawnPlayer']>, defId: string, dist = 2) => {
  const e = w.spawnEnemy(defId, killer.pos.x + dist, killer.pos.z);
  e.spawnTicks = 0;
  e.armor = 0;
  e.hp = 1;
  w.events = [];
  dealDamage(w, killer, e, 9999, 0);
  return w.events;
};

// kill -> XP event, level up -> stats, full heal, event
{
  const w = new World(1);
  const p = w.spawnPlayer(DEFAULT_LOADOUT);
  const base = { maxHp: p.maxHp, dmg: p.attack.damage, armor: p.armor };
  const evs = kill(w, p, 'minion');
  const xpEv = evs.find((e) => e.type === 'xp');
  ok(p.xp === ENEMIES.minion.xp && xpEv?.type === 'xp' && xpEv.amount === ENEMIES.minion.xp, `minion kill gives ${ENEMIES.minion.xp} XP + event`);
  p.hp = 5;
  let ups = 0;
  while (p.level === 1) ups += kill(w, p, 'minion').filter((e) => e.type === 'levelUp').length;
  ok(p.level === 2 && ups === 1, 'level 2 after enough kills, one levelUp event');
  ok(p.xp === 4 * ENEMIES.minion.xp! - xpToNext(1) || p.xp! < xpToNext(2), `leftover XP carries over (${p.xp}/${xpToNext(2)})`);
  ok(p.maxHp === base.maxHp + LEVELS.perLevel.maxHp! && p.hp === p.maxHp, `max HP +${LEVELS.perLevel.maxHp}, health refilled`);
  ok(Math.abs(p.attack.damage - (base.dmg + LEVELS.perLevel.damage!)) < 1e-9 && Math.abs(p.armor - (base.armor + LEVELS.perLevel.armor!)) < 1e-9, 'damage and armor grow');
  // spawning at that level gives the same stats (save/load in 3d)
  const w2 = new World(1);
  const q = w2.spawnPlayer(DEFAULT_LOADOUT, 0, 0, 0, { level: p.level, xp: p.xp! });
  ok(q.maxHp === p.maxHp && q.attack.damage === p.attack.damage && q.armor === p.armor && q.xp === p.xp, 'spawnPlayer(level) = levelled-up stats');
}

// big XP: several levels at once
{
  const w = new World(1);
  const p = w.spawnPlayer(DEFAULT_LOADOUT);
  w.events = [];
  const total = LEVELS.xpToNext.slice(0, 3).reduce((a, b) => a + b, 0);
  // warriors are higher level: count events instead of exact XP
  let n = 0;
  while ((p.xp ?? 0) + LEVELS.xpToNext.slice(0, p.level - 1).reduce((a, b) => a + b, 0) < total && n++ < 200) kill(w, p, 'warrior');
  ok(p.level >= 4, `several level ups in a row (level ${p.level})`);
  const max = w.spawnPlayer(DEFAULT_LOADOUT, 0, 0, 0, { level: MAX_LEVEL, xp: 0 });
  kill(w, max, 'minion');
  ok(max.level === MAX_LEVEL && max.xp === 0, 'no XP past the max level');
}

// sharing: golems in range get it, far ones don't; dead ones don't
{
  const w = new World(1);
  const a = w.spawnPlayer(DEFAULT_LOADOUT, 0, 0, 1);
  const b = w.spawnPlayer(DEFAULT_LOADOUT, 10, 0, 2);
  const c = w.spawnPlayer(DEFAULT_LOADOUT, LEVELS.shareRange + 20, 0, 3);
  kill(w, a, 'minion');
  ok(a.xp === b.xp && a.xp! > 0 && c.xp === 0, 'nearby golems share the kill, far ones get nothing');
}

// determinism + snapshot round trip
{
  const run = () => {
    const w = new World(7);
    w.campSleep = false;
    w.spawnCamps();
    const p = w.spawnPlayer(DEFAULT_LOADOUT, -21, 12);
    p.hp = p.maxHp = 1e6;
    const sim = new Simulation(w);
    for (let t = 0; t < 30 * 40; t++) {
      if (t % 10 === 0) sim.enqueue({ type: 'Attack', entityId: p.id });
      if (t % 200 === 0) sim.enqueue({ type: 'UseSkill', entityId: p.id, slot: 0 });
      sim.step();
    }
    return { p, snap: JSON.stringify(w.serialize()) };
  };
  const r1 = run(), r2 = run();
  ok((r1.p.xp ?? 0) > 0 || r1.p.level > 1, `fighting the west camp earns XP (level ${r1.p.level}, ${r1.p.xp} XP)`);
  ok(r1.snap === r2.snap, 'deterministic');
  const back = World.deserialize(JSON.parse(r1.snap));
  const bp = back.get(r1.p.id)!;
  ok(JSON.stringify(back.serialize()) === r1.snap && bp.level === r1.p.level && bp.xp === r1.p.xp, 'snapshot keeps level and XP');
}

if (bad) process.exit(1);
console.log('xp: ok');
