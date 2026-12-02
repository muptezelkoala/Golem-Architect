import { ARENA_HALF_SIZE, DT } from '../constants';
import type { Entity } from '../entity';
import { angleDelta, clamp, quantize } from '../math';

export function movementSystem(entities: Iterable<Entity>): void {
  for (const e of entities) {
    if (!e.move.active) continue;

    const dx = e.move.target.x - e.pos.x;
    const dz = e.move.target.z - e.pos.z;
    const d = Math.sqrt(dx * dx + dz * dz);
    const step = e.moveSpeed * DT;

    if (d > 1e-4) {
      // Turn toward the movement direction (fast, but not instant -> readable motion).
      const desired = Math.atan2(dx, dz);
      const delta = angleDelta(e.facing, desired);
      const maxTurn = e.turnSpeed * DT;
      e.facing = quantize(e.facing + clamp(delta, -maxTurn, maxTurn));
    }

    if (d <= step) {
      e.pos.x = e.move.target.x;
      e.pos.z = e.move.target.z;
      e.move.active = false;
    } else {
      e.pos.x += (dx / d) * step;
      e.pos.z += (dz / d) * step;
    }

    const lim = ARENA_HALF_SIZE - e.radius;
    e.pos.x = quantize(clamp(e.pos.x, -lim, lim));
    e.pos.z = quantize(clamp(e.pos.z, -lim, lim));
  }
}
