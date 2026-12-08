import { CAMP_IDLE } from '../entity';
import type { CampState } from '../World';
import type { World } from '../World';

/** Golems closer than this see the spot (view culling distance): a refill here plays the rise animation. */
const SEEN_RANGE = 26;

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
 * Refill: a slot's timer (`respawn`) starts when its enemy's corpse is removed;
 * when it runs out the enemy rises again at its home spot, wherever the golem
 * is. Once every slot is empty (camp cleared) no timer may exceed
 * `clearedRespawn`: the whole camp is back at most that long after the last
 * corpse went away.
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

/** Camp cleared (every slot empty): cap each timer at `clearedTicks`. Idempotent. */
function capCleared(camp: CampState): void {
  for (const slot of camp.slots) if (slot.entityId !== 0) return;
  for (const slot of camp.slots) if (slot.timer > camp.clearedTicks) slot.timer = camp.clearedTicks;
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
  capCleared(camp);
  // Respawn timers ran on the clock while asleep. Slots that came due refill right away: already
  // standing when no golem can see the spot (they would have risen long ago), else rising.
  for (const slot of camp.slots) {
    if (slot.entityId !== 0) continue;
    slot.timer = Math.max(0, slot.timer - elapsed);
    if (slot.timer === 0) world.spawnCampMember(camp, slot, !golemNear(world, slot.x, slot.z, SEEN_RANGE));
  }
}

function refill(world: World, camp: CampState): void {
  let emptied = false;
  for (const slot of camp.slots) {
    if (slot.entityId !== 0) {
      if (world.entities.has(slot.entityId)) continue;
      slot.entityId = 0; // corpse gone
      slot.timer = camp.respawnTicks;
      emptied = true;
      continue;
    }
    if (slot.timer > 0) {
      slot.timer--;
      continue;
    }
    world.spawnCampMember(camp, slot, false);
  }
  if (emptied) capCleared(camp);
}
