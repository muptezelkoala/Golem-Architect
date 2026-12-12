import { TERRAIN } from '../data';
import { clamp, quantize } from '../math';
import type { Entity } from '../entity';
import type { World } from '../World';
import { DT } from '../constants';
import { moveSpeedOf } from './movement';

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
    if (e.kind === 'player' && grid && safe && slideAssist(world, e, safe.x, safe.z, x, z, rs)) {
      x = slid.x;
      z = slid.z;
    }
    e.pos.x = quantize(x);
    e.pos.z = quantize(z);
    if (safe) {
      safe.x = e.pos.x;
      safe.z = e.pos.z;
    } else world.lastSafe.set(e.id, { x: e.pos.x, z: e.pos.z });
  }
}

/** Below this share of a full step the golem counts as blocked this tick. */
const BLOCKED = 0.5;
/** Input this far against the contact normal (cos) or more counts as head-on. */
const HEAD_ON = -0.2;
/** Speed share of the assisted slide. */
const SLIDE_SPEED = 0.8;
/** Ticks a chosen slide direction is kept after the last assisted step (0,5 s). */
const SLIDE_MEMORY = 15;
/** Only obstacles this short to get around (u): trees, posts, wells, stalls, corners; not walls. */
const MAX_AROUND = 1.5;
const slid = { x: 0, z: 0 };

/**
 * Player-only wall slide (5g). The push-out above already removes the normal
 * part of the move, which slides along walls, but walking (almost) straight at
 * an obstacle leaves no tangent to slide on and the golem stands still. Then
 * split the input along the contact normal and walk the tangent instead,
 * toward the nearer end of the box face, or around a round obstacle (tree,
 * well, NPC) on the side the body is already off the move line.
 * Only for short obstacles (MAX_AROUND: the way to the nearer end of the box
 * face / the circle's radius): pushing straight into a long wall still stops.
 * Accepted only if it ends somewhere free and actually moves (a concave corner
 * stays a stop). Enemies keep the plain push-out.
 */
function slideAssist(world: World, e: Entity, sx: number, sz: number, x: number, z: number, rs: number): boolean {
  const dir = e.move.dir;
  if ((dir.x === 0 && dir.z === 0) || e.dodge.activeTicks > 0 || e.attack.windupTicks > 0 || e.spawnTicks > 0) return false;
  const step = moveSpeedOf(e) * DT;
  let memo = world.slideMemo.get(e.id);
  if (memo && world.tick - memo.tick > SLIDE_MEMORY) {
    world.slideMemo.delete(e.id);
    memo = undefined;
  }
  // blocked: barely moving, or (while a slide is remembered) not getting on along it
  const progress = memo ? (x - sx) * memo.x + (z - sz) * memo.z : Math.hypot(x - sx, z - sz);
  if (progress >= BLOCKED * step) return false;
  const grid = world.statics!;
  const qx = sx + dir.x * step, qz = sz + dir.z * step;
  let nx = 0, nz = 0, side = 0, cx0 = 0, cz0 = 0;
  if (grid.contact(qx, qz, rs)) {
    if (grid.edge > MAX_AROUND) return false; // a long wall (house side, bridge rail): stop as before
    nx = grid.cnx;
    nz = grid.cnz;
    if (grid.cCircle) {
      cx0 = grid.ccx;
      cz0 = grid.ccz;
    } else side = grid.side;
  } else {
    let hit = false;
    for (const b of world.npcBlockers) {
      const dx = qx - b.x, dz = qz - b.z;
      const d = Math.hypot(dx, dz);
      if (d >= b.r + rs) continue;
      nx = d > 1e-6 ? dx / d : 1;
      nz = d > 1e-6 ? dz / d : 0;
      cx0 = b.x;
      cz0 = b.z;
      hit = true;
      break;
    }
    if (!hit) return false;
  }
  if (side === 0) {
    // round obstacle: go around on the side the body is already off the input line (left of the move when dead on)
    const lateral = (sx - cx0) * -dir.z + (sz - cz0) * dir.x;
    const tSide = -nz * -dir.z + nx * dir.x;
    side = (lateral < -1e-3 ? -1 : 1) * (tSide < 0 ? -1 : 1);
  }
  const dn = dir.x * nx + dir.z * nz;
  if (dn > HEAD_ON) return false;
  // The side comes from the obstacle (or the slide already under way), not from the
  // input: the input's own tangent flips sign as the body moves across the line to
  // its goal, and the plain push-out slide may pull the other way; either would rock it in place.
  const tx = -nz, tz = nx;
  const s = memo ? (tx * memo.x + tz * memo.z < 0 ? -1 : 1) : side;
  let cx = sx + tx * s * step * SLIDE_SPEED;
  let cz = sz + tz * s * step * SLIDE_SPEED;
  if (grid.push(cx, cz, rs)) {
    cx = grid.px;
    cz = grid.pz;
  }
  if (grid.hits(cx, cz, rs - SLACK) || TERRAIN.isWater(cx, cz)) return false;
  for (const b of world.npcBlockers) if (Math.hypot(cx - b.x, cz - b.z) < b.r + rs - SLACK) return false;
  if (Math.hypot(cx - sx, cz - sz) < BLOCKED * step) return false;
  const m = world.walkHalf - e.radius;
  slid.x = clamp(cx, -m, m);
  slid.z = clamp(cz, -m, m);
  if (memo) {
    memo.x = tx * s;
    memo.z = tz * s;
    memo.tick = world.tick;
  } else world.slideMemo.set(e.id, { x: tx * s, z: tz * s, tick: world.tick });
  return true;
}
