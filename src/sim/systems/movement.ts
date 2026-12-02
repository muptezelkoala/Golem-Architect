import { ARENA_HALF_SIZE, DODGE, DT } from '../constants';
import type { Entity } from '../entity';
import { angleDelta, clamp, quantize } from '../math';

function turnToward(e: Entity, dx: number, dz: number): void {
  const desired = Math.atan2(dx, dz);
  const delta = angleDelta(e.facing, desired);
  const maxTurn = e.turnSpeed * DT;
  e.facing = quantize(e.facing + clamp(delta, -maxTurn, maxTurn));
}

export function movementSystem(entities: Iterable<Entity>): void {
  for (const e of entities) {
    const d = e.dodge;
    if (d.cooldownTicks > 0) d.cooldownTicks--;

    if (d.activeTicks > 0) {
      // Dash overrides normal movement.
      d.activeTicks--;
      e.pos.x += d.dir.x * DODGE.speed * DT;
      e.pos.z += d.dir.z * DODGE.speed * DT;
    } else if (e.move.dir.x !== 0 || e.move.dir.z !== 0) {
      // Analog joystick movement.
      const step = e.moveSpeed * DT;
      e.pos.x += e.move.dir.x * step;
      e.pos.z += e.move.dir.z * step;
      turnToward(e, e.move.dir.x, e.move.dir.z);
      e.move.active = false;
    } else if (e.move.active) {
      const dx = e.move.target.x - e.pos.x;
      const dz = e.move.target.z - e.pos.z;
      const dist = Math.sqrt(dx * dx + dz * dz);
      const step = e.moveSpeed * DT;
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

    const lim = ARENA_HALF_SIZE - e.radius;
    e.pos.x = quantize(clamp(e.pos.x, -lim, lim));
    e.pos.z = quantize(clamp(e.pos.z, -lim, lim));
  }
}
