/**
 * Inventory window data (Aşama 18, R21 layout), pure (no DOM): grid items per category (Uzuvlar / Malzemeler),
 * each with an icon key, rarity frame colour, a count badge and the detail card: name, rarity, stats,
 * "Tak/Çıkar" availability (limbs) and the observed source lines (codex, materials).
 */
import { LIMBS_BY_ID, MATERIALS, MATERIALS_BY_ID, type SlotId } from '../sim/data';
import type { Materials } from '../sim/inventory';
import { RARITY_NAMES, SLOT_NAMES, STAT_LABELS } from './limbCard';

export interface InvItem {
  kind: 'limb' | 'material';
  id: string;
  /** Inventory index (limbs) or -1. */
  index: number;
  name: string;
  /** Frame colour key: common | rare | epic | legendary (materials: common). */
  rarity: string;
  /** Count badge: stack of the same limb, or the carried amount of a material. */
  count: number;
  /** Equipped limb of the same id is worn (limbs only). */
  worn: boolean;
}
export interface InvDetail {
  name: string;
  rarity: string;
  rarityName: string;
  lines: string[];
  /** 'equip' = Tak (limb in the inventory), 'unequip' = Çıkar (worn limb), null = none (materials). */
  action: 'equip' | 'unequip' | null;
  sources: string[];
}

/** Limb grid: the 6 worn limbs first (worn), then the inventory grouped by id (newest group first). */
export function limbItems(inv: readonly string[], loadout: Readonly<Record<SlotId, string>>, slots: readonly SlotId[]): InvItem[] {
  const out: InvItem[] = [];
  for (const s of slots) {
    const l = LIMBS_BY_ID.get(loadout[s]);
    if (l) out.push({ kind: 'limb', id: l.id, index: -1, name: l.name, rarity: l.rarity, count: 1, worn: true });
  }
  const seen = new Map<string, InvItem>();
  const first = out.length;
  for (let i = inv.length - 1; i >= 0; i--) {
    const l = LIMBS_BY_ID.get(inv[i]);
    if (!l) continue;
    const g = seen.get(l.id);
    if (g) g.count++;
    else {
      const it: InvItem = { kind: 'limb', id: l.id, index: i, name: l.name, rarity: l.rarity, count: 1, worn: false };
      seen.set(l.id, it);
      out.push(it);
    }
  }
  // Single grid order (Aşama 19): inventory limbs by rarity (legendary first), then by name; worn ones stay first.
  const worn = out.slice(0, first), rest = out.slice(first).sort((a, b) => RARITY_ORDER.indexOf(b.rarity) - RARITY_ORDER.indexOf(a.rarity) || a.name.localeCompare(b.name, 'tr'));
  return [...worn, ...rest];
}
const RARITY_ORDER = ['common', 'rare', 'epic', 'legendary'];

/** The one inventory grid: limbs in the inventory (rarity order), then carried materials. */
export const gridItems = (inv: readonly string[], mats: Readonly<Materials>): InvItem[] => [...limbItems(inv, {} as Record<SlotId, string>, []), ...materialItems(mats).filter((m) => m.count > 0)];

/** Material grid: every material (empty ones dimmed by the UI), carried amount as the badge. */
export const materialItems = (mats: Readonly<Materials>): InvItem[] =>
  MATERIALS.map((m) => ({ kind: 'material', id: m.id, index: -1, name: m.name, rarity: 'common', count: mats[m.id] ?? 0, worn: false }));

/** Detail card of an item. `sourcesOf`: sources the player has observed (codex), never from the data. */
export function itemDetail(it: InvItem, sourcesOf: (material: string) => string[]): InvDetail {
  if (it.kind === 'limb') {
    const l = LIMBS_BY_ID.get(it.id)!;
    const lines = Object.entries(l.stats).map(([k, v]) => {
      const [name, fmt] = STAT_LABELS[k] ?? [k, String];
      const val = v as number;
      return `${name} ${val > 0 ? '+' : '−'}${k === 'critChance' ? `%${Math.round(Math.abs(val) * 100)}` : fmt(Math.abs(val)).replace(/^%/, '')}`;
    });
    return { name: l.name, rarity: l.rarity, rarityName: `${RARITY_NAMES[l.rarity]} · ${SLOT_NAMES[l.slot]} · Sv ${l.level}`, lines, action: it.worn ? 'unequip' : 'equip', sources: [] };
  }
  const m = MATERIALS_BY_ID.get(it.id)!;
  return { name: m.name, rarity: 'common', rarityName: `Malzeme · ${it.count} / ${m.stack}`, lines: [], action: null, sources: sourcesOf(it.id) };
}
