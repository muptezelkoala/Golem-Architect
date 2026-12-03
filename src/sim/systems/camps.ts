import { CAMPS } from '../data';
import type { World } from '../World';

/**
 * Refills camp slots. A slot's timer starts when its enemy's corpse is removed;
 * when it runs out the enemy rises again at its home spot, but only while no
 * golem stands within `respawnClear` of it (nothing pops up in your face).
 */
export function campSystem(world: World): void {
  if (world.camps.length === 0) return;
  for (const camp of world.camps) {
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
      let blocked = false;
      for (const p of world.entities.values()) {
        if (p.kind === 'player' && world.isAlive(p) && Math.hypot(p.pos.x - slot.x, p.pos.z - slot.z) < CAMPS.defaults.respawnClear) {
          blocked = true;
          break;
        }
      }
      if (!blocked) world.spawnCampMember(camp, slot, false);
    }
  }
}
