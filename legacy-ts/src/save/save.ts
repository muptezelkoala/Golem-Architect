// Basic save (step 3d): golem position, level, XP and equipped limbs; v2 (step 6): + limb inventory;
// v3 (step 6, crafting): + materials; v4 (5d): per-village look (world.villages, default ruined);
// v5 (5e): quest log + dialog flags (progress); v6 (Aşama 10): player settings kept with the game (FPS HUD) + codex;
// v7 (Aşama 13): golem.skillRanks (R13 groundwork; older saves: empty = every skill rank 1, old skill ids mapped);
// v8 (Aşama 14, R5): codex v2 = + discovered gathering nodes (older saves: none). Node depletion is not saved.
// v9 (Aşama 15, R2/R3): world.villages = village state machine {state, sec, dead?} (v4-v8 looks: ruined -> invaded, clean -> repaired).
// v10 (Aşama 16, R4/R11/R13): golem.gold, progress.cd (repeatable quest cooldowns, ticks), introSeen (older saves: 0 gold, no cooldowns,
//   intro seen = true: an existing player is not shown the new intro).
// v11 (Aşama 18): story {bubbles: first-sight bubble flags "speaker|state", escort: the elder's walk to the village done} (older saves: none seen, escort done).
// v12 (Aşama 19): playSec (play time shown in the slot list); the single save file became slots (src/save/slots.ts: auto + 3 manual; the old
//   `golem.save` key migrates to the auto slot).
// Plain versioned JSON (no class instances, no references) so it can move to a
// cloud store later: the storage is an interface, localStorage is one backend.
import { DEFAULT_LOADOUT, LIMBS_BY_ID, MAX_LEVEL, migrateSkillRanks, QUESTS_BY_ID, SLOTS, type Loadout } from '../sim/data';
import { cloneQuestLog, newQuestLog, type QuestLog } from '../sim/quests';
import { sanitizeInventory, sanitizeMaterials, type Materials } from '../sim/inventory';
import { migrateVillageLooks, villageSaves, type VillageSave } from '../sim/village';
import { cloneCodex, newCodex, sanitizeCodex, type Codex } from '../sim/codex';
import { sanitizeGold } from '../sim/economy';
import { TICK_RATE } from '../sim/constants';

export const SAVE_VERSION = 12;
export const SAVE_KEY = 'golem.save';

export interface SaveV12 {
  version: 12;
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
    /** Gold (v10; older saves: 0). */
    gold: number;
  };
  /** World state. Optional in v1 files written before 2d (missing = defaults). */
  world: {
    /**
     * Look of every village (village id -> clean / ruined), all ids of villages.json present.
     * v4 (5d). Older saves had one `village` field set only by the 2d test switch: they
     * load with each village's default (the starting village ruined; restoring it comes with quests).
     */
    villages: Record<string, VillageSave>;
  };
  /** Quest log (quest id -> state + objective counters) and dialog flags (v5, 5e; older saves: empty). */
  progress: QuestLog;
  /** Settings that travel with the save (v6; older saves: defaults). */
  settings: SaveSettings;
  /** Observed enemies / drops (v6, sim/codex.ts; older saves: empty); v8: codex v2 with discovered nodes. */
  codex: Codex;
  /** Opening story shown (v10; older saves: true). */
  introSeen: boolean;
  /** Aşama 18 (v11): first-sight bubbles already shown ("speaker|state") and whether the elder's escort to the village is done. */
  story: StoryFlags;
  /** Aşama 19 (v12): seconds of play (older saves: 0). */
  playSec: number;
}
export interface StoryFlags {
  bubbles: string[];
  escort: boolean;
}
export type SaveData = SaveV12;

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
  // v10: cooldowns of done repeatable quests (ticks left).
  const cd = (o as { cd?: unknown }).cd;
  if (cd && typeof cd === 'object')
    for (const [id, t] of Object.entries(cd as Record<string, unknown>)) {
      const def = QUESTS_BY_ID.get(id);
      if (!def?.repeatable || out.q[id]?.s !== 'done' || typeof t !== 'number' || !(t > 0)) continue;
      (out.cd ??= {})[id] = Math.min(Math.floor(t), Math.round((def.cooldownSec ?? 0) * TICK_RATE) || 1);
    }
  // A done repeatable quest without a cooldown can be taken again.
  for (const id in out.q) if (out.q[id].s === 'done' && QUESTS_BY_ID.get(id)?.repeatable && !out.cd?.[id]) delete out.q[id];
  return out;
}

/** Every village at its default state (villages.json `defaultState`), then `given` (v9 entries) on top where valid. */
export const villageStates = (given?: unknown): Record<string, VillageSave> => villageSaves(given);

/** Where saves live. localStorage now; a cloud backend implements the same two calls. */
export interface SaveStorage {
  read(key: string): string | null;
  write(key: string, value: string): void;
  remove?(key: string): void;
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
  remove: (k) => {
    try {
      localStorage.removeItem(k);
    } catch {
      /* ignore */
    }
  },
};

export function makeSave(g: { level: number; xp: number; loadout: Loadout; inventory?: readonly string[]; materials?: Readonly<Materials>; x: number; z: number; skillRanks?: Readonly<Record<string, number>>; gold?: number }, villages?: Readonly<Record<string, VillageSave>>, now = new Date(), progress: QuestLog = newQuestLog(), extra: { settings?: SaveSettings; codex?: Codex; introSeen?: boolean; story?: StoryFlags; playSec?: number } = {}): SaveData {
  return {
    version: SAVE_VERSION,
    savedAt: now.toISOString(),
    golem: { level: g.level, xp: g.xp, loadout: { ...g.loadout }, inventory: [...(g.inventory ?? [])], materials: { ...(g.materials ?? {}) }, pos: { x: round(g.x), z: round(g.z) }, skillRanks: migrateSkillRanks(g.skillRanks), gold: sanitizeGold(g.gold) },
    world: { villages: villageStates(villages) },
    progress: cloneQuestLog(progress),
    settings: { ...DEFAULT_SAVE_SETTINGS, ...(extra.settings ?? {}) },
    codex: cloneCodex(extra.codex ?? newCodex()),
    introSeen: extra.introSeen ?? true,
    story: sanitizeStory(extra.story ?? { bubbles: [], escort: true }),
    playSec: sanitizePlaySec(extra.playSec),
  };
}

export const sanitizePlaySec = (v: unknown): number => (typeof v === 'number' && Number.isFinite(v) ? Math.max(0, Math.min(3.6e7, Math.floor(v))) : 0);

/** Story flags: strings only (at most 64), escort boolean. */
export function sanitizeStory(x: unknown): StoryFlags {
  const o = (x && typeof x === 'object' ? x : {}) as { bubbles?: unknown; escort?: unknown };
  const bubbles = Array.isArray(o.bubbles) ? o.bubbles.filter((b): b is string => typeof b === 'string' && b.length < 40).slice(0, 64) : [];
  return { bubbles: [...new Set(bubbles)], escort: o.escort === true };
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
  // v4-v8: look per village (ruined -> invaded, clean -> repaired); v9: state machine entries.
  const villages = s.version >= 9 ? villageSaves(w.villages) : migrateVillageLooks(s.version >= 4 ? w.villages : undefined);
  return {
    version: 12,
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
      // v1-v9: no gold yet.
      gold: s.version >= 10 ? sanitizeGold(g.gold) : 0,
    },
    world: { villages },
    // v1-v4: no quests yet -> empty log.
    progress: sanitizeQuestLog(s.version >= 5 ? (s as { progress?: unknown }).progress : undefined),
    // v1-v5: no settings / codex yet -> defaults (FPS HUD off), empty codex.
    settings: s.version >= 6 ? sanitizeSaveSettings((s as { settings?: unknown }).settings) : { ...DEFAULT_SAVE_SETTINGS },
    codex: s.version >= 6 ? sanitizeCodex((s as { codex?: unknown }).codex) : newCodex(),
    // v1-v9: a player who already played does not get the new intro.
    introSeen: s.version >= 10 ? (s as { introSeen?: unknown }).introSeen === true : true,
    // v1-v10: nothing seen yet, but an existing game does not replay the escort.
    story: s.version >= 11 ? sanitizeStory((s as { story?: unknown }).story) : { bubbles: [], escort: true },
    // v1-v11: no play time kept.
    playSec: s.version >= 12 ? sanitizePlaySec((s as { playSec?: unknown }).playSec) : 0,
  };
}

// Aşama 19: the single file became slots (src/save/slots.ts). `loadSave` = the newest slot, `writeSave` = the auto slot.

/** Village entry with hysteresis: inside below r, outside again only beyond r + exitMargin. */
export function villageEdge(wasInside: boolean, x: number, z: number, v: { x: number; z: number; r: number; exitMargin: number }): boolean {
  const d = Math.hypot(x - v.x, z - v.z);
  return wasInside ? d <= v.r + v.exitMargin : d < v.r;
}
