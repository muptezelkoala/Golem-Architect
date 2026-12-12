/**
 * Quest hints (5h): where each material comes from, generated from the data
 * only (loot.json drop tables x camps.json members, and since Aşama 14 the
 * gathering node types of nodes.json) — nothing hard-coded.
 * Used by the quest HUD line, the dialog "missing" list, the map quest
 * target marker and the play bot's "hint" profile (which may know only what
 * the game shows). Pure: no DOM, no RNG.
 */
import { CAMPS, ENEMIES, LOOT, MATERIALS_BY_ID, QUESTS_BY_ID } from './data';
import type { Materials } from './inventory';
import { deliveryOf, type QuestLog } from './quests';
import { NODES_DATA } from './nodes';

export interface MaterialSource {
  enemy: string;
  enemyName: string;
  /** Expected amount per kill (chance x mean count). */
  perKill: number;
  /** Camps that hold this enemy type (id + name), camps.json order. */
  camps: { id: string; name: string }[];
}

/** Every enemy type that can drop `material`, best expected yield per kill first. */
export function materialSources(material: string): MaterialSource[] {
  const out: MaterialSource[] = [];
  for (const [enemy, table] of Object.entries(LOOT.drops)) {
    let perKill = 0;
    for (const d of table) if (d.material === material) perKill += d.chance * (d.min + d.max) / 2;
    if (perKill <= 0) continue;
    const camps = CAMPS.camps.filter((c) => c.members.some((m) => m.enemy === enemy && m.count > 0)).map((c) => ({ id: c.id, name: c.name }));
    out.push({ enemy, enemyName: ENEMIES[enemy]?.name ?? enemy, perKill, camps });
  }
  return out.sort((a, b) => b.perKill - a.perKill || a.enemy.localeCompare(b.enemy));
}

/** Gathering node types that give `material` (names, nodes.json order), e.g. ['Kaya']. */
export function nodeSources(material: string): string[] {
  return Object.values(NODES_DATA.types).filter((t) => t.material === material).map((t) => t.name);
}

/** Materials of quest `id`'s deliver objectives that are still short: material -> [have, need]. */
export function missingFor(questId: string, mats: Readonly<Materials>): [string, number, number][] {
  const def = QUESTS_BY_ID.get(questId);
  if (!def) return [];
  return Object.entries(deliveryOf(def))
    .filter(([m, n]) => (mats[m] ?? 0) < n)
    .map(([m, n]) => [m, mats[m] ?? 0, n]);
}

const matName = (m: string) => MATERIALS_BY_ID.get(m)?.name ?? m;

/** One line per missing material: "Taş 2/8: İskelet Savaşçı – Doğu Kampı; Kaya" (at most two enemy types, ones with a camp first, then gathering nodes). */
export function sourceLine(material: string, have: number, need: number): string {
  const src = materialSources(material);
  const withCamp = src.filter((s) => s.camps.length);
  const shown = (withCamp.length ? withCamp : src).slice(0, 2);
  const where = shown.map((s) => `${s.enemyName} – ${s.camps.length ? s.camps.map((c) => c.name).join(', ') : 'kampı yok'}`).join('; ');
  const all = [where, ...nodeSources(material)].filter(Boolean).join('; ');
  return `${matName(material)} ${have}/${need}: ${all || 'kaynak yok'}`;
}

/** Dialog hint: the missing materials of `questId` with their sources (empty when nothing is missing). */
export function missingLines(questId: string, mats: Readonly<Materials>): string[] {
  return missingFor(questId, mats).map(([m, h, n]) => sourceLine(m, h, n));
}

/**
 * Camp to go to for the missing materials: the most expected missing
 * material per kill round of the camp (members x yield), each material
 * weighted by its share of what is still missing. null: nothing missing / no source.
 */
export function targetCampFor(missing: readonly [string, number, number][]): string | null {
  const left = missing.reduce((s, [, h, n]) => s + (n - h), 0);
  if (left <= 0) return null;
  let best: string | null = null, bs = 0;
  for (const c of CAMPS.camps) {
    let v = 0;
    for (const [m, h, n] of missing) {
      const w = (n - h) / left;
      for (const mem of c.members) for (const d of LOOT.drops[mem.enemy] ?? []) if (d.material === m) v += w * mem.count * d.chance * (d.min + d.max) / 2;
    }
    if (v > bs) (bs = v), (best = c.id);
  }
  return best;
}

/** The camp the active deliver quest points at (map target ring), or null. */
export function questTargetCamp(log: QuestLog | undefined, mats: Readonly<Materials>): string | null {
  if (!log) return null;
  for (const id in log.q) {
    if (log.q[id].s !== 'active') continue;
    const camp = targetCampFor(missingFor(id, mats));
    if (camp) return camp;
  }
  return null;
}
