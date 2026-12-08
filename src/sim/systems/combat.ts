import { DT } from '../constants';
import type { Entity } from '../entity';
import { angleDelta, quantize } from '../math';
import type { World } from '../World';
import { grantKillXp } from './xp';
import { rollDrop } from './loot';

/** Player auto-targets the nearest enemy within this distance. */
const AUTO_TARGET_RANGE = 7;
const SLAM_RADIUS = 3.6;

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
  const t = nearestEnemy(world, e, AUTO_TARGET_RANGE);
  if (t) e.facing = quantize(Math.atan2(t.pos.x - e.pos.x, t.pos.z - e.pos.z));
  a.windupTicks = a.windupTotal;
  a.cooldownTicks = a.cooldownTotal;
  world.events.push({ type: 'windup', id: e.id, ticks: a.windupTotal, x: e.pos.x, z: e.pos.z, facing: e.facing });
}

export function applySkillCommand(world: World, e: Entity, slot: number): void {
  const s = e.skills[slot];
  if (!s || s.cooldownTicks > 0 || e.dodge.activeTicks > 0) return;
  s.cooldownTicks = s.cooldownTotal;
  if (s.id === 'slam') {
    // Ground slam: heavy AoE around the golem with strong knockback.
    world.events.push({ type: 'skill', id: e.id, skill: s.id, x: e.pos.x, z: e.pos.z, radius: SLAM_RADIUS });
    for (const o of world.entities.values()) {
      if (o.team === e.team || !world.isAlive(o)) continue;
      const dx = o.pos.x - e.pos.x;
      const dz = o.pos.z - e.pos.z;
      const d = Math.hypot(dx, dz);
      if (d - o.radius > SLAM_RADIUS) continue;
      dealDamage(world, e, o, e.attack.damage * 2.2, 1.4);
    }
  }
}

/** Roll damage, apply armor, knock back, emit events. */
export function dealDamage(world: World, src: Entity, target: Entity, raw: number, knockback = 0.35): void {
  if (!world.isAlive(target)) return;
  if (target.dodge.activeTicks > 0) return; // i-frames while dashing
  const crit = src.attack.critChance > 0 && world.rng.next() < src.attack.critChance;
  const variance = 0.9 + world.rng.next() * 0.2;
  const amount = Math.max(1, Math.round(raw * variance * (crit ? src.attack.critMult : 1) - target.armor));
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
    world.events.push({ type: 'death', id: target.id, x: target.pos.x, z: target.pos.z });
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
    if (a.windupTicks <= 0) continue;
    a.windupTicks--;
    if (a.windupTicks > 0) continue;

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
