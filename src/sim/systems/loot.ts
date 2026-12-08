import { LIMBS_BY_ID, LIMBS_BY_RARITY, LOOT, TERRAIN, type Rarity } from '../data';
import type { Entity } from '../entity';
import { quantize } from '../math';
import { addToInventory } from '../inventory';
import type { World } from '../World';

/** A limb lying on the ground until a golem walks over it. Part of snapshots. */
export interface Pickup {
  id: number;
  limbId: string;
  x: number;
  z: number;
  y: number;
  /** Tick it dropped (oldest first in `world.pickups`). */
  born: number;
  /** A golem stood on it with a full inventory (the "full" message is sent once). */
  blocked?: boolean;
}

/**
 * Loot (step 6, vertical slice). A dead enemy may drop a limb: loot.json
 * `drops[enemy]` gives the chance and the rarity weights; the limb is a uniform
 * pick among limbs of that rarity. All rolls use `world.lootRng` (seeded, part
 * of snapshots), a stream of its own so drops do not shift combat rolls.
 */
export function rollDrop(world: World, enemy: Entity): void {
  const t = LOOT.drops[enemy.defId];
  if (!t) return;
  const rng = world.lootRng;
  if (rng.next() >= t.chance) return;
  const rarity = pickWeighted(t.rarity, rng.next());
  const pool = rarity ? LIMBS_BY_RARITY.get(rarity) : undefined;
  if (!pool?.length) return;
  const limb = pool[Math.min(pool.length - 1, Math.floor(rng.next() * pool.length))];
  const s = LOOT.pickup.scatter;
  spawnPickup(world, limb.id, enemy.pos.x + (rng.next() - 0.5) * s, enemy.pos.z + (rng.next() - 0.5) * s);
}

function pickWeighted(weights: Partial<Record<Rarity, number>>, u: number): Rarity | null {
  let total = 0;
  for (const w of Object.values(weights)) total += w ?? 0;
  if (total <= 0) return null;
  let x = u * total;
  for (const [r, w] of Object.entries(weights) as [Rarity, number][]) {
    x -= w;
    if (x < 0) return r;
  }
  return null;
}

/**
 * Put a limb on the ground. At most LOOT.pickup.maxOnGround at once: over the
 * cap the oldest goes to the nearest golem with room (else it is gone).
 */
export function spawnPickup(world: World, limbId: string, x: number, z: number): Pickup | null {
  if (!LIMBS_BY_ID.has(limbId)) return null;
  while (world.pickups.length >= LOOT.pickup.maxOnGround) evictOldest(world);
  const lim = world.walkHalf - 0.5;
  const px = quantize(Math.max(-lim, Math.min(lim, x)));
  const pz = quantize(Math.max(-lim, Math.min(lim, z)));
  const p: Pickup = { id: world.allocId(), limbId, x: px, z: pz, y: quantize(TERRAIN.heightAt(px, pz)), born: world.tick };
  world.pickups.push(p);
  world.events.push({ type: 'drop', id: p.id, limbId, x: px, z: pz });
  return p;
}

function evictOldest(world: World): void {
  const p = world.pickups.shift();
  if (!p) return;
  let best: Entity | null = null;
  let bestD = Infinity;
  for (const e of world.entities.values()) {
    if (e.kind !== 'player' || !world.isAlive(e) || (e.inventory?.length ?? 0) >= LOOT.inventoryCapacity) continue;
    const d = (e.pos.x - p.x) ** 2 + (e.pos.z - p.z) ** 2;
    if (d < bestD) {
      bestD = d;
      best = e;
    }
  }
  if (best && addToInventory((best.inventory ??= []), p.limbId)) world.events.push({ type: 'pickup', id: best.id, pickupId: p.id, limbId: p.limbId, x: p.x, z: p.z, auto: true });
  else world.events.push({ type: 'pickupLost', pickupId: p.id });
}

/** Golems collect limbs they walk over (within LOOT.pickup.collectRadius). Runs after movement. */
export function pickupSystem(world: World): void {
  if (!world.pickups.length) return;
  const r2 = LOOT.pickup.collectRadius ** 2;
  for (const e of world.entities.values()) {
    if (e.kind !== 'player' || !world.isAlive(e)) continue;
    for (let i = 0; i < world.pickups.length; i++) {
      const p = world.pickups[i];
      if ((e.pos.x - p.x) ** 2 + (e.pos.z - p.z) ** 2 > r2) continue;
      if (addToInventory((e.inventory ??= []), p.limbId)) {
        world.pickups.splice(i--, 1);
        world.events.push({ type: 'pickup', id: e.id, pickupId: p.id, limbId: p.limbId, x: p.x, z: p.z, auto: false });
      } else if (!p.blocked) {
        p.blocked = true;
        world.events.push({ type: 'inventoryFull', id: e.id, x: p.x, z: p.z });
      }
    }
  }
}
