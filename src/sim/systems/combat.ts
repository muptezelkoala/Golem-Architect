import { DT, TICK_RATE } from '../constants';
import { SKILLS_BY_ID, type SkillDef } from '../data';
import type { Entity } from '../entity';
import { angleDelta, quantize } from '../math';
import { combatBlockedAt, zoneAt } from '../interact';
import type { World } from '../World';
import { grantKillXp } from './xp';
import { rollDrop } from './loot';

/** Player auto-targets the nearest enemy within this distance. */
const AUTO_TARGET_RANGE = 7;

function nearestEnemy(world: World, from: Entity, maxDist: number): Entity | null {
  let best: Entity | null = null;
  let bestD = maxDist;
  for (const o of world.entities.values()) {
    if (o.team === from.team || !world.isAlive(o) || o.spawnTicks > 0) continue;
    const d = Math.hypot(o.pos.x - from.pos.x, o.pos.z - from.pos.z) - o.radius;
    if (d < bestD) {
      bestD = d;
      best = o;
    }
  }
  return best;
}

export function applyAttackCommand(world: World, e: Entity): void {
  const a = e.attack;
  if (a.cooldownTicks > 0 || a.windupTicks > 0 || e.dodge.activeTicks > 0) return;
  if (refuseInZone(world, e)) return;
  const t = nearestEnemy(world, e, AUTO_TARGET_RANGE);
  if (t) e.facing = quantize(Math.atan2(t.pos.x - e.pos.x, t.pos.z - e.pos.z));
  a.windupTicks = a.windupTotal;
  a.cooldownTicks = a.cooldownTotal;
  world.events.push({ type: 'windup', id: e.id, ticks: a.windupTotal, x: e.pos.x, z: e.pos.z, facing: e.facing });
}

/** Golem in a no-combat safe zone (5e): the command is refused (event for the HUD warning). */
function refuseInZone(world: World, e: Entity): boolean {
  if (e.kind !== 'player' || !combatBlockedAt(world.safeZones, e.pos.x, e.pos.z)) return false;
  world.events.push({ type: 'combatBlocked', id: e.id });
  return true;
}

/** Is skill `slot` unlocked for this golem (skills.json unlockLevel)? */
export function skillUnlocked(e: Entity, slot: number): boolean {
  const def = SKILLS_BY_ID.get(e.skills[slot]?.id ?? '');
  return !!def && e.level >= def.unlockLevel;
}

/** Raw damage of a skill hit before crit / variance / armor: attack damage × damageMult. */
export const skillDamage = (e: Entity, def: SkillDef): number => e.attack.damage * def.damageMult;

const ticks = (sec = 0) => Math.max(1, Math.round(sec * TICK_RATE));

/**
 * Use skill `slot` (skills.json, button order). Refused while locked, cooling
 * down or dashing; a beam with nothing in range is not spent. Crits and damage
 * variance come from world.rng (seeded), like normal hits.
 */
export function applySkillCommand(world: World, e: Entity, slot: number): void {
  const s = e.skills[slot];
  const def = s ? SKILLS_BY_ID.get(s.id) : undefined;
  if (!s || !def || s.cooldownTicks > 0 || e.dodge.activeTicks > 0 || e.level < def.unlockLevel) return;
  if (refuseInZone(world, e)) return;
  switch (def.kind) {
    case 'slam':
    case 'slowField': {
      // Around the golem: damage (+ knockback / slow) to every enemy in the radius.
      const r = def.radius ?? 3;
      s.cooldownTicks = s.cooldownTotal;
      world.events.push({ type: 'skill', id: e.id, skill: s.id, kind: def.kind, x: e.pos.x, z: e.pos.z, radius: r });
      for (const o of world.entities.values()) {
        if (o.team === e.team || !world.isAlive(o)) continue;
        if (Math.hypot(o.pos.x - e.pos.x, o.pos.z - e.pos.z) - o.radius > r) continue;
        if (def.kind === 'slowField') {
          o.slowTicks = ticks(def.duration);
          o.slowMult = def.slow ?? 0.5;
        }
        if (def.damageMult > 0) dealDamage(world, e, o, skillDamage(e, def), def.knockback ?? 0);
      }
      break;
    }
    case 'guard': {
      s.cooldownTicks = s.cooldownTotal;
      e.guardTicks = ticks(def.duration);
      e.guardMult = def.damageTaken ?? 1;
      const heal = Math.min(e.maxHp - e.hp, Math.round(e.maxHp * (def.healPct ?? 0)));
      e.hp += heal;
      world.events.push({ type: 'skill', id: e.id, skill: s.id, kind: def.kind, x: e.pos.x, z: e.pos.z, radius: e.radius * 2.6, heal });
      break;
    }
    case 'beam': {
      const t = nearestEnemy(world, e, def.range ?? 6);
      if (!t) return; // nothing in reach: not spent
      s.cooldownTicks = s.cooldownTotal;
      e.facing = quantize(Math.atan2(t.pos.x - e.pos.x, t.pos.z - e.pos.z));
      world.events.push({ type: 'skill', id: e.id, skill: s.id, kind: def.kind, x: e.pos.x, z: e.pos.z, radius: 0.8, tx: t.pos.x, tz: t.pos.z });
      dealDamage(world, e, t, skillDamage(e, def), def.knockback ?? 0);
      break;
    }
  }
}

/** Roll damage, apply armor, knock back, emit events. */
export function dealDamage(world: World, src: Entity, target: Entity, raw: number, knockback = 0.35): void {
  if (!world.isAlive(target)) return;
  if (target.dodge.activeTicks > 0) return; // i-frames while dashing
  if (target.kind === 'player' && src.kind !== 'player' && world.safeZones.length && zoneAt(world.safeZones, target.pos.x, target.pos.z) >= 0) return; // village safe zone (5d)
  const crit = src.attack.critChance > 0 && world.rng.next() < src.attack.critChance;
  const variance = 0.9 + world.rng.next() * 0.2;
  let amount = Math.max(1, Math.round(raw * variance * (crit ? src.attack.critMult : 1) - target.armor));
  if ((target.guardTicks ?? 0) > 0) amount = Math.max(1, Math.round(amount * (target.guardMult ?? 1))); // Taş Kabuk
  target.hp = Math.max(0, target.hp - amount);
  world.events.push({ type: 'damage', target: target.id, source: src.id, amount, crit, x: target.pos.x, z: target.pos.z });

  if (knockback > 0 && target.kind === 'enemy') {
    const dx = target.pos.x - src.pos.x;
    const dz = target.pos.z - src.pos.z;
    const d = Math.hypot(dx, dz) || 1;
    target.pos.x = quantize(target.pos.x + (dx / d) * knockback);
    target.pos.z = quantize(target.pos.z + (dz / d) * knockback);
    target.attack.windupTicks = 0; // hits interrupt enemy swings
  }

  if (target.hp <= 0) {
    target.deadTicks = 1;
    target.move.dir.x = target.move.dir.z = 0;
    world.events.push({ type: 'death', id: target.id, x: target.pos.x, z: target.pos.z, by: src.id });
    if (target.kind === 'player') world.events.push({ type: 'playerDied', id: target.id });
    else if (target.kind === 'enemy' && src.team !== target.team) {
      grantKillXp(world, target);
      rollDrop(world, target);
    }
  }
}

function inArc(src: Entity, target: Entity, range: number, arcDeg: number): boolean {
  const dx = target.pos.x - src.pos.x;
  const dz = target.pos.z - src.pos.z;
  const d = Math.hypot(dx, dz);
  if (d - target.radius - src.radius > range) return false;
  if (arcDeg >= 360) return true;
  const ang = Math.abs(angleDelta(src.facing, Math.atan2(dx, dz)));
  // Very close targets always count (they'd be "inside" the swing).
  return d < src.radius + target.radius + 0.2 || ang <= ((arcDeg / 2) * Math.PI) / 180;
}

/** Ticks attack timers and resolves swings that finish their windup this tick. */
export function attackSystem(world: World): void {
  for (const e of world.entities.values()) {
    if (!world.isAlive(e)) continue;
    const a = e.attack;
    if (a.cooldownTicks > 0) a.cooldownTicks--;
    for (const s of e.skills) if (s.cooldownTicks > 0) s.cooldownTicks--;
    if (e.slowTicks) e.slowTicks--;
    if (e.guardTicks) e.guardTicks--;
    if (a.windupTicks <= 0) continue;
    a.windupTicks--;
    if (a.windupTicks > 0) continue;
    // Swing started outside, golem stepped into a no-combat zone meanwhile (5f): no strike.
    if (e.kind === 'player' && combatBlockedAt(world.safeZones, e.pos.x, e.pos.z)) {
      world.events.push({ type: 'combatBlocked', id: e.id });
      continue;
    }

    world.events.push({ type: 'strike', id: e.id });
    if (a.kind === 'ranged' && a.projectile) {
      world.spawnProjectile(e, Math.sin(e.facing), Math.cos(e.facing));
      continue;
    }
    const range = a.telegraph?.shape === 'cone' ? a.telegraph.radius - e.radius : a.range;
    const arc = a.telegraph?.shape === 'cone' ? a.telegraph.angle : a.arc;
    for (const o of world.entities.values()) {
      if (o.team === e.team || !world.isAlive(o)) continue;
      if (inArc(e, o, range, arc)) dealDamage(world, e, o, a.damage);
    }
  }
}

export function projectileSystem(world: World): void {
  const lim = world.halfSize + 2;
  for (const p of world.entities.values()) {
    const pr = p.projectile;
    if (!pr) continue;
    p.pos.x = quantize(p.pos.x + pr.vx * DT);
    p.pos.z = quantize(p.pos.z + pr.vz * DT);
    pr.ttl--;
    let hit = false;
    for (const o of world.entities.values()) {
      if (o.team === p.team || !world.isAlive(o)) continue;
      if (Math.hypot(o.pos.x - p.pos.x, o.pos.z - p.pos.z) <= o.radius + p.radius) {
        if (o.dodge.activeTicks > 0) continue; // dash straight through it
        dealDamage(world, world.get(pr.sourceId) ?? p, o, pr.damage, 0);
        hit = true;
        break;
      }
    }
    if (hit || pr.ttl <= 0 || Math.abs(p.pos.x) > lim || Math.abs(p.pos.z) > lim) {
      world.events.push({ type: 'projectileHit', id: p.id, x: p.pos.x, z: p.pos.z });
      world.entities.delete(p.id);
    }
  }
}
