import { CAMPS } from '../data';
import { CAMP_IDLE } from '../entity';
import type { CampState } from '../World';
import type { World } from '../World';

/**
 * Camps: simulation sleep + slot refills.
 *
 * Sleep (3b): a camp only simulates while a golem is within `wake` of its
 * center. It falls asleep when every golem is farther than `sleep` AND all its
 * members stand calm at home at full health (nothing is mid-chase, mid-swing or
 * a corpse), so nothing can visibly jump when it stops or resumes. A sleeping
 * camp's members are taken out of `World.entities` (no AI, movement, collision,
 * views, animation) and kept in `camp.asleep`; slot timers stand still and are
 * settled from the tick stamp `sleptAt` on wake-up, so respawn times are exact.
 *
 * Refill: a slot's timer starts when its enemy's corpse is removed; when it
 * runs out the enemy rises again at its home spot, but only while no golem
 * stands within `respawnClear` of it (nothing pops up in your face).
 */
export function campSystem(world: World): void {
  if (world.camps.length === 0) return;
  for (const camp of world.camps) {
    if (world.campSleep) {
      if (camp.sleptAt >= 0) {
        if (golemNear(world, camp.x, camp.z, camp.wake)) wake(world, camp);
        else continue;
      } else if (!golemNear(world, camp.x, camp.z, camp.sleep) && settled(world, camp)) {
        sleep(world, camp);
        continue;
      }
    } else if (camp.sleptAt >= 0) wake(world, camp);
    refill(world, camp);
  }
}

function golemNear(world: World, x: number, z: number, r: number): boolean {
  for (const p of world.entities.values()) if (p.kind === 'player' && world.isAlive(p) && Math.hypot(p.pos.x - x, p.pos.z - z) < r) return true;
  return false;
}

/** Everyone present is alive, calm, at home, healthy and not mid-action. */
function settled(world: World, camp: CampState): boolean {
  for (const slot of camp.slots) {
    if (slot.entityId === 0) continue;
    const e = world.entities.get(slot.entityId);
    if (!e || e.deadTicks > 0 || e.spawnTicks > 0 || e.attack.windupTicks > 0 || e.hp < e.maxHp || !e.camp || e.camp.mode !== CAMP_IDLE) return false;
    if (Math.hypot(e.pos.x - e.camp.hx, e.pos.z - e.camp.hz) > 1.0 || e.dodge.activeTicks > 0) return false;
  }
  return true;
}

function sleep(world: World, camp: CampState): void {
  camp.asleep = [];
  for (const slot of camp.slots) {
    const e = slot.entityId !== 0 ? world.entities.get(slot.entityId) : undefined;
    if (!e) continue;
    world.entities.delete(e.id);
    world.lastSafe.delete(e.id);
    camp.asleep.push(e);
  }
  camp.sleptAt = world.tick;
}

function wake(world: World, camp: CampState): void {
  const elapsed = world.tick - camp.sleptAt;
  for (const e of camp.asleep) world.entities.set(e.id, e);
  camp.asleep = [];
  camp.sleptAt = -1;
  // Respawn timers ran on the clock while asleep. Slots that came due refill right away, already
  // standing (they would have risen long ago, far from any golem).
  for (const slot of camp.slots) {
    if (slot.entityId !== 0) continue;
    slot.timer = Math.max(0, slot.timer - elapsed);
    if (slot.timer === 0 && !golemNear(world, slot.x, slot.z, CAMPS.defaults.respawnClear)) world.spawnCampMember(camp, slot, true);
  }
}

function refill(world: World, camp: CampState): void {
  for (const slot of camp.slots) {
    if (slot.entityId !== 0) {
      if (world.entities.has(slot.entityId)) continue;
      slot.entityId = 0; // corpse gone
      slot.timer = camp.respawnTicks;
      continue;
    }
    if (slot.timer > 0) {
      slot.timer--;
      continue;
    }
    if (!golemNear(world, slot.x, slot.z, CAMPS.defaults.respawnClear)) world.spawnCampMember(camp, slot, false);
  }
}

