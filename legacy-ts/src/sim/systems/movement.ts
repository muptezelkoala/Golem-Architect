import { STATUS } from '../data';
import { DODGE, DT } from '../constants';
import type { Entity } from '../entity';
import { angleDelta, clamp, quantize } from '../math';
import type { World } from '../World';

function turnToward(e: Entity, dx: number, dz: number): void {
  const desired = Math.atan2(dx, dz);
  const delta = angleDelta(e.facing, desired);
  const maxTurn = e.turnSpeed * DT;
  e.facing = quantize(e.facing + clamp(delta, -maxTurn, maxTurn));
}

function clampToArena(e: Entity, half: number): void {
  const lim = half - e.radius;
  e.pos.x = quantize(clamp(e.pos.x, -lim, lim));
  e.pos.z = quantize(clamp(e.pos.z, -lim, lim));
}

export function movementSystem(entities: Iterable<Entity>, half: number): void {
  for (const e of entities) {
    if (e.kind === 'projectile' || e.deadTicks > 0) continue;
    const d = e.dodge;
    if (d.cooldownTicks > 0) d.cooldownTicks--;
    if (e.spawnTicks > 0) continue;

    if (d.activeTicks > 0) {
      // Dash overrides normal movement.
      d.activeTicks--;
      e.pos.x += d.dir.x * DODGE.speed * DT;
      e.pos.z += d.dir.z * DODGE.speed * DT;
    } else if (e.attack.windupTicks > 0) {
      continue; // rooted while swinging
    } else if (e.move.dir.x !== 0 || e.move.dir.z !== 0) {
      const step = moveSpeedOf(e) * DT;
      e.pos.x += e.move.dir.x * step;
      e.pos.z += e.move.dir.z * step;
      turnToward(e, e.move.dir.x, e.move.dir.z);
      e.move.active = false;
    } else if (e.move.active) {
      const dx = e.move.target.x - e.pos.x;
      const dz = e.move.target.z - e.pos.z;
      const dist = Math.sqrt(dx * dx + dz * dz);
      const step = moveSpeedOf(e) * DT;
      if (dist > 1e-4) turnToward(e, dx, dz);
      if (dist <= step) {
        e.pos.x = e.move.target.x;
        e.pos.z = e.move.target.z;
        e.move.active = false;
      } else {
        e.pos.x += (dx / dist) * step;
        e.pos.z += (dz / dist) * step;
      }
    } else {
      continue;
    }
    clampToArena(e, half);
  }
}

/**
 * Pushes overlapping bodies apart. Enemies yield to the player (the golem is
 * heavy), so crowds flow around it instead of shoving it. n is small (<60), so
 * the O(n²) pass is cheaper than maintaining a spatial grid.
 */
export function separationSystem(world: World): void {
  const bodies: Entity[] = [];
  for (const e of world.entities.values()) if (world.isAlive(e)) bodies.push(e);
  for (let i = 0; i < bodies.length; i++) {
    const a = bodies[i];
    for (let j = i + 1; j < bodies.length; j++) {
      const b = bodies[j];
      const dx = b.pos.x - a.pos.x;
      const dz = b.pos.z - a.pos.z;
      const min = a.radius + b.radius;
      const d2 = dx * dx + dz * dz;
      if (d2 >= min * min) continue;
      const d = Math.sqrt(d2) || 0.001;
      const overlap = min - d;
      const nx = d2 > 0 ? dx / d : 1;
      const nz = d2 > 0 ? dz / d : 0;
      // Share of the push each side takes.
      const aw = a.kind === 'player' ? (b.kind === 'player' ? 0.5 : 0.1) : b.kind === 'player' ? 0.9 : 0.5;
      // Dashing players pass through enemies.
      if (a.dodge.activeTicks > 0 || b.dodge.activeTicks > 0) continue;
      a.pos.x -= nx * overlap * aw;
      a.pos.z -= nz * overlap * aw;
      b.pos.x += nx * overlap * (1 - aw);
      b.pos.z += nz * overlap * (1 - aw);
    }
  }
  for (const e of bodies) clampToArena(e, world.halfSize);
}

/** Current walking speed: a blind enemy (Taş Tozu) wanders at status.json blind.wanderMult of it. */
export function moveSpeedOf(e: Entity): number {
  return (e.status?.blind ?? 0) > 0 ? e.moveSpeed * STATUS.blind.wanderMult : e.moveSpeed;
}
