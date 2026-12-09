// Level bonus + skills (5a): formula from levels.json, limbs + level sum,
// each skill's damage / cooldown / effect, locks by level, save migration.
import { TICK_RATE } from '../src/sim/constants';
import { computeStats, DEFAULT_LOADOUT, LEVELS, levelBonus, LIMBS_BY_ID, MAX_LEVEL, SKILLS, SKILLS_BY_ID } from '../src/sim/data';
import { addXp } from '../src/sim/systems/xp';
import { applySkillCommand, dealDamage, skillDamage, skillUnlocked } from '../src/sim/systems/combat';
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

// 3. Skills: data, locks, damage, cooldown, effects.
const arena = (level: number) => {
  const w = new World(7);
  w.halfSize = 60;
  w.walkHalf = 60;
  const p = w.spawnPlayer(DEFAULT_LOADOUT, 0, 0, 0, { level, xp: 0 });
  return { w, p };
};
{
  ok(SKILLS.length === 4 && SKILLS.every((d) => d.cooldown > 0 && d.unlockLevel >= 1), 'skills.json: 4 skills, cooldown and unlock level');
  ok(SKILLS.map((d) => d.unlockLevel).join(',') === '1,5,10,15', 'unlock levels 1, 5, 10, 15');
  const { w, p } = arena(4);
  ok(p.skills.length === 4 && p.skills.every((s, i) => s.cooldownTotal === Math.round(SKILLS[i].cooldown * TICK_RATE)), 'spawned golem: 4 skills, cooldown ticks from JSON');
  ok(skillUnlocked(p, 0) && !skillUnlocked(p, 1) && !skillUnlocked(p, 2) && !skillUnlocked(p, 3), 'level 4: only slot 1 unlocked');
  w.spawnEnemy('warrior', 2, 0);
  for (const i of [1, 2, 3]) {
    w.events = [];
    applySkillCommand(w, p, i);
    ok(p.skills[i].cooldownTicks === 0 && !w.events.some((e) => e.type === 'skill'), `locked slot ${i + 1}: refused, no cooldown, no effect`);
  }
  const q = arena(15).p;
  ok([0, 1, 2, 3].every((i) => skillUnlocked(q, i)), 'level 15: all four unlocked');
}
// Slam: area damage = attack × mult, knockback, cooldown.
{
  const { w, p } = arena(1);
  const d = SKILLS_BY_ID.get('slam')!;
  const e = w.spawnEnemy('warrior', 2, 0);
  const far = w.spawnEnemy('warrior', d.radius! + 3, 5);
  const hp0 = e.hp, farHp = far.hp;
  w.events = [];
  applySkillCommand(w, p, 0);
  const hit = w.events.find((x) => x.type === 'damage' && x.target === e.id) as { amount: number; crit: boolean } | undefined;
  const raw = skillDamage(p, d);
  ok(near(raw, p.attack.damage * d.damageMult), `slam raw damage = attack ${p.attack.damage} × ${d.damageMult}`);
  ok(!!hit && hit.amount >= Math.round(raw * 0.9 * (hit.crit ? p.attack.critMult : 1) - e.armor) - 1 && hit.amount <= Math.round(raw * 1.1 * (hit.crit ? p.attack.critMult : 1) - e.armor) + 1 && e.hp === hp0 - hit.amount, `slam hit ${hit?.amount} (±10 % variance, armor)`);
  ok(far.hp === farHp, 'slam: enemy outside the radius untouched');
  ok(p.skills[0].cooldownTicks === p.skills[0].cooldownTotal, 'slam: cooldown started');
  w.events = [];
  applySkillCommand(w, p, 0);
  ok(!w.events.some((x) => x.type === 'skill'), 'slam during cooldown: refused');
}
// Rune field: damage + slow for its duration.
{
  const { w, p } = arena(5);
  const d = SKILLS_BY_ID.get('runeField')!;
  const e = w.spawnEnemy('minion', 2, 1);
  e.hp = e.maxHp = 10_000;
  applySkillCommand(w, p, 1);
  ok(e.hp < 10_000 && e.slowTicks === Math.round(d.duration! * TICK_RATE) && e.slowMult === d.slow, `rune field: damage + slowed ×${d.slow} for ${d.duration} s`);
  for (let i = 0; i < Math.round(d.duration! * TICK_RATE); i++) w.step([]);
  ok(!e.slowTicks, 'slow wears off after its duration');
}
// Stone skin: heal now, halve incoming damage while it lasts.
{
  const { w, p } = arena(10);
  const d = SKILLS_BY_ID.get('stoneSkin')!;
  const foe = w.spawnEnemy('warrior', 20, 20);
  p.hp = Math.round(p.maxHp * 0.5);
  const before = p.hp;
  applySkillCommand(w, p, 2);
  ok(p.hp - before === Math.round(p.maxHp * d.healPct!), `stone skin heals ${Math.round(d.healPct! * 100)} % (${p.hp - before})`);
  // Same seeded rolls with and without the guard: damage × damageTaken.
  const w2 = new World(7);
  w2.halfSize = w2.walkHalf = 60;
  const p2 = w2.spawnPlayer(DEFAULT_LOADOUT, 0, 0, 0, { level: 10, xp: 0 });
  const foe2 = w2.spawnEnemy('warrior', 20, 20);
  w.rng.state = w2.rng.state = 1234;
  const h1 = p.hp, h2 = p2.hp;
  dealDamage(w, foe, p, 80);
  dealDamage(w2, foe2, p2, 80);
  const g = h1 - p.hp, n = h2 - p2.hp;
  ok(g === Math.max(1, Math.round(n * d.damageTaken!)), `guarded hit ${g} = ${n} × ${d.damageTaken}`);
}
// Core beam: nearest enemy in range, big hit; nothing in range -> not spent.
{
  const { w, p } = arena(15);
  const d = SKILLS_BY_ID.get('coreBeam')!;
  const out = w.spawnEnemy('warrior', d.range! + 4, 0);
  w.events = [];
  applySkillCommand(w, p, 3);
  ok(p.skills[3].cooldownTicks === 0 && out.hp === out.maxHp, 'beam with nothing in range: not spent');
  const t = w.spawnEnemy('warrior', 4, 0);
  t.spawnTicks = 0; // past the spawn animation (not targetable before)
  t.hp = t.maxHp = 10_000;
  applySkillCommand(w, p, 3);
  const dmg = 10_000 - t.hp;
  ok(dmg >= Math.round(skillDamage(p, d) * 0.9 - t.armor) && p.skills[3].cooldownTicks === p.skills[3].cooldownTotal, `beam hits the target for ${dmg} (raw ${skillDamage(p, d).toFixed(1)}), cooldown started`);
  // Determinism: same seed, same beam damage.
  const a = arena(15), b = arena(15);
  const ta = a.w.spawnEnemy('warrior', 4, 0), tb = b.w.spawnEnemy('warrior', 4, 0);
  ta.spawnTicks = tb.spawnTicks = 0;
  applySkillCommand(a.w, a.p, 3);
  applySkillCommand(b.w, b.p, 3);
  ok(ta.hp < ta.maxHp && ta.hp === tb.hp, 'same seed: same skill damage (seeded crit / variance)');
}

// 4. Saves: skills come from the level; v3 (and older) files load unchanged.
{
  const v3 = { ...makeSave({ level: 12, xp: 30, loadout: DEFAULT_LOADOUT, inventory: [], materials: { wood: 2 }, x: 0, z: 0 }), version: 3, world: { village: 'clean' } };
  const s = parseSave(JSON.stringify(v3))!;
  ok(s.version === 6 && s.golem.level === 12 && s.golem.materials.wood === 2, 'v3 save loads (skills need no save field)');
  const w = new World(1);
  const p = w.spawnPlayer(s.golem.loadout, 0, 0, 0, s.golem);
  ok([0, 1, 2].every((i) => skillUnlocked(p, i)) && !skillUnlocked(p, 3), 'loaded level 12 golem: skills 1-3 open, 4 locked');
  const v1 = parseSave(JSON.stringify({ version: 1, golem: { level: 6, xp: 1, loadout: DEFAULT_LOADOUT, pos: { x: 0, z: 0 } } }))!;
  ok(v1.version === 6 && v1.golem.level === 6 && v1.golem.inventory.length === 0, 'v1 save still loads (defaults filled)');
}
