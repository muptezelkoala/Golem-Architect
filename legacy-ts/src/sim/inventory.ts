import { computeStats, LIMBS_BY_ID, LOOT, MATERIALS_BY_ID, SLOTS, type GolemStats, type Loadout, type SlotId } from './data';

/**
 * Golem inventory (step 6, vertical slice): a list of limb definition ids,
 * newest last. Aşama 20: one shared place budget (LOOT.inventorySlots = 100): every limb takes 1 place, every material
 * TYPE takes 1 place, a material stack is unlimited. Pure functions: the simulation
 * adds picked-up limbs, the golem screen equips them, the save stores both.
 */

/** Carried materials: id -> amount. */
export type Materials = Record<string, number>;

/** Places in use: unequipped limbs + material types carried (amount > 0). */
export function slotsUsed(inv: readonly string[], mats: Readonly<Materials>): number {
  let n = inv.length;
  for (const k in mats) if (mats[k] > 0) n++;
  return n;
}

/** Another limb (or a new material type) still fits. */
export const hasFreeSlot = (inv: readonly string[], mats: Readonly<Materials>, slots = LOOT.inventorySlots): boolean => slotsUsed(inv, mats) < slots;

/** A material can be taken: its type is already carried (stack unlimited) or a place is free. */
export const canTakeMaterial = (inv: readonly string[], mats: Readonly<Materials>, id: string, slots = LOOT.inventorySlots): boolean =>
  MATERIALS_BY_ID.has(id) && ((mats[id] ?? 0) > 0 || hasFreeSlot(inv, mats, slots));

/** Add a limb if a place is free. Returns false (and changes nothing) when full. */
export function addToInventory(inv: string[], limbId: string, mats: Readonly<Materials> = {}, slots = LOOT.inventorySlots): boolean {
  if (!hasFreeSlot(inv, mats, slots) || !LIMBS_BY_ID.has(limbId)) return false;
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
export function sanitizeInventory(raw: unknown, capacity = LOOT.inventorySlots): string[] {
  if (!Array.isArray(raw)) return [];
  return raw.filter((id): id is string => typeof id === 'string' && LIMBS_BY_ID.has(id)).slice(0, capacity);
}

export const slotOrder = (id: string): number => SLOTS.indexOf(LIMBS_BY_ID.get(id)?.slot ?? 'head');

/**
 * Add `n` of a material (Aşama 20: no stack limit). A NEW type needs a free place (`inv` = the golem's limbs);
 * returns how many were added (0 when no place is free or the id is unknown).
 */
export function addMaterial(mats: Materials, id: string, n: number, inv: readonly string[] = [], slots = LOOT.inventorySlots): number {
  if (!MATERIALS_BY_ID.has(id) || !(n > 0) || !canTakeMaterial(inv, mats, id, slots)) return 0;
  const add = Math.floor(n);
  if (add > 0) mats[id] = (mats[id] ?? 0) + add;
  return Math.max(0, add);
}

/** Clean materials read from a save: known ids, whole numbers > 0 (old stacks are kept, no cap). */
export function sanitizeMaterials(raw: unknown): Materials {
  const out: Materials = {};
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return out;
  for (const [id, v] of Object.entries(raw as Record<string, unknown>)) {
    if (!MATERIALS_BY_ID.has(id) || typeof v !== 'number' || !Number.isFinite(v)) continue;
    const n = Math.max(0, Math.min(MAX_AMOUNT, Math.floor(v)));
    if (n > 0) out[id] = n;
  }
  return out;
}
/** Sanity bound for a read amount (no gameplay cap). */
const MAX_AMOUNT = 1_000_000;
