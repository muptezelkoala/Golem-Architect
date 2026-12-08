import { INTERACTABLES, VILLAGES_BY_ID, type InteractableDef, type VillageDef } from './data';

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

export const PLACED = placeInteractables();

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
}
export const safeZonesOf = (villages: readonly VillageDef[]): SafeZone[] => villages.map((v) => ({ x: v.x, z: v.z, r: v.safeRadius }));

/** Index of the zone containing (x, z) (pad widens it), or -1. */
export function zoneAt(zones: readonly SafeZone[], x: number, z: number, pad = 0): number {
  for (let i = 0; i < zones.length; i++) {
    const s = zones[i];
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
