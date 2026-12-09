import { RECIPES_BY_LIMB, type RecipeDef } from './data';
import { addToInventory, slotsUsed, type Materials } from './inventory';
import { LOOT } from './data';

/**
 * Crafting (step 6): limbs are only obtained here. Deterministic, no
 * randomness: the recipe's materials are taken and the limb goes into the limb
 * inventory, where the normal equip flow picks it up. Pure functions (used by
 * the craft screen and tests; later by a village station).
 */
export type CraftCheck = 'ok' | 'unknown' | 'materials' | 'inventoryFull';

/** Material id -> how many are still missing for `recipe` (empty when affordable). */
export function missingFor(mats: Readonly<Materials>, recipe: RecipeDef): Record<string, number> {
  const out: Record<string, number> = {};
  for (const [id, n] of Object.entries(recipe.cost)) {
    const have = mats[id] ?? 0;
    if (have < n) out[id] = n - have;
  }
  return out;
}

export function canCraft(mats: Readonly<Materials>, inv: readonly string[], limbId: string, capacity = LOOT.inventorySlots): CraftCheck {
  const r = RECIPES_BY_LIMB.get(limbId);
  if (!r) return 'unknown';
  if (Object.keys(missingFor(mats, r)).length) return 'materials';
  // The cost may empty a material type (frees its place); the new limb takes one.
  let freed = 0;
  for (const [id, n] of Object.entries(r.cost)) if ((mats[id] ?? 0) <= n) freed++;
  if (slotsUsed(inv, mats) - freed + 1 > capacity) return 'inventoryFull';
  return 'ok';
}

/** Craft `limbId`: on 'ok' the cost is taken from `mats` and the limb is added to `inv` (both mutated). */
export function craft(mats: Materials, inv: string[], limbId: string, capacity = LOOT.inventorySlots): CraftCheck {
  const c = canCraft(mats, inv, limbId, capacity);
  if (c !== 'ok') return c;
  for (const [id, n] of Object.entries(RECIPES_BY_LIMB.get(limbId)!.cost)) {
    const left = (mats[id] ?? 0) - n;
    if (left > 0) mats[id] = left;
    else delete mats[id];
  }
  addToInventory(inv, limbId, mats, capacity);
  return 'ok';
}
