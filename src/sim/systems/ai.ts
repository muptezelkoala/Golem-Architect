import { ENEMIES } from '../data';
import type { Entity } from '../entity';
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

    let target: Entity | null = null;
    let best = Infinity;
    for (const p of players) {
      const d = Math.hypot(p.pos.x - e.pos.x, p.pos.z - e.pos.z);
      if (d < best) {
        best = d;
        target = p;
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
      continue;
    }

    if (edge <= reach) {
      if (a.cooldownTicks === 0) startWindup(world, e, dx, dz);
      else e.facing = quantize(Math.atan2(dx, dz));
      continue;
    }
    e.move.dir.x = quantize(dx / d);
    e.move.dir.z = quantize(dz / d);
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
