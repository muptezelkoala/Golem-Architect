import { ECONOMY, GOLD_ID, LOOT, MATERIALS_BY_ID, TERRAIN } from '../data';
import type { Entity } from '../entity';
import { quantize } from '../math';
import { addMaterial, canTakeMaterial } from '../inventory';
import type { World } from '../World';

/** A stack of material lying on the ground until a golem walks over it. Part of snapshots. */
export interface Pickup {
  id: number;
  material: string;
  count: number;
  x: number;
  z: number;
  y: number;
  /** Enemy type it dropped from (Aşama 10 codex); none for test/bench stacks. */
  src?: string;
  /** Tick it dropped (oldest first in `world.pickups`). */
  born: number;
  /** A golem stood on it while full of this material (the "full" message is sent once). */
  blocked?: boolean;
}

/**
 * Loot (step 6). Enemies do not drop limbs: they drop the village goods they
 * looted (materials, crafted into limbs in sim/craft.ts). loot.json
 * `drops[enemy]` is a list of independent rolls: `chance` for a stack of
 * min..max. All rolls use `world.lootRng` (seeded, part of snapshots), a stream
 * of its own so drops do not shift combat rolls.
 */
export function rollDrop(world: World, enemy: Entity): void {
  const table = LOOT.drops[enemy.defId];
  if (!table) {
    if (world.debugLoot) world.events.push({ type: 'lootRoll', enemyId: enemy.id, enemy: enemy.defId, row: -1, material: '', chance: 0, roll: 0, hit: false, count: 0, x: enemy.pos.x, z: enemy.pos.z });
    return;
  }
  const rng = world.lootRng;
  const s = LOOT.pickup.scatter;
  for (let row = 0; row < table.length; row++) {
    const d = table[row];
    const roll = rng.next();
    if (roll >= d.chance) {
      if (world.debugLoot) world.events.push({ type: 'lootRoll', enemyId: enemy.id, enemy: enemy.defId, row, material: d.material, chance: d.chance, roll, hit: false, count: 0, x: enemy.pos.x, z: enemy.pos.z });
      continue;
    }
    const count = d.min + Math.floor(rng.next() * (d.max - d.min + 1));
    if (world.debugLoot) world.events.push({ type: 'lootRoll', enemyId: enemy.id, enemy: enemy.defId, row, material: d.material, chance: d.chance, roll, hit: true, count, x: enemy.pos.x, z: enemy.pos.z });
    spawnPickup(world, d.material, count, enemy.pos.x + (rng.next() - 0.5) * s, enemy.pos.z + (rng.next() - 0.5) * s, enemy.defId);
  }
}

/**
 * Put a stack on the ground. At most LOOT.pickup.maxOnGround at once: over the
 * cap the oldest goes to the nearest golem with room (else it is gone).
 */
export function spawnPickup(world: World, material: string, count: number, x: number, z: number, src?: string): Pickup | null {
  if ((!MATERIALS_BY_ID.has(material) && material !== GOLD_ID) || count <= 0) return null;
  while (world.pickups.length >= LOOT.pickup.maxOnGround) evictOldest(world);
  const lim = world.walkHalf - 0.5;
  const px = quantize(Math.max(-lim, Math.min(lim, x)));
  const pz = quantize(Math.max(-lim, Math.min(lim, z)));
  const p: Pickup = { id: world.allocId(), material, count: Math.floor(count), x: px, z: pz, y: quantize(TERRAIN.heightAt(px, pz)), born: world.tick, ...(src ? { src } : {}) };
  world.pickups.push(p);
  world.events.push({ type: 'drop', id: p.id, material, count: p.count, x: px, z: pz });
  return p;
}

/** Add gold up to economy.json goldCap (Aşama 16); returns the amount that fit. */
export function addGold(e: Entity, n: number): number {
  const have = e.gold ?? 0;
  const add = Math.max(0, Math.min(Math.floor(n), ECONOMY.goldCap - have));
  e.gold = have + add;
  return add;
}

/** How much more of `id` (material or gold) golem `e` can carry: gold up to its cap, a material without limit once its type has a place. */
function roomFor(e: Entity, id: string): number {
  if (id === GOLD_ID) return ECONOMY.goldCap - (e.gold ?? 0);
  return canTakeMaterial(e.inventory ?? [], e.materials ?? {}, id) ? Number.MAX_SAFE_INTEGER : 0;
}

/** A golem takes `n` of a ground stack (material or gold); returns the amount that fit. */
const collect = (e: Entity, id: string, n: number): number => (id === GOLD_ID ? addGold(e, n) : addMaterial((e.materials ??= {}), id, n, e.inventory ?? []));

function evictOldest(world: World): void {
  const p = world.pickups.shift();
  if (!p) return;
  let best: Entity | null = null;
  let bestD = Infinity;
  for (const e of world.entities.values()) {
    if (e.kind !== 'player' || !world.isAlive(e)) continue;
    if (roomFor(e, p.material) <= 0) continue;
    const d = (e.pos.x - p.x) ** 2 + (e.pos.z - p.z) ** 2;
    if (d < bestD) {
      bestD = d;
      best = e;
    }
  }
  const got = best ? collect(best, p.material, p.count) : 0;
  if (best && got > 0) world.events.push({ type: 'pickup', id: best.id, pickupId: p.id, material: p.material, count: got, x: p.x, z: p.z, auto: true, ...(p.src ? { src: p.src } : {}) });
  else world.events.push({ type: 'pickupLost', pickupId: p.id });
}

/** Golems collect stacks they walk over (within LOOT.pickup.collectRadius). Runs after movement. */
export function pickupSystem(world: World): void {
  if (!world.pickups.length) return;
  const r2 = LOOT.pickup.collectRadius ** 2;
  for (const e of world.entities.values()) {
    if (e.kind !== 'player' || !world.isAlive(e)) continue;
    for (let i = 0; i < world.pickups.length; i++) {
      const p = world.pickups[i];
      if ((e.pos.x - p.x) ** 2 + (e.pos.z - p.z) ** 2 > r2) continue;
      const got = collect(e, p.material, p.count);
      if (got > 0) world.events.push({ type: 'pickup', id: e.id, pickupId: p.id, material: p.material, count: got, x: p.x, z: p.z, auto: false, ...(p.src ? { src: p.src } : {}) });
      if (got === p.count) {
        world.pickups.splice(i--, 1);
        continue;
      }
      // Only part (or nothing) fit: the rest stays on the ground, "full" once.
      p.count -= got;
      if (!p.blocked) {
        p.blocked = true;
        world.events.push({ type: 'materialFull', id: e.id, material: p.material, x: p.x, z: p.z });
      }
    }
  }
}
