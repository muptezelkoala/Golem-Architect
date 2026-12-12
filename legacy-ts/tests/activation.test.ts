// World streaming (R1, Aşama 11): camps live only near the golem (activation.json),
// dormant camps keep abstract slots {home, alive, timer} (no enemy objects), timers run
// on the sim clock, hysteresis (no flicker), maxActive, a chaser is put away out of view,
// getMapEnemies from the camp state, kill / XP / quest counts unaffected, snapshots, save.
import { ACTIVATION, CAMPS, DEFAULT_LOADOUT, ENEMIES, QUESTS_BY_ID } from '../src/sim/data';
import { CAMP_CHASE } from '../src/sim/entity';
import { Simulation } from '../src/sim/Simulation';
import { World } from '../src/sim/World';
import { enterRadius, exitRadius } from '../src/sim/systems/camps';
import { syntheticCamps } from '../src/sim/syntheticCamps';
import { getMapEnemies } from '../src/game/mapMarkers';
import { dealDamage } from '../src/sim/systems/combat';
import { makeSave, parseSave, SAVE_VERSION } from '../src/save/save';
import { newQuestLog, questSystem } from '../src/sim/quests';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} activation: ${m}`);
  if (!c) bad++;
};

const def = { ...CAMPS.camps[0], id: 't', members: [{ enemy: 'minion', count: 4 }, { enemy: 'rogue', count: 1 }] };
const mk = (golemAt = 200, defs = [def], streaming = true) => {
  const world = new World(9);
  world.halfSize = world.walkHalf = 400;
  world.campSleep = streaming;
  world.spawnCamps(defs);
  const p = world.spawnPlayer(DEFAULT_LOADOUT, def.x + golemAt, def.z);
  p.hp = p.maxHp = 1e9;
  const sim = new Simulation(world);
  const enemies = () => [...world.entities.values()].filter((e) => e.kind === 'enemy');
  const run = (secs: number, each?: () => void) => {
    for (let i = 0; i < Math.max(1, Math.round(secs * 30)); i++) {
      each?.();
      sim.step();
    }
  };
  return { world, p, sim, enemies, run, camp: world.camps[0] };
};
const at = (p: { pos: { x: number; z: number } }, d: number) => {
  p.pos.x = def.x + d;
  p.pos.z = def.z;
};
const kill = (w: World, p: Parameters<typeof dealDamage>[1], e: Parameters<typeof dealDamage>[2]) => {
  w.events = [];
  dealDamage(w, p, e, 1e6);
  questSystem(w); // the kill's death event through the quest counter, as inside a step
};
const ENTER = enterRadius(), EXIT = exitRadius();

// 1. Radii from activation.json, dormant camp has no enemy objects, entry spawns at home / full health / no events.
{
  ok(ENTER === ACTIVATION.viewDistance + ACTIVATION.margin && EXIT === ENTER + ACTIVATION.hysteresis && ACTIVATION.maxActive === 32, `giriş ${ENTER} u, çıkış ${EXIT} u, üst sınır ${ACTIVATION.maxActive}`);
  const t = mk();
  t.run(0.2);
  ok(!t.camp.active && t.enemies().length === 0 && t.world.entities.size === 1 && t.camp.slots.every((s) => s.alive && s.entityId === 0), 'uzak kamp: yaratık nesnesi yok, 5 yuva canlı (soyut)');
  at(t.p, ENTER - 1);
  let evs = 0;
  t.run(1 / 30, () => (evs += t.world.events.length));
  evs = t.world.events.filter((e) => e.type === 'spawn').length;
  const es = t.enemies();
  ok(t.camp.active && es.length === 5 && evs === 0 && es.every((e) => e.hp === e.maxHp && e.spawnTicks === 0 && Math.hypot(e.pos.x - e.camp!.hx, e.pos.z - e.camp!.hz) < 0.6), 'girişte üyeler ev konumunda, tam can, doğma olayı yok');
}

// 2. Hysteresis: walking back and forth around the entry radius does not flicker.
{
  const t = mk();
  let flips = 0, was = false;
  for (let i = 0; i < 600; i++) {
    at(t.p, ENTER + Math.sin(i / 7) * (ACTIVATION.hysteresis * 0.45));
    t.sim.step();
    if (t.camp.active !== was) flips++;
    was = t.camp.active;
  }
  ok(flips === 1, `giriş sınırında ±${(ACTIVATION.hysteresis * 0.45).toFixed(1)} u salınım: ${flips} geçiş (titreme yok)`);
  at(t.p, (ENTER + EXIT) / 2);
  t.run(1);
  ok(t.camp.active, 'giriş ile çıkış arasında aktif kalır');
  at(t.p, EXIT + 1);
  t.run(1 / 30);
  ok(!t.camp.active && t.enemies().length === 0, `çıkış (${EXIT + 1} u) dışında uyur, nesneler kaldırılır`);
}

// 3. Round trip active -> dormant -> active keeps the dead and their timers (= always-on control).
{
  const respawn = Math.round((def.respawn ?? CAMPS.defaults.respawn) * 30);
  const prep = (streaming: boolean) => {
    const t = mk(6, [def], streaming);
    t.run(0.2);
    kill(t.world, t.p, t.enemies()[0]);
    t.run(2.5); // corpse removed, timer running
    at(t.p, 200);
    return t;
  };
  const a = prep(true), b = prep(false);
  a.run(respawn / 30 / 2);
  b.run(respawn / 30 / 2);
  const da = a.camp.slots.filter((s) => !s.alive), db = b.camp.slots.filter((s) => s.entityId === 0);
  ok(!a.camp.active && da.length === 1 && a.camp.slots.filter((s) => s.alive).length === 4, 'uykuda: 1 ölü yuva, 4 canlı (soyut)');
  ok(da[0].timer === db[0].timer && da[0].timer > 0, `uykuda sayaç sim zamanıyla ilerler (${da[0].timer} = kontrol ${db[0].timer} tick)`);
  at(a.p, ENTER - 1);
  a.run(1 / 30);
  b.run(1 / 30);
  ok(a.enemies().length === 4 && a.camp.slots.filter((s) => s.entityId === 0)[0].timer === b.camp.slots.filter((s) => s.entityId === 0)[0].timer, 'geri gelince ölü hâlâ ölü, sayaç kontrolle aynı');
  const c = prep(true);
  c.run(respawn / 30 + 5);
  ok(c.camp.slots.every((s) => s.alive) && getMapEnemies(c.world).length === 5, 'uykuda süre dolan yuva canlanır (haritada geri gelir)');
  // A corpse at the moment of going dormant: dead with a fresh timer.
  const d = mk(6);
  d.run(0.2);
  kill(d.world, d.p, d.enemies()[0]);
  at(d.p, 200);
  d.run(1 / 30);
  ok(!d.camp.active && d.camp.slots.filter((s) => !s.alive).length === 1 && d.camp.slots.find((s) => !s.alive)!.timer >= respawn - 1, 'uyurken ceset ölü yazılır, sayacı başlar');
  // Cleared camp while dormant: clearedRespawn cap.
  const e = mk(6);
  e.run(0.2);
  for (const m of e.enemies()) kill(e.world, e.p, m);
  at(e.p, 200);
  e.run(1 / 30);
  const cl = Math.round((def.clearedRespawn ?? CAMPS.defaults.clearedRespawn) * 30);
  ok(e.camp.slots.every((s) => !s.alive && s.timer <= cl), `temizlenen kamp uyurken sayaçlar clearedRespawn (${cl}) ile sınırlı`);
}

// 4. maxActive: 12 synthetic camps x 10 around a walking golem, never above the limit, nearest camps first.
{
  const defs = syntheticCamps(12, 0, 0, 140);
  ok(defs.length === 12 && defs.every((c) => c.members.reduce((n, m) => n + m.count, 0) === ACTIVATION.synthetic.membersPerCamp), 'sentetik kamplar: 12 × 10 yaratık');
  const w = new World(3);
  w.halfSize = 150;
  w.walkHalf = 140;
  w.spawnCamps(defs);
  const p = w.spawnPlayer(DEFAULT_LOADOUT, 0, 0);
  p.hp = p.maxHp = 1e9;
  const sim = new Simulation(w);
  let maxAct = 0, maxCamps = 0, wrongOrder = 0;
  for (let i = 0; i < 30 * 60; i++) {
    const a = i / (30 * 60) * Math.PI * 4;
    p.pos.x = Math.cos(a) * 60;
    p.pos.z = Math.sin(a) * 60;
    sim.step();
    const act = [...w.entities.values()].filter((e) => e.kind === 'enemy').length;
    maxAct = Math.max(maxAct, act);
    maxCamps = Math.max(maxCamps, w.camps.filter((c) => c.active).length);
    if (i % 30 === 0) {
      const dist = (c: { x: number; z: number }) => Math.hypot(c.x - p.pos.x, c.z - p.pos.z);
      const actD = w.camps.filter((c) => c.active).map(dist);
      const idleNear = w.camps.filter((c) => !c.active && dist(c) < ENTER - 1).map(dist);
      if (actD.length && idleNear.some((d) => d < Math.min(...actD) - 1 && actD.length * 10 + 10 <= ACTIVATION.maxActive)) wrongOrder++;
    }
  }
  ok(maxAct <= ACTIVATION.maxActive, `60 sn turda aktif yaratık en çok ${maxAct} (sınır ${ACTIVATION.maxActive}), aktif kamp en çok ${maxCamps}`);
  ok(wrongOrder === 0, 'bütçe varken yakın kamp uyumaz (en yakınlar önce)');
}

// 5. A chaser: stays while in view of the golem; golem gone far -> camp put away, the chaser counted alive.
{
  const t = mk(4);
  t.run(2);
  const ch = t.enemies().find((e) => e.camp?.mode === CAMP_CHASE);
  ok(!!ch, 'yakın golem: kovalayan var');
  at(t.p, EXIT + 4);
  ch!.pos.x = t.p.pos.x - 10;
  ch!.pos.z = t.p.pos.z;
  t.run(1 / 30);
  ok(t.camp.active, 'kovalayan golemin görüşündeyken kamp kaldırılmaz (gözde kaybolma yok)');
  at(t.p, 300);
  t.run(1 / 30);
  ok(!t.camp.active && t.enemies().length === 0 && t.camp.slots.every((s) => s.alive), 'golem uzaklaşınca kovalayan kampına döner (kaldırılır, canlı yazılır)');
  at(t.p, ENTER - 1);
  t.run(1 / 30);
  ok(t.enemies().every((e) => Math.hypot(e.pos.x - e.camp!.hx, e.pos.z - e.camp!.hz) < 0.6 && e.camp!.mode !== CAMP_CHASE), 'geri gelince herkes evinde, sakin');
}

// 6. getMapEnemies from the camp state: dormant alive slots at home, the dead not shown, active ones where they stand.
{
  const t = mk(6);
  t.run(0.2);
  kill(t.world, t.p, t.enemies()[0]);
  t.run(2.5);
  const act = getMapEnemies(t.world);
  ok(act.length === 4 && act.every((m) => m.id > 0), 'aktif kamp: 4 canlı nokta, ölü yok');
  at(t.p, 200);
  t.run(1 / 30);
  const dor = getMapEnemies(t.world);
  const homes = t.camp.slots.filter((s) => s.alive);
  ok(dor.length === 4 && dor.every((m) => m.id < 0 && homes.some((s) => s.x === m.x && s.z === m.z) && m.level === ENEMIES[m.defId].level), 'uyuyan kamp: 4 nokta ev konumunda (seviye tanımdan), ölü yuva yok');
  ok(new Set(dor.map((m) => m.id)).size === 4, 'uyuyan noktaların kimlikleri tekil');
}

// 7. Kill / XP / quest counting unchanged by streaming (same fight, streaming on vs off).
{
  QUESTS_BY_ID.set('t_kill_act', { id: 't_kill_act', name: 't', desc: '', giver: null, turnIn: 'elder', objectives: [{ type: 'kill', enemy: null, count: 99 }], rewards: {} });
  const fight = (streaming: boolean) => {
    const t = mk(3, [def], streaming);
    t.p.quests = newQuestLog();
    t.p.quests.q.t_kill_act = { s: 'active', p: [0] }; // Aşama 15: Q1 is a clear objective; a kill quest for the count
    t.run(0.2);
    for (const e of t.enemies().filter((x) => t.world.isAlive(x)).slice(0, 3)) kill(t.world, t.p, e);
    t.run(0.1);
    at(t.p, 300);
    t.run(1);
    at(t.p, 3);
    t.run(0.2);
    for (const e of t.enemies().filter((x) => t.world.isAlive(x)).slice(0, 2)) kill(t.world, t.p, e);
    t.run(0.1);
    return { kills: t.p.quests.q.t_kill_act.p[0], xp: t.p.xp ?? 0, level: t.p.level };
  };
  const on = fight(true), off = fight(false);
  ok(on.kills === 5 && on.kills === off.kills && on.xp === off.xp && on.level === off.level, `görev sayımı ${on.kills}/${off.kills}, XP ${on.xp}/${off.xp} (akış açık/kapalı aynı)`);
}

// 8. Snapshot: dormant camps round-trip, v9 snapshot (sleeping entities) converts, deterministic.
{
  const run = () => {
    const t = mk();
    t.run(5);
    const snap = JSON.stringify(t.world.serialize());
    const back = World.deserialize(JSON.parse(snap));
    return { snap, again: JSON.stringify(back.serialize()), dormant: !back.camps[0].active && back.camps[0].slots.every((s) => s.alive) };
  };
  const a = run(), b = run();
  ok(a.snap === a.again && a.dormant, 'uyuyan kampla anlık görüntü gidiş-dönüş');
  ok(a.snap === b.snap, 'deterministik');
  const old = JSON.parse(a.snap);
  old.version = 9;
  old.camps[0] = { ...old.camps[0], sleptAt: 10, asleep: [{}, {}, {}], wake: 34, sleep: 42 };
  delete old.camps[0].active;
  old.camps[0].slots = old.camps[0].slots.map((s: { alive?: boolean }, i: number) => ({ ...s, alive: undefined, entityId: i < 3 ? 100 + i : 0 }));
  const conv = World.deserialize(old);
  ok(!conv.camps[0].active && conv.camps[0].slots.filter((s) => s.alive).length === 3 && conv.camps[0].slots.every((s) => s.entityId === 0) && !('asleep' in conv.camps[0]), 'v9 anlık görüntü (uyuyan nesneler) soyut yuvalara çevrilir');
}

// 9. Save: camp state is not saved (short timers); version stays 6, v1-v6 open.
{
  const s = makeSave({ level: 2, xp: 0, loadout: { ...DEFAULT_LOADOUT }, x: 0, z: 0 });
  ok(SAVE_VERSION === 12 && !('camps' in s) && !('camps' in s.world) && !('nodes' in s.world), 'kayıt kamp ve düğüm tükenme durumu taşımaz (v11: köy durumu var, kamp yok)');
  for (const v of [1, 2, 3, 4, 5, 6]) {
    const raw: Record<string, unknown> = { ...JSON.parse(JSON.stringify(s)), version: v };
    if (v < 6) delete raw.codex;
    ok(parseSave(JSON.stringify(raw))?.version === SAVE_VERSION, `v${v} kayıt açılır`);
  }
}

// 10. Real camps from the village: nearest within reach active, far ones dormant, limit kept.
{
  const w = new World(4);
  w.halfSize = 150;
  w.spawnCamps();
  const p = w.spawnPlayer(DEFAULT_LOADOUT, 10, -9);
  p.hp = p.maxHp = 1e9;
  const sim = new Simulation(w);
  for (let i = 0; i < 10; i++) sim.step();
  const states = w.camps.map((c) => `${c.id}:${c.active ? 'on' : 'zzz'}(${Math.hypot(c.x - 10, c.z + 9).toFixed(0)}u)`);
  ok(w.camps.every((c) => c.active === Math.hypot(c.x - 10, c.z + 9) < ENTER), `gerçek kamplar köyden: ${states.join(' ')}`);
}

if (bad) process.exit(1);
console.log('activation: ok');
