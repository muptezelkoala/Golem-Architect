// Basic save (step 3d): golem position, level, XP and equipped limbs; v2 (step 6): + limb inventory;
// v3 (step 6, crafting): + materials; v4 (5d): per-village look (world.villages, default ruined);
// v5 (5e): quest log + dialog flags (progress); v6 (Aşama 10): player settings kept with the game (FPS HUD) + codex;
// v7 (Aşama 13): golem.skillRanks (R13 groundwork; older saves: empty = every skill rank 1, old skill ids mapped);
// v8 (Aşama 14, R5): codex v2 = + discovered gathering nodes (older saves: none). Node depletion is not saved.
// Plain versioned JSON (no class instances, no references) so it can move to a
// cloud store later: the storage is an interface, localStorage is one backend.
import { DEFAULT_LOADOUT, LIMBS_BY_ID, MAX_LEVEL, migrateSkillRanks, QUESTS_BY_ID, SLOTS, VILLAGES, type Loadout } from '../sim/data';
import { cloneQuestLog, newQuestLog, type QuestLog } from '../sim/quests';
import { sanitizeInventory, sanitizeMaterials, type Materials } from '../sim/inventory';
import { VILLAGE_STATES, type VillageState } from '../world/layout';
import { cloneCodex, newCodex, sanitizeCodex, type Codex } from '../sim/codex';

export const SAVE_VERSION = 8;
export const SAVE_KEY = 'golem.save';

export interface SaveV8 {
  version: 8;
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
    /** Skill id -> rank (v7; missing = 1). Older saves: empty. */
    skillRanks: Record<string, number>;
  };
  /** World state. Optional in v1 files written before 2d (missing = defaults). */
  world: {
    /**
     * Look of every village (village id -> clean / ruined), all ids of villages.json present.
     * v4 (5d). Older saves had one `village` field set only by the 2d test switch: they
     * load with each village's default (the starting village ruined; restoring it comes with quests).
     */
    villages: Record<string, VillageState>;
  };
  /** Quest log (quest id -> state + objective counters) and dialog flags (v5, 5e; older saves: empty). */
  progress: QuestLog;
  /** Settings that travel with the save (v6; older saves: defaults). */
  settings: SaveSettings;
  /** Observed enemies / drops (v6, sim/codex.ts; older saves: empty); v8: codex v2 with discovered nodes. */
  codex: Codex;
}
export type SaveData = SaveV8;

export interface SaveSettings {
  /** FPS / performance HUD under the quest lines (default off). */
  showFps: boolean;
}
export const DEFAULT_SAVE_SETTINGS: SaveSettings = { showFps: false };
export const sanitizeSaveSettings = (v: unknown): SaveSettings => ({ showFps: (v as { showFps?: unknown } | null)?.showFps === true });

/** Validate a stored quest log: unknown quests and malformed entries dropped, counters made non-negative integers. */
export function sanitizeQuestLog(v: unknown): QuestLog {
  const out = newQuestLog();
  if (!v || typeof v !== 'object') return out;
  const o = v as { q?: unknown; flags?: unknown };
  if (o.q && typeof o.q === 'object')
    for (const [id, e] of Object.entries(o.q as Record<string, unknown>)) {
      const def = QUESTS_BY_ID.get(id);
      const en = e as { s?: unknown; p?: unknown };
      if (!def || !en || (en.s !== 'active' && en.s !== 'done')) continue;
      const p = Array.isArray(en.p) ? en.p : [];
      out.q[id] = { s: en.s, p: def.objectives.map((_, i) => Math.max(0, Math.floor(num(p[i], 0)))) };
    }
  if (Array.isArray(o.flags)) out.flags = [...new Set(o.flags.filter((f): f is string => typeof f === 'string' && f.length > 0 && f.length < 64))];
  return out;
}

/** Every village at its default look (villages.json `defaultState`), then `given` on top where valid. */
export function villageStates(given?: unknown): Record<string, VillageState> {
  const g = (given && typeof given === 'object' ? given : {}) as Record<string, unknown>;
  const out: Record<string, VillageState> = {};
  for (const v of VILLAGES) out[v.id] = VILLAGE_STATES.includes(g[v.id] as VillageState) ? (g[v.id] as VillageState) : v.defaultState;
  return out;
}

/** Test trigger until quests exist (5d): the same save with village `id` repaired (clean). Unknown id: unchanged. */
export function repairVillage(save: SaveData, id: string): SaveData {
  if (!(id in save.world.villages)) return save;
  return { ...save, world: { ...save.world, villages: { ...save.world.villages, [id]: 'clean' } } };
}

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

export function makeSave(g: { level: number; xp: number; loadout: Loadout; inventory?: readonly string[]; materials?: Readonly<Materials>; x: number; z: number; skillRanks?: Readonly<Record<string, number>> }, villages?: Readonly<Record<string, VillageState>>, now = new Date(), progress: QuestLog = newQuestLog(), extra: { settings?: SaveSettings; codex?: Codex } = {}): SaveData {
  return {
    version: SAVE_VERSION,
    savedAt: now.toISOString(),
    golem: { level: g.level, xp: g.xp, loadout: { ...g.loadout }, inventory: [...(g.inventory ?? [])], materials: { ...(g.materials ?? {}) }, pos: { x: round(g.x), z: round(g.z) }, skillRanks: migrateSkillRanks(g.skillRanks) },
    world: { villages: villageStates(villages) },
    progress: cloneQuestLog(progress),
    settings: { ...DEFAULT_SAVE_SETTINGS, ...(extra.settings ?? {}) },
    codex: cloneCodex(extra.codex ?? newCodex()),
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
  // v1-v3: the old single `village` look came from a test switch only -> every village at its default.
  const villages = villageStates(s.version >= 4 ? w.villages : undefined);
  return {
    version: 8,
    savedAt: typeof s.savedAt === 'string' ? s.savedAt : '',
    golem: {
      level: Math.max(1, Math.min(MAX_LEVEL, Math.floor(num(g.level, 1)))),
      xp: Math.max(0, Math.floor(num(g.xp, 0))),
      loadout,
      inventory: sanitizeInventory(g.inventory),
      materials: sanitizeMaterials(g.materials),
      pos: { x: num(pos.x, NaN), z: num(pos.z, NaN) },
      // v1-v6: no ranks yet -> empty (rank 1); old skill ids map to the R7 skills, unknown ones are dropped.
      skillRanks: migrateSkillRanks(s.version >= 7 ? g.skillRanks : undefined),
    },
    world: { villages },
    // v1-v4: no quests yet -> empty log.
    progress: sanitizeQuestLog(s.version >= 5 ? (s as { progress?: unknown }).progress : undefined),
    // v1-v5: no settings / codex yet -> defaults (FPS HUD off), empty codex.
    settings: s.version >= 6 ? sanitizeSaveSettings((s as { settings?: unknown }).settings) : { ...DEFAULT_SAVE_SETTINGS },
    codex: s.version >= 6 ? sanitizeCodex((s as { codex?: unknown }).codex) : newCodex(),
  };
}

export const loadSave = (store: SaveStorage = localStore): SaveData | null => parseSave(store.read(SAVE_KEY));
export const writeSave = (data: SaveData, store: SaveStorage = localStore): void => store.write(SAVE_KEY, JSON.stringify(data));

/** Village entry with hysteresis: inside below r, outside again only beyond r + exitMargin. */
export function villageEdge(wasInside: boolean, x: number, z: number, v: { x: number; z: number; r: number; exitMargin: number }): boolean {
  const d = Math.hypot(x - v.x, z - v.z);
  return wasInside ? d <= v.r + v.exitMargin : d < v.r;
}
