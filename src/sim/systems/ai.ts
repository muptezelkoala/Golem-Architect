import { CAMPS, ENEMIES } from '../data';
import { moveSpeedOf } from './movement';
import { CAMP_CHASE, CAMP_IDLE, CAMP_RETURN, type Entity } from '../entity';
import { DT } from '../constants';
import { quantize } from '../math';
import type { World } from '../World';

/**
 * Simple data-driven monster brains: chase the nearest player, keep distance
 * if ranged, start a windup when in reach. Enemies are rooted while winding up
 * so telegraphed attacks are fair and dodgeable.
 */
export function aiSystem(world: World): void {
  const players: Entity[] = [];
  for (const e of world.entities.values()) if (e.kind === 'player' && world.isAlive(e)) players.push(e);

  for (const e of world.entities.values()) {
    if (e.kind !== 'enemy' || !world.isAlive(e)) continue;
    e.move.dir.x = e.move.dir.z = 0;
    if (e.spawnTicks > 0 || e.attack.windupTicks > 0) continue;

    const camp = e.camp;
    if (camp && camp.mode === CAMP_RETURN) {
      // Walking home: ignores golems, heals on the way, full HP when it arrives.
      const hx = camp.hx - e.pos.x, hz = camp.hz - e.pos.z;
      const hd = Math.hypot(hx, hz);
      e.hp = Math.min(e.maxHp, e.hp + e.maxHp * CAMPS.defaults.regenPerSec * DT);
      if (hd <= HOME_ARRIVE) {
        camp.mode = CAMP_IDLE;
        e.hp = e.maxHp;
        e.nav = undefined;
      } else {
        e.move.dir.x = quantize(hx / hd);
        e.move.dir.z = quantize(hz / hd);
        steer(e);
      }
      continue;
    }

    let target: Entity | null = null;
    let best = Infinity;
    for (const p of players) {
      const d = Math.hypot(p.pos.x - e.pos.x, p.pos.z - e.pos.z);
      if (d < best) {
        best = d;
        target = p;
      }
    }
    if (camp) {
      if (camp.mode === CAMP_IDLE) {
        // Wakes up when a golem comes close or when something hurts it (ranged attackers).
        if (!target || (best > camp.notice && e.hp >= e.maxHp)) continue;
        alertCamp(world, e);
      } else if (!target || Math.hypot(camp.hx - e.pos.x, camp.hz - e.pos.z) > camp.leash) {
        camp.mode = CAMP_RETURN; // lost its prey / too far from home
        e.nav = undefined;
        continue;
      }
    }
    if (!target) continue;

    const dx = target.pos.x - e.pos.x;
    const dz = target.pos.z - e.pos.z;
    const d = best || 1;
    const edge = d - e.radius - target.radius;
    const def = ENEMIES[e.defId];
    const a = e.attack;
    const reach = a.telegraph?.shape === 'cone' ? a.telegraph.radius * 0.7 : a.range * 0.85;

    if (a.kind === 'ranged') {
      const keep = def?.attack.keepDistance ?? 6;
      if (edge <= a.range && a.cooldownTicks === 0) {
        startWindup(world, e, dx, dz);
        continue;
      }
      const sign = d > keep + 1 ? 1 : d < keep - 1.5 ? -1 : 0;
      e.move.dir.x = quantize((dx / d) * sign);
      e.move.dir.z = quantize((dz / d) * sign);
      steer(e);
      continue;
    }

    if (edge <= reach) {
      if (a.cooldownTicks === 0) startWindup(world, e, dx, dz);
      else e.facing = quantize(Math.atan2(dx, dz));
      continue;
    }
    e.move.dir.x = quantize(dx / d);
    e.move.dir.z = quantize(dz / d);
    steer(e);
  }
}

const HOME_ARRIVE = 0.7;

/** One camp member noticed a golem: the rest of the camp joins in (those still calm). */
function alertCamp(world: World, e: Entity): void {
  const id = e.camp!.id;
  for (const o of world.entities.values()) {
    if (o.kind === 'enemy' && o.camp && o.camp.id === id && o.camp.mode === CAMP_IDLE && world.isAlive(o)) o.camp.mode = CAMP_CHASE;
  }
}

function startWindup(world: World, e: Entity, dx: number, dz: number): void {
  const a = e.attack;
  e.facing = quantize(Math.atan2(dx, dz));
  a.windupTicks = a.windupTotal;
  a.cooldownTicks = a.cooldownTotal;
  world.events.push({
    type: 'windup',
    id: e.id,
    ticks: a.windupTotal,
    x: e.pos.x,
    z: e.pos.z,
    facing: e.facing,
    telegraph: a.telegraph,
  });
}

const STUCK_CHECK_TICKS = 10;
const DETOUR_TICKS = 36;
const DETOUR_ANGLE = 1.2; // ~70 deg off the direct line

/**
 * Cheap obstacle handling: statics already make bodies slide (collision pass).
 * When a chaser keeps pushing but barely moves (wall straight ahead, concave
 * corner, shore), it swings ~70 deg to one side for a moment, then tries the
 * direct line again; every new stuck flips the side. No path search.
 */
function steer(e: Entity): void {
  const dx = e.move.dir.x, dz = e.move.dir.z;
  if (dx === 0 && dz === 0) return;
  const n = (e.nav ??= { x: e.pos.x, z: e.pos.z, t: 0, detour: 0, sign: e.id % 2 ? 1 : -1 });
  if (n.detour > 0) {
    n.detour--;
    const a = n.sign * DETOUR_ANGLE, c = Math.cos(a), s = Math.sin(a);
    e.move.dir.x = quantize(dx * c - dz * s);
    e.move.dir.z = quantize(dx * s + dz * c);
    n.x = e.pos.x;
    n.z = e.pos.z;
    n.t = 0;
    return;
  }
  if (++n.t >= STUCK_CHECK_TICKS) {
    const moved = Math.hypot(e.pos.x - n.x, e.pos.z - n.z);
    if (moved < moveSpeedOf(e) * STUCK_CHECK_TICKS * DT * 0.3) {
      n.detour = DETOUR_TICKS;
      n.sign = -n.sign;
    }
    n.x = e.pos.x;
    n.z = e.pos.z;
    n.t = 0;
  }
}
