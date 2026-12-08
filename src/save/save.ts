// Basic save (step 3d): golem position, level, XP and equipped limbs; v2 (step 6): + limb inventory;
// v3 (step 6, crafting): + materials.
// Plain versioned JSON (no class instances, no references) so it can move to a
// cloud store later: the storage is an interface, localStorage is one backend.
import { DEFAULT_LOADOUT, LIMBS_BY_ID, MAX_LEVEL, SLOTS, type Loadout } from '../sim/data';
import { sanitizeInventory, sanitizeMaterials, type Materials } from '../sim/inventory';
import { VILLAGE_STATES, type VillageState } from '../world/layout';

export const SAVE_VERSION = 3;
export const SAVE_KEY = 'golem.save';

export interface SaveV3 {
  version: 3;
  /** ISO time of the save (shown later in a load screen / used to pick the newer of local and cloud). */
  savedAt: string;
  golem: {
    level: number;
    xp: number;
    loadout: Loadout;
    /** Unequipped limbs (ids, newest last). v1 files have none: empty. */
    inventory: string[];
    /** Carried materials (id -> amount). v1/v2 files have none: empty. */
    materials: Materials;
    pos: { x: number; z: number };
  };
  /** World state. Optional in v1 files written before 2d (missing = defaults). */
  world: {
    /** Look of the starting village (2d; restored by the player from step 4 on). */
    village: VillageState;
  };
}
export type SaveData = SaveV3;

/** Where saves live. localStorage now; a cloud backend implements the same two calls. */
export interface SaveStorage {
  read(key: string): string | null;
  write(key: string, value: string): void;
}

export const localStore: SaveStorage = {
  read: (k) => {
    try {
      return localStorage.getItem(k);
    } catch {
      return null;
    }
  },
  write: (k, v) => {
    try {
      localStorage.setItem(k, v);
    } catch {
      /* storage full / private mode: the game goes on without saving */
    }
  },
};

export function makeSave(g: { level: number; xp: number; loadout: Loadout; inventory?: readonly string[]; materials?: Readonly<Materials>; x: number; z: number }, village: VillageState = 'clean', now = new Date()): SaveData {
  return {
    version: SAVE_VERSION,
    savedAt: now.toISOString(),
    golem: { level: g.level, xp: g.xp, loadout: { ...g.loadout }, inventory: [...(g.inventory ?? [])], materials: { ...(g.materials ?? {}) }, pos: { x: round(g.x), z: round(g.z) } },
    world: { village },
  };
}

const round = (v: number) => Math.round(v * 100) / 100;
const num = (v: unknown, def: number) => (typeof v === 'number' && Number.isFinite(v) ? v : def);

/**
 * Parse and validate a save (any known version -> current). Bad or foreign
 * data gives null; damaged fields fall back to safe values instead of
 * breaking the game (unknown limb -> default limb, level clamped, ...).
 */
export function parseSave(raw: string | null): SaveData | null {
  if (!raw) return null;
  let o: unknown;
  try {
    o = JSON.parse(raw);
  } catch {
    return null;
  }
  if (!o || typeof o !== 'object') return null;
  const s = o as { version?: unknown; savedAt?: unknown; golem?: Record<string, unknown> };
  if (typeof s.version !== 'number' || s.version < 1) return null;
  if (s.version > SAVE_VERSION) return null; // written by a newer game: don't guess
  // v1 -> v2: no limb inventory yet; v2 -> v3: no materials yet (both read below as missing -> empty).
  // v2 inventories (limbs dropped by enemies before crafting existed) are kept as they are.
  const g = s.golem;
  if (!g || typeof g !== 'object') return null;
  const loadout = { ...DEFAULT_LOADOUT };
  const lo = (g.loadout ?? {}) as Record<string, unknown>;
  for (const slot of SLOTS) {
    const id = lo[slot];
    if (typeof id === 'string' && LIMBS_BY_ID.get(id)?.slot === slot) loadout[slot] = id;
  }
  const pos = (g.pos ?? {}) as Record<string, unknown>;
  const w = ((s as { world?: unknown }).world ?? {}) as Record<string, unknown>;
  const village = VILLAGE_STATES.includes(w.village as VillageState) ? (w.village as VillageState) : 'clean';
  return {
    version: 3,
    savedAt: typeof s.savedAt === 'string' ? s.savedAt : '',
    golem: {
      level: Math.max(1, Math.min(MAX_LEVEL, Math.floor(num(g.level, 1)))),
      xp: Math.max(0, Math.floor(num(g.xp, 0))),
      loadout,
      inventory: sanitizeInventory(g.inventory),
      materials: sanitizeMaterials(g.materials),
      pos: { x: num(pos.x, NaN), z: num(pos.z, NaN) },
    },
    world: { village },
  };
}

export const loadSave = (store: SaveStorage = localStore): SaveData | null => parseSave(store.read(SAVE_KEY));
export const writeSave = (data: SaveData, store: SaveStorage = localStore): void => store.write(SAVE_KEY, JSON.stringify(data));

/** Village entry with hysteresis: inside below r, outside again only beyond r + exitMargin. */
export function villageEdge(wasInside: boolean, x: number, z: number, v: { x: number; z: number; r: number; exitMargin: number }): boolean {
  const d = Math.hypot(x - v.x, z - v.z);
  return wasInside ? d <= v.r + v.exitMargin : d < v.r;
}
