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
/**
 * Bodies meet statics with a slimmer circle than their nominal radius: the
 * golem squeezes through trunk-to-trunk and house-to-fence gaps that are a bit
 * narrower than its body instead of jamming in them (statics are thin or boxy;
 * the overlap is mostly empty air in the model).
 */
export const STATIC_SHRINK = 0.7;
export const staticRadius = (r: number): number => r * STATIC_SHRINK;

export function collisionSystem(world: World): void {
  const grid = world.statics;
  const lim = world.walkHalf;
  for (const e of world.entities.values()) {
    if (e.kind === 'projectile' || e.deadTicks > 0) continue;
    const r = e.radius;
    const rs = staticRadius(r);
    const safe = world.lastSafe.get(e.id);
    let x = e.pos.x, z = e.pos.z;
    const m = lim - r;
    if (grid) {
      // Relax against statics and the border together (a body can be squeezed between them).
      for (let i = 0; i < 4; i++) {
        const moved = grid.push(x, z, rs);
        x = clamp(grid.px, -m, m);
        z = clamp(grid.pz, -m, m);
        if (!moved) break;
      }
      // Still wedged (corner / gap too narrow even for the slim body): keep the
      // axis that is still free, so a diagonal push slides along the obstacle
      // instead of freezing. Only when both axes are blocked stay put.
      if (safe && grid.hits(x, z, rs - SLACK)) {
        if (!grid.hits(x, safe.z, rs - SLACK)) z = safe.z;
        else if (!grid.hits(safe.x, z, rs - SLACK)) x = safe.x;
        else {
          x = safe.x;
          z = safe.z;
        }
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
          const d = world.nearestDry(x, z, rs);
          x = d.x;
          z = d.z;
        }
        if (grid && grid.push(x, z, rs) && !TERRAIN.isWater(grid.px, grid.pz) && !grid.hits(grid.px, grid.pz, rs - SLACK)) {
          x = grid.px;
          z = grid.pz;
        }
      }
    }
    // NPC bodies (5f): only golems are pushed out (enemies walk through, as before).
    if (e.kind === 'player') {
      for (const b of world.npcBlockers) {
        const dx = x - b.x, dz = z - b.z;
        const min = b.r + rs;
        const d2 = dx * dx + dz * dz;
        if (d2 >= min * min) continue;
        const d = Math.sqrt(d2);
        // dead centre: push along +x (deterministic)
        x = d > 1e-6 ? b.x + (dx / d) * min : b.x + min;
        z = d > 1e-6 ? b.z + (dz / d) * min : b.z;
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
