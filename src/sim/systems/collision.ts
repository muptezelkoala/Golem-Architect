import { TERRAIN } from '../data';
import { clamp, quantize } from '../math';
import type { World } from '../World';

/**
 * Keeps bodies out of static colliders (trees, rocks, houses, fences...), out of
 * water that is deeper than wading (bridges are fine: the deck is above the
 * water) and inside the walkable border. Contacts push along the normal, so
 * bodies slide along walls. Runs after movement and separation every tick.
 */
/** Overlap tolerated before a wedged body is put back. */
const SLACK = 0.05;

export function collisionSystem(world: World): void {
  const grid = world.statics;
  const lim = world.walkHalf;
  for (const e of world.entities.values()) {
    if (e.kind === 'projectile' || e.deadTicks > 0) continue;
    const r = e.radius;
    const safe = world.lastSafe.get(e.id);
    let x = e.pos.x, z = e.pos.z;
    const m = lim - r;
    if (grid) {
      // Relax against statics and the border together (a body can be squeezed between them).
      for (let i = 0; i < 4; i++) {
        const moved = grid.push(x, z, r);
        x = clamp(grid.px, -m, m);
        z = clamp(grid.pz, -m, m);
        if (!moved) break;
      }
      // Still wedged (gap narrower than the body): stay where it was last fine.
      if (safe && grid.hits(x, z, r - SLACK)) {
        x = safe.x;
        z = safe.z;
      }
    } else {
      x = clamp(x, -m, m);
      z = clamp(z, -m, m);
    }
    if (!safe || safe.x !== x || safe.z !== z) {
      if (TERRAIN.isWater(x, z)) {
        if (safe && !TERRAIN.isWater(safe.x, safe.z)) {
          // slide along the shore: keep whichever axis stays dry
          if (!TERRAIN.isWater(x, safe.z)) z = safe.z;
          else if (!TERRAIN.isWater(safe.x, z)) x = safe.x;
          else {
            x = safe.x;
            z = safe.z;
          }
        } else {
          const d = world.nearestDry(x, z, r);
          x = d.x;
          z = d.z;
        }
        if (grid && grid.push(x, z, r) && !TERRAIN.isWater(grid.px, grid.pz) && !grid.hits(grid.px, grid.pz, r - SLACK)) {
          x = grid.px;
          z = grid.pz;
        }
      }
    }
    e.pos.x = quantize(x);
    e.pos.z = quantize(z);
    if (safe) {
      safe.x = e.pos.x;
      safe.z = e.pos.z;
    } else world.lastSafe.set(e.id, { x: e.pos.x, z: e.pos.z });
  }
}
