import { computeStats, LIMBS_BY_ID, LOOT, MATERIALS_BY_ID, SLOTS, type GolemStats, type Loadout, type SlotId } from './data';

/**
 * Golem inventory (step 6, vertical slice): a list of limb definition ids,
 * newest last, at most LOOT.inventoryCapacity. Pure functions: the simulation
 * adds picked-up limbs, the golem screen equips them, the save stores both.
 */

/** Add a limb if there is room. Returns false (and changes nothing) when full. */
export function addToInventory(inv: string[], limbId: string, capacity = LOOT.inventoryCapacity): boolean {
  if (inv.length >= capacity || !LIMBS_BY_ID.has(limbId)) return false;
  inv.push(limbId);
  return true;
}

/**
 * Equip inventory item `index`: it goes into its slot, the limb that was there
 * goes back into the inventory (same place). Returns the slot, or null if the
 * index / limb is invalid. Mutates both arguments.
 */
export function equipFromInventory(loadout: Loadout, inv: string[], index: number): SlotId | null {
  const id = inv[index];
  const limb = id === undefined ? undefined : LIMBS_BY_ID.get(id);
  if (!limb) return null;
  const old = loadout[limb.slot];
  loadout[limb.slot] = limb.id;
  inv[index] = old;
  return limb.slot;
}

/** Stats if `limbId` were equipped instead of the current limb of its slot, and the difference. */
export function previewEquip(loadout: Loadout, limbId: string, level = 1): { before: GolemStats; after: GolemStats; diff: Partial<GolemStats> } | null {
  const limb = LIMBS_BY_ID.get(limbId);
  if (!limb) return null;
  const before = computeStats(loadout, level);
  const after = computeStats({ ...loadout, [limb.slot]: limb.id }, level);
  const diff: Partial<GolemStats> = {};
  for (const k of Object.keys(before) as (keyof GolemStats)[]) {
    const d = after[k] - before[k];
    if (Math.abs(d) > 1e-9) diff[k] = d;
  }
  return { before, after, diff };
}

/** Clean an inventory read from a save: known limbs only, at most `capacity`. */
export function sanitizeInventory(raw: unknown, capacity = LOOT.inventoryCapacity): string[] {
  if (!Array.isArray(raw)) return [];
  return raw.filter((id): id is string => typeof id === 'string' && LIMBS_BY_ID.has(id)).slice(0, capacity);
}

export const slotOrder = (id: string): number => SLOTS.indexOf(LIMBS_BY_ID.get(id)?.slot ?? 'head');

/** Carried materials: id -> amount. */
export type Materials = Record<string, number>;

/**
 * Add up to `n` of a material, capped at its stack limit (materials.json).
 * Returns how many were actually added (0 when full or unknown).
 */
export function addMaterial(mats: Materials, id: string, n: number): number {
  const def = MATERIALS_BY_ID.get(id);
  if (!def || n <= 0) return 0;
  const have = mats[id] ?? 0;
  const add = Math.max(0, Math.min(Math.floor(n), def.stack - have));
  if (add > 0) mats[id] = have + add;
  return add;
}

/** Clean materials read from a save: known ids, whole numbers in 0..stack. */
export function sanitizeMaterials(raw: unknown): Materials {
  const out: Materials = {};
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return out;
  for (const [id, v] of Object.entries(raw as Record<string, unknown>)) {
    const def = MATERIALS_BY_ID.get(id);
    if (!def || typeof v !== 'number' || !Number.isFinite(v)) continue;
    const n = Math.max(0, Math.min(def.stack, Math.floor(v)));
    if (n > 0) out[id] = n;
  }
  return out;
}
