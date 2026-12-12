import { INTERACTABLES, NPC_ROLES, NPCS, VILLAGES_BY_ID, type InteractableDef, type NpcDef, type VillageDef } from './data';

/**
 * Interactions and village safe zones (5d). Pure functions over villages.json:
 * used by the sim (craft check, AI leash), the game (prompt, entry notice) and
 * tests. Generic per village: every village gets its zone, every interactable
 * is placed relative to its own village.
 */

/** Interactable with its world position resolved. */
export interface PlacedInteractable extends InteractableDef {
  wx: number;
  wz: number;
}

export function placeInteractables(defs: readonly InteractableDef[] = INTERACTABLES, villages: ReadonlyMap<string, VillageDef> = VILLAGES_BY_ID): PlacedInteractable[] {
  const out: PlacedInteractable[] = [];
  for (const d of defs) {
    const v = villages.get(d.village);
    if (v) out.push({ ...d, wx: v.x + d.x, wz: v.z + d.z });
  }
  return out;
}

/** NPC role's interaction button text (Aşama 17: npcs.json roles[].prompt, default "Konuş"). */
export const npcPrompt = (n: Pick<NpcDef, 'role'>): string => (n.role ? NPC_ROLES[n.role]?.prompt : undefined) ?? 'Konuş';

/** NPCs as interactables (5e): role prompt ("Üret", "Ticaret", "Yetenek Geliştir", else "Konuş"), action talk. */
export const npcInteractables = (npcs: readonly NpcDef[] = NPCS): InteractableDef[] =>
  npcs.map((n) => ({ id: `npc_${n.id}`, type: 'npc', village: n.village, x: n.x, z: n.z, range: n.range, action: 'talk' as const, label: npcPrompt(n), npc: n.id, ...(n.open === 'craft' ? { craft: true } : {}) }));

export const PLACED = placeInteractables([...INTERACTABLES, ...npcInteractables()]);

/** Closest interactable whose range reaches (x, z), or null. */
export function nearestInteractable(x: number, z: number, list: readonly PlacedInteractable[] = PLACED, type?: string): PlacedInteractable | null {
  let best: PlacedInteractable | null = null;
  let bd = Infinity;
  for (const it of list) {
    if (type && it.type !== type) continue;
    const d = Math.hypot(x - it.wx, z - it.wz);
    if (d <= it.range && d < bd) {
      bd = d;
      best = it;
    }
  }
  return best;
}

/** Runs an interactable's action (handlers come from the game; tests pass fakes). */
export type InteractHandlers = Record<InteractableDef['action'], (it: PlacedInteractable) => void>;
export function runInteraction(it: PlacedInteractable, handlers: InteractHandlers): boolean {
  const fn = handlers[it.action];
  if (!fn) return false;
  fn(it);
  return true;
}

/** A safe zone circle (sim side, set on the World). */
export interface SafeZone {
  x: number;
  z: number;
  r: number;
  /** villages.json allowCombatInside (5e): false = a golem inside can't attack / use skills. */
  combat: boolean;
  /** Aşama 15: the village this zone belongs to; `off` while it is invaded (no zone at all). */
  village?: string;
  off?: boolean;
}
export const safeZonesOf = (villages: readonly VillageDef[]): SafeZone[] => villages.map((v) => ({ x: v.x, z: v.z, r: v.safeRadius, combat: v.allowCombatInside ?? false, village: v.id }));

/** Static circle that blocks golems only (5f: NPC bodies). */
export interface Blocker {
  x: number;
  z: number;
  r: number;
}
export const npcBlockers = (npcs: readonly NpcDef[] = NPCS): Blocker[] =>
  npcs.flatMap((n) => {
    const v = VILLAGES_BY_ID.get(n.village);
    return v && (n.radius ?? 0) > 0 ? [{ x: v.x + n.x, z: v.z + n.z, r: n.radius! }] : [];
  });

/** Golem inside a safe zone that forbids combat (5e). */
export function combatBlockedAt(zones: readonly SafeZone[], x: number, z: number): boolean {
  if (zones.length === 0) return false;
  const i = zoneAt(zones, x, z);
  return i >= 0 && !zones[i].combat;
}

/** Index of the zone containing (x, z) (pad widens it), or -1. */
export function zoneAt(zones: readonly SafeZone[], x: number, z: number, pad = 0): number {
  for (let i = 0; i < zones.length; i++) {
    const s = zones[i];
    if (s.off) continue;
    const dx = x - s.x, dz = z - s.z, r = s.r + pad;
    if (dx * dx + dz * dz < r * r) return i;
  }
  return -1;
}

/** Village the golem is in, with hysteresis (enter below safeRadius, leave beyond + exitMargin); null outside. */
export function villageAt(prev: VillageDef | null, x: number, z: number, villages: readonly VillageDef[]): VillageDef | null {
  if (prev && Math.hypot(x - prev.x, z - prev.z) <= prev.safeRadius + prev.exitMargin) return prev;
  for (const v of villages) if (Math.hypot(x - v.x, z - v.z) < v.safeRadius) return v;
  return null;
}
