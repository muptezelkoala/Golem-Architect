// Level bonus (5a) + R7 skills and statuses (Aşama 13): airborne / knockdown / blind, the AI
// obeying them, the four skills, zones, safe-zone refusal, rank multipliers (R13), save v7.
import { TICK_RATE } from '../src/sim/constants';
import { computeStats, DEFAULT_LOADOUT, LEVELS, levelBonus, LIMBS_BY_ID, MAX_LEVEL, SKILLS, SKILLS_BY_ID } from '../src/sim/data';
import { addXp } from '../src/sim/systems/xp';
import { applySkillCommand, dealDamage, rankOf, skillDamage, skillUnlocked } from '../src/sim/systems/combat';
import { blind, isAirborne, isBlind, isDown, knockDown, launch, setAirborne, statusSystem } from '../src/sim/systems/status';
import { aiSystem } from '../src/sim/systems/ai';
import { attackSystem } from '../src/sim/systems/combat';
import { combatBlockedAt, safeZonesOf } from '../src/sim/interact';
import { SAVE_VERSION } from '../src/save/save';
import { STATUS, VILLAGES, skillRank, migrateSkillRanks } from '../src/sim/data';
import { World } from '../src/sim/World';
import { makeSave, parseSave } from '../src/save/save';
import { xpToNext } from '../src/sim/data';

const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} skills: ${m}`);
  if (!c) process.exit(1);
};
const near = (a: number, b: number) => Math.abs(a - b) < 1e-6;

// 1. Level bonus formula (levels.json perLevel × (level − 1)).
{
  ok(Object.keys(levelBonus(1)).every((k) => levelBonus(1)[k as 'maxHp'] === 0), 'level 1: no bonus');
  for (const [k, v] of Object.entries(LEVELS.perLevel)) {
    ok(near(levelBonus(10)[k as 'maxHp']!, (v as number) * 9) && near(levelBonus(MAX_LEVEL)[k as 'maxHp']!, (v as number) * (MAX_LEVEL - 1)), `${k}: +${v} per level (Sv 10 +${(v as number) * 9})`);
  }
  ok(near(levelBonus(999).maxHp!, levelBonus(MAX_LEVEL).maxHp!) && near(levelBonus(-3).maxHp!, 0), 'level clamped to 1..MAX');
}

// 2. Limbs + level summed together; spawn and level-up give the same numbers.
{
  const lo = { ...DEFAULT_LOADOUT, arm_r: 'arm_r_epic', chest: 'chest_rare' };
  const s1 = computeStats(lo, 1), s8 = computeStats(lo, 8);
  const limbDmg = LIMBS_BY_ID.get('arm_r_epic')!.stats.damage!;
  ok(near(s8.damage - s1.damage, levelBonus(8).damage!) && near(s8.maxHp - s1.maxHp, levelBonus(8).maxHp!), 'level 8 adds exactly its bonus on top of the limbs');
  ok(near(computeStats(lo, 8).damage - computeStats(DEFAULT_LOADOUT, 8).damage, limbDmg - LIMBS_BY_ID.get('arm_r_common')!.stats.damage!), 'limb difference is the same at any level');
  const w = new World(1);
  const a = w.spawnPlayer(lo, 0, 0, 0, { level: 8, xp: 0 });
  const b = w.spawnPlayer(lo, 3, 0, 0, { level: 7, xp: 0 });
  addXp(w, b, xpToNext(7));
  ok(b.level === 8 && b.maxHp === a.maxHp && near(b.attack.damage, a.attack.damage) && near(b.armor, a.armor), `level-up 7 -> 8 = spawned at 8 (hp ${a.maxHp}, dmg ${a.attack.damage})`);
  ok(b.hp === b.maxHp, 'level-up refills health (levels.json levelUpHeal)');
}

// 3. Skills: data, locks, damage, statuses, zones.
const arena = (level: number, seed = 7) => {
  const w = new World(seed);
  w.halfSize = 60;
  w.walkHalf = 60;
  const p = w.spawnPlayer(DEFAULT_LOADOUT, 0, 0, 0, { level, xp: 0 });
  p.hp = p.maxHp = 1e6;
  return { w, p };
};
const foe = (w: World, id: string, x: number, z: number) => {
  const e = w.spawnEnemy(id, x, z);
  e.spawnTicks = 0;
  e.hp = e.maxHp = 1e6;
  return e;
};
const secs = (s: number) => Math.round(s * TICK_RATE);
const S = (id: string) => SKILLS_BY_ID.get(id)!;
{
  ok(SKILLS.map((d) => d.id).join() === 'groundSlam,stoneDust,headbutt,quake' && SKILLS.map((d) => d.unlockLevel).join() === '1,5,10,15', 'skills.json: R7 skills, unlock Sv 1/5/10/15');
  ok(SKILLS.every((d) => d.ranks.length >= 1 && d.ranks[0].damage === 1 && d.ranks[0].cooldown === 1), 'every skill has ranks, rank 1 = ×1');
  const { w, p } = arena(4);
  ok(p.skills.every((s, i) => s.cooldownTotal === secs(SKILLS[i].cooldown)), 'cooldown ticks from JSON (rank 1)');
  for (const i of [1, 2, 3]) {
    applySkillCommand(w, p, i);
    ok(p.skills[i].cooldownTicks === 0 && w.zones.length === 0, `locked slot ${i + 1} at Sv 4: refused`);
  }
}

// 3a. Status timers: airborne -> landing -> knocked down -> back to normal; blind runs out.
{
  const { w, p } = arena(1);
  const e = foe(w, 'minion', 3, 0);
  setAirborne(w, e, secs(0.8));
  let peak = 0, landed = -1;
  for (let t = 0; t < secs(0.8); t++) {
    statusSystem(w);
    peak = Math.max(peak, e.lift ?? 0);
    if (landed < 0 && w.events.some((x) => x.type === 'land')) landed = t;
    w.events = [];
  }
  ok(landed === secs(0.8) - 1 && Math.abs(peak - STATUS.airborne.arcHeight) < 0.1 && (e.lift ?? 0) === 0, `airborne ${secs(0.8)} ticks: arc peak ${peak.toFixed(2)} u, then 'land' event`);
  ok(isDown(e) && e.status!.down === secs(STATUS.airborne.landDown), 'landing -> knocked down (status.json landDown)');
  for (let t = 0; t < secs(STATUS.airborne.landDown); t++) statusSystem(w);
  ok(!e.status && !isDown(e), 'knockdown wears off: back to normal (status removed)');
  blind(w, e, secs(3));
  for (let t = 0; t < secs(3) - 1; t++) statusSystem(w);
  ok(isBlind(e), 'blind still on 1 tick before the end');
  statusSystem(w);
  ok(!isBlind(e) && !e.status, 'blind ends after its duration');
  void p;
}

// 3b. The AI obeys statuses: no move / attack in the air or lying; blind wanders slowly, melee misses, ranged holds fire.
{
  const { w, p } = arena(1);
  const m = foe(w, 'warrior', 1.6, 0), r = foe(w, 'mage', 6, 0);
  setAirborne(w, m, 20);
  knockDown(w, r, 20);
  aiSystem(w);
  ok(m.move.dir.x === 0 && m.move.dir.z === 0 && m.attack.windupTicks === 0 && r.attack.windupTicks === 0, 'airborne / knocked down: no move, no windup');
  m.status = r.status = undefined;
  m.lift = 0;
  m.attack.cooldownTicks = 0;
  aiSystem(w);
  ok(m.attack.windupTicks > 0, 'free again: the warrior winds up');
  blind(w, m, 90);
  const hp = p.hp;
  for (let t = 0; t < 40; t++) {
    w.events = [];
    attackSystem(w);
  }
  ok(p.hp === hp, 'blind melee: the started swing misses');
  blind(w, r, 90);
  r.attack.cooldownTicks = 0;
  w.events = [];
  for (let t = 0; t < 60; t++) w.step([]);
  ok(![...w.entities.values()].some((x) => x.kind === 'projectile') && r.attack.windupTicks === 0, 'blind mage: no shot');
  const x0 = m.pos.x, z0 = m.pos.z;
  m.attack.windupTicks = 0;
  aiSystem(w);
  const moved = Math.hypot(m.move.dir.x, m.move.dir.z);
  ok(moved > 0.9 && isBlind(m), 'blind warrior wanders (no target)');
  void x0;
  void z0;
}

// 3c. S1 Yer Vuruşu: area damage + airborne; a knocked-down enemy takes a sure crit.
{
  const { w, p } = arena(1);
  p.attack.critChance = 0;
  const d = S('groundSlam');
  const a = foe(w, 'minion', 2, 0), b = foe(w, 'minion', 0, 3), far = foe(w, 'minion', 9, 0);
  knockDown(w, b, 30);
  w.events = [];
  applySkillCommand(w, p, 0);
  const hits = w.events.filter((e) => e.type === 'damage');
  ok(isAirborne(a) && isAirborne(b) && !isAirborne(far) && far.hp === far.maxHp, `radius ${d.radius} u: both near ones airborne, the far one untouched`);
  ok(a.status!.air === secs(d.airborne!), `airborne ${d.airborne} s`);
  ok(hits.find((h) => h.type === 'damage' && h.target === b.id)?.crit === true && hits.find((h) => h.type === 'damage' && h.target === a.id)?.crit === false, 'knocked-down target: guaranteed crit (crit chance 0)');
  ok(near(skillDamage(p, d), p.attack.damage * d.damageMult), `raw damage = attack × ${d.damageMult}`);
  ok(p.skills[0].cooldownTicks === secs(d.cooldown), `cooldown ${d.cooldown} s`);
}

// 3d. S2 Taş Tozu: owner takes ×0.5 inside, 1 hit / s, blind chance 25 % (seeded).
{
  const { w, p } = arena(5, 11);
  const d = S('stoneDust');
  const es = Array.from({ length: 40 }, (_, i) => foe(w, 'minion', Math.cos(i) * 3, Math.sin(i) * 3));
  for (const e of es) e.attack.damage = 0;
  applySkillCommand(w, p, 1);
  let hits = 0, blinds = 0;
  for (let t = 0; t < secs(d.duration!) + 5; t++) {
    w.step([]);
    hits += w.events.filter((e) => e.type === 'zoneTick').length;
    blinds += w.events.filter((e) => e.type === 'status' && e.status === 'blind').length;
    for (const e of es) e.pos.x = Math.cos(e.id) * 3, (e.pos.z = Math.sin(e.id) * 3);
  }
  ok(hits === d.duration!, `${d.duration} s zone: ${hits} one-second hits (first on the cast tick)`);
  const rate = blinds / (hits * es.length);
  ok(rate > 0.15 && rate < 0.35, `blind per hit ${(rate * 100).toFixed(0)} % (target ${d.blindChance! * 100} %, seed 11)`);
  ok(w.zones.length === 0, 'zone ends');
  // damage reduction: the same hit with / without the zone
  const t = arena(5, 3), u = arena(5, 3);
  const ea = foe(t.w, 'warrior', 1, 0), eb = foe(u.w, 'warrior', 1, 0);
  applySkillCommand(t.w, t.p, 1);
  const h0 = t.p.hp, h1 = u.p.hp;
  t.w.rng.state = u.w.rng.state;
  dealDamage(t.w, ea, t.p, 200, 0);
  dealDamage(u.w, eb, u.p, 200, 0);
  const dz = h0 - t.p.hp, dn = h1 - u.p.hp;
  ok(Math.abs(dz - Math.round(dn * d.damageTaken!)) <= 1, `golem in the dust takes ${dz} instead of ${dn} (×${d.damageTaken})`);
  t.p.pos.x = 30;
  t.w.step([]);
  ok(t.w.zones[0]?.x === t.p.pos.x, 'the dust follows the golem');
}

// 3e. S3 Kafa Darbesi: cone; an airborne enemy is thrown forward, others pushed a little; a wall stops the throw.
{
  const { w, p } = arena(10);
  const d = S('headbutt');
  const up = foe(w, 'minion', 0, 2), flat = foe(w, 'minion', 1, 2.5), behind = foe(w, 'minion', 0, -3);
  setAirborne(w, up, 20);
  p.facing = 0;
  applySkillCommand(w, p, 2);
  ok(up.status!.vz > 0 && Math.abs(up.status!.vx) < 1e-6 && behind.hp === behind.maxHp, 'airborne target in the cone: launched forward; the one behind untouched');
  const flatZ = flat.pos.z;
  const z0 = up.pos.z;
  for (let t = 0; t < secs(STATUS.launch.sec); t++) w.step([]);
  ok(Math.abs(up.pos.z - z0 - d.launch!) < 0.6, `thrown ${(up.pos.z - z0).toFixed(2)} u (launch ${d.launch} u)`);
  ok(flatZ > 2.5 && flatZ < 2.5 + 1.2 && !isAirborne(flat), `grounded target: small push (${(flatZ - 2.5).toFixed(2)} u along the line from the golem)`);
  // A body that does not move (collision pushed it back) stops the throw.
  const t = arena(10);
  const e = foe(t.w, 'minion', 0, 2);
  setAirborne(t.w, e, 20);
  launch(t.w, e, 0, 1, 6);
  statusSystem(t.w);
  e.pos.z = e.status!.pz; // as if a tree pushed it back
  statusSystem(t.w);
  ok(e.status!.vz === 0 && e.status!.vx === 0, 'launch blocked by an obstacle: stops there');
  // Safe zone: never thrown into a village.
  const v = arena(10);
  v.w.safeZones = [{ x: 0, z: 8, r: 3, allowCombatInside: false, id: 'x' } as never];
  const g = foe(v.w, 'minion', 0, 2);
  setAirborne(v.w, g, 20);
  launch(v.w, g, 0, 1, 6);
  for (let i = 0; i < 20; i++) statusSystem(v.w);
  ok(g.pos.z < 8 - 3, `launch stops at the safe zone edge (z ${g.pos.z.toFixed(2)})`);
}

// 3f. S4 Deprem: hits once a second, 1/3 knockdown chance (seeded), fixed where cast.
{
  const { w, p } = arena(15, 21);
  const d = S('quake');
  const es = Array.from({ length: 40 }, (_, i) => foe(w, 'minion', Math.cos(i) * 5, Math.sin(i) * 5));
  for (const e of es) e.attack.damage = 0;
  applySkillCommand(w, p, 3);
  const zx = w.zones[0].x;
  p.pos.x = 20;
  let hits = 0, downs = 0;
  for (let t = 0; t < secs(d.duration!) + 5; t++) {
    w.step([]);
    hits += w.events.filter((e) => e.type === 'zoneTick').length;
    downs += w.events.filter((e) => e.type === 'status' && e.status === 'down').length;
    for (const e of es) e.pos.x = Math.cos(e.id) * 5, (e.pos.z = Math.sin(e.id) * 5);
  }
  ok(hits === d.duration! && zx === 0, `${d.duration} hits, the zone stays where it was cast`);
  const rate = downs / (hits * es.length);
  ok(rate > 0.25 && rate < 0.42, `knockdown per hit ${(rate * 100).toFixed(0)} % (target 33 %, seed 21)`);
  ok(es.every((e) => e.hp < e.maxHp), 'every enemy in the radius took damage');
  ok(p.skills[3].cooldownTicks > secs(d.cooldown) - secs(d.duration!) - 10, `longest cooldown ${d.cooldown} s`);
}

// 3g. Safe zone: skills refused inside (no cooldown, no zone).
{
  const { w, p } = arena(15);
  w.safeZones = safeZonesOf(VILLAGES);
  const v = VILLAGES[0];
  p.pos.x = v.x;
  p.pos.z = v.z;
  ok(combatBlockedAt(w.safeZones, p.pos.x, p.pos.z), 'golem inside the village');
  for (let i = 0; i < 4; i++) applySkillCommand(w, p, i);
  ok(p.skills.every((s) => s.cooldownTicks === 0) && w.zones.length === 0 && w.events.filter((e) => e.type === 'combatBlocked').length === 4, 'all four refused inside, warning events');
}

// 3h. Rank multipliers (R13 groundwork): damage, area, cooldown, duration.
{
  const w = new World(1);
  const p = w.spawnPlayer(DEFAULT_LOADOUT, 0, 0, 0, { level: 20, xp: 0 }, [], {}, { groundSlam: 3, slam: 2, nope: 4 });
  const d = S('groundSlam'), r3 = skillRank(d, 3);
  ok(p.skillRanks!.groundSlam === 3 && !('slam' in p.skillRanks!) && !('nope' in p.skillRanks!), 'ranks: known ids kept (the explicit new id wins over an old alias), unknown dropped');
  ok(near(skillDamage(p, d), p.attack.damage * d.damageMult * r3.damage) && rankOf(p, S('quake')).damage === 1, `rank 3 damage ×${r3.damage}, unranked skill ×1`);
  ok(p.skills[0].cooldownTotal === Math.max(1, Math.round(d.cooldown * r3.cooldown * TICK_RATE)), `rank 3 cooldown ×${r3.cooldown}`);
  const e = foe(w, 'minion', d.radius! * 1.1, 0);
  applySkillCommand(w, p, 0);
  ok(isAirborne(e) && e.status!.air === Math.round(d.airborne! * r3.duration * TICK_RATE), `rank 3 area ×${r3.area} reaches ${(d.radius! * 1.1).toFixed(1)} u, airborne ×${r3.duration}`);
  ok(migrateSkillRanks({ slam: 2, coreBeam: 9 }).groundSlam === 2 && migrateSkillRanks({ coreBeam: 9 }).quake === d.ranks.length, 'old ids -> new ids, rank clamped');
}

// 3i. Determinism: same seed, same skill result.
{
  const a = arena(15), b = arena(15);
  const ta = foe(a.w, 'warrior', 3, 0), tb = foe(b.w, 'warrior', 3, 0);
  for (let i = 0; i < 4; i++) {
    applySkillCommand(a.w, a.p, i);
    applySkillCommand(b.w, b.p, i);
  }
  for (let t = 0; t < 150; t++) {
    a.w.step([]);
    b.w.step([]);
  }
  ok(ta.hp < ta.maxHp && ta.hp === tb.hp && JSON.stringify(a.w.serialize()) === JSON.stringify(b.w.serialize()), 'same seed: same damage, statuses, zones');
}

// 4. Saves: v7 adds skillRanks; v1-v6 load with empty ranks; snapshots map old skill ids.
{
  const v3 = { ...makeSave({ level: 12, xp: 30, loadout: DEFAULT_LOADOUT, inventory: [], materials: { wood: 2 }, x: 0, z: 0 }), version: 3, world: { village: 'clean' } };
  const s = parseSave(JSON.stringify(v3))!;
  ok(SAVE_VERSION === 11 && s.version === 11 && s.golem.level === 12 && s.golem.materials.wood === 2 && Object.keys(s.golem.skillRanks).length === 0, 'v3 save loads as v11 (no ranks = rank 1)');
  const w = new World(1);
  const p = w.spawnPlayer(s.golem.loadout, 0, 0, 0, s.golem, [], {}, s.golem.skillRanks);
  ok([0, 1, 2].every((i) => skillUnlocked(p, i)) && !skillUnlocked(p, 3), 'loaded level 12 golem: skills 1-3 open, 4 locked');
  const v1 = parseSave(JSON.stringify({ version: 1, golem: { level: 6, xp: 1, loadout: DEFAULT_LOADOUT, pos: { x: 0, z: 0 } } }))!;
  ok(v1.version === SAVE_VERSION && v1.golem.level === 6 && v1.golem.inventory.length === 0, 'v1 save still loads (defaults filled)');
  const v7 = parseSave(JSON.stringify(makeSave({ level: 3, xp: 0, loadout: DEFAULT_LOADOUT, x: 0, z: 0, skillRanks: { stoneDust: 2, runeField: 3, bogus: 1 } })))!;
  ok(v7.golem.skillRanks.stoneDust === 2, `v7 ranks round trip (current id wins over the old alias) (${JSON.stringify(v7.golem.skillRanks)})`);
  ok(!('bogus' in v7.golem.skillRanks) && !('runeField' in v7.golem.skillRanks), 'unknown / old ids not kept under their old name');
  // Snapshot v10 (old skill ids) -> v11.
  const snap = JSON.parse(JSON.stringify(w.serialize()));
  snap.version = 10;
  delete snap.zones;
  const pe = snap.entities.find((e: { kind: string }) => e.kind === 'player');
  pe.skills = pe.skills.map((sk: { id: string }, i: number) => ({ ...sk, id: ['slam', 'runeField', 'stoneSkin', 'coreBeam'][i] }));
  pe.guardTicks = 4;
  pe.slowTicks = 2;
  const back = World.deserialize(snap);
  const bp = [...back.entities.values()].find((e) => e.kind === 'player')!;
  ok(bp.skills.map((x) => x.id).join() === 'groundSlam,stoneDust,headbutt,quake' && !('guardTicks' in bp) && back.zones.length === 0, 'v10 snapshot: old skill ids mapped by button order, old fields dropped');
}
