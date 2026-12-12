import { ACTIVATION } from '../data';
import type { CampState } from '../World';
import type { World } from '../World';

/**
 * Camps: world streaming (R1, Aşama 11) + slot refills.
 *
 * Activation: a camp (and its members) is simulated and drawn only while it is
 * near a golem: its center within viewDistance + margin (activation.json) wakes
 * it; beyond viewDistance + margin + hysteresis it goes dormant. At most
 * `maxActive` camp enemies live at once: camps are taken nearest first and each
 * one costs its slot count (refills can never push past the limit). A camp is
 * only put away when none of its members is within viewDistance of a golem, so
 * nothing vanishes on screen (a chaser walks home on its leash first).
 *
 * Dormant camp: no enemy objects at all, only per slot {home, alive, timer}.
 * Timers keep running every tick; a slot that comes due is alive again. On
 * activation every alive slot stands at home at full health (no rise event).
 * On deactivation the living are written back as alive, corpses as dead with a
 * fresh respawn timer.
 *
 * Refill (active camps): a slot's timer (`respawn`) starts when its enemy's
 * corpse is removed; when it runs out the enemy rises at home. Once every slot
 * is empty (camp cleared) no timer may exceed `clearedRespawn`.
 */
export function campSystem(world: World): void {
  if (world.camps.length === 0) return;
  for (const camp of world.camps) if (!camp.active) tickDormant(camp);
  streamCamps(world);
  for (const camp of world.camps) if (camp.active && !woke.has(camp)) refill(world, camp);
  woke.clear();
}

/** Put away / wake camps for the golems' positions now (no timers, no refills). Also right after spawnCamps. */
export function streamCamps(world: World): void {
  if (!world.campSleep) {
    for (const camp of world.camps)
      if (!camp.active) {
        activate(world, camp);
        woke.add(camp);
      }
  } else {
    const want = chooseActive(world);
    // Put away first (only out of sight), then wake the wanted ones that still fit: never above maxActive.
    for (const camp of world.camps) if (camp.active && !want.has(camp) && !memberInView(world, camp)) deactivate(world, camp);
    let used = 0;
    for (const camp of world.camps) if (camp.active) used += camp.slots.length;
    for (const camp of want)
      if (!camp.active && used + camp.slots.length <= ACTIVATION.maxActive) {
        activate(world, camp);
        used += camp.slots.length;
        woke.add(camp); // its timers already ran this tick (dormant)
      }
  }
}

const woke = new Set<CampState>();

/** Entry / exit radius (camp center to golem). */
export const enterRadius = () => ACTIVATION.viewDistance + ACTIVATION.margin;
export const exitRadius = () => enterRadius() + ACTIVATION.hysteresis;

/** Distance from the camp center to the nearest living golem (Infinity without one). */
export function golemDistance(world: World, x: number, z: number): number {
  let best = Infinity;
  for (const p of world.entities.values()) if (p.kind === 'player' && world.isAlive(p)) best = Math.min(best, Math.hypot(p.pos.x - x, p.pos.z - z));
  return best;
}

/** Camps that should be active now: in range (hysteresis by current state), nearest first, within maxActive. */
export function chooseActive(world: World): Set<CampState> {
  const cand: { c: CampState; d: number }[] = [];
  for (const c of world.camps) {
    const d = golemDistance(world, c.x, c.z);
    if (d < (c.active ? exitRadius() : enterRadius())) cand.push({ c, d });
  }
  cand.sort((a, b) => a.d - b.d || (a.c.active === b.c.active ? 0 : a.c.active ? -1 : 1));
  const out = new Set<CampState>();
  let budget = ACTIVATION.maxActive;
  for (const { c } of cand) {
    if (c.slots.length > budget) continue;
    budget -= c.slots.length;
    out.add(c);
  }
  return out;
}

function memberInView(world: World, camp: CampState): boolean {
  const r = ACTIVATION.viewDistance;
  for (const slot of camp.slots) {
    const e = slot.entityId ? world.entities.get(slot.entityId) : undefined;
    if (e && golemDistance(world, e.pos.x, e.pos.z) < r) return true;
  }
  return false;
}

/** Camp cleared (every slot empty): cap each timer at `clearedTicks`. Idempotent. */
function capCleared(camp: CampState): void {
  if (camp.once) return;
  for (const slot of camp.slots) if (slot.entityId !== 0 || slot.alive) return;
  for (const slot of camp.slots) if (slot.timer > camp.clearedTicks) slot.timer = camp.clearedTicks;
}

/** Dormant: respawn timers run on the sim clock without enemy objects. */
function tickDormant(camp: CampState): void {
  if (camp.once) return; // village raiders: the dead stay dead
  for (const slot of camp.slots) {
    if (slot.alive) continue;
    if (slot.timer > 0) slot.timer--;
    if (slot.timer === 0) slot.alive = true;
  }
}

function activate(world: World, camp: CampState): void {
  camp.active = true;
  for (const slot of camp.slots) {
    if (!slot.alive) continue;
    world.spawnCampMember(camp, slot, true); // at home, full health, no rise event
  }
}

function deactivate(world: World, camp: CampState): void {
  // This tick's refill step does not run for it: advance the waiting timers here (same clock as active).
  for (const slot of camp.slots) if (slot.entityId === 0 && !slot.alive && slot.timer > 0) slot.timer--;
  for (const slot of camp.slots) {
    if (slot.entityId === 0) continue;
    const e = world.entities.get(slot.entityId);
    if (e && world.isAlive(e)) slot.alive = true;
    else {
      slot.alive = false;
      slot.timer = camp.respawnTicks; // a corpse (or a gone one): counts as removed now
    }
    world.despawn(slot.entityId);
    slot.entityId = 0;
  }
  camp.active = false;
  capCleared(camp);
}

function refill(world: World, camp: CampState): void {
  let emptied = false;
  for (const slot of camp.slots) {
    if (slot.entityId !== 0) {
      if (world.entities.has(slot.entityId)) continue;
      slot.entityId = 0; // corpse gone
      slot.alive = false;
      slot.timer = camp.respawnTicks;
      emptied = true;
      continue;
    }
    if (camp.once && !slot.alive) continue; // village raiders never refill
    if (slot.timer > 0) {
      slot.timer--;
      continue;
    }
    world.spawnCampMember(camp, slot, false);
  }
  if (emptied) capCleared(camp);
}
