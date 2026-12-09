import campsJson from '../data/camps.json';
import activationJson from '../data/activation.json';
import enemiesJson from '../data/enemies.json';
import levelsJson from '../data/levels.json';
import limbsJson from '../data/limbs.json';
import lootJson from '../data/loot.json';
import skillsJson from '../data/skills.json';
import statusJson from '../data/status.json';
import materialsJson from '../data/materials.json';
import recipesJson from '../data/recipes.json';
import worldJson from '../data/world.json';
import villagesJson from '../data/villages.json';
import questsJson from '../data/quests.json';
import dialogsJson from '../data/dialogs.json';
import npcsJson from '../data/npcs.json';
import economyJson from '../data/economy.json';
import introJson from '../data/intro.json';
import { Terrain, type TerrainDef } from '../world/terrain';
import mapJson from '../data/map.json';
import type { TelegraphShape } from './entity';

/** Game content lives in src/data/*.json. These are their types. */

export type Rarity = 'common' | 'rare' | 'epic' | 'legendary';
export type SlotId = 'head' | 'chest' | 'arm_l' | 'arm_r' | 'leg_l' | 'leg_r';
export const SLOTS: SlotId[] = ['head', 'chest', 'arm_l', 'arm_r', 'leg_l', 'leg_r'];

export interface GolemStats {
  maxHp: number;
  armor: number;
  damage: number;
  attackSpeed: number;
  moveSpeed: number;
  critChance: number;
  critMult: number;
  range: number;
  dodgeCooldown: number;
}

export interface LimbDef {
  id: string;
  name: string;
  slot: SlotId;
  rarity: Rarity;
  level: number;
  stats: Partial<GolemStats>;
  visual: { shape: string; seed: number };
}

export interface EnemyDef {
  name: string;
  visual: string;
  hp: number;
  speed: number;
  radius: number;
  armor: number;
  scale: number;
  /** Camp enemies notice a golem within this distance (center to center); camps can override. */
  notice?: number;
  /** Enemy level (XP scaling by level difference, shown later on target frames). */
  level?: number;
  /** XP for killing it at an equal level (see levels.json levelDiff). */
  xp?: number;
  attack: {
    kind: 'melee' | 'ranged';
    damage: number;
    range: number;
    arc: number;
    windup: number;
    cooldown: number;
    telegraph?: TelegraphShape;
    projectile?: { speed: number; radius: number; life: number };
    keepDistance?: number;
  };
}

export interface CampDef {
  id: string;
  name: string;
  x: number;
  z: number;
  /** Members stand on a circle of this radius around the camp center. */
  spread: number;
  members: { enemy: string; count: number }[];
  /** Overrides of the defaults (and of the enemy's own `notice`). */
  notice?: number;
  leash?: number;
  respawn?: number;
  clearedRespawn?: number;
  clearing?: number;
  /** Aşama 15 (village raiders): explicit home points (world x, z) instead of the spread circle. */
  points?: [number, number][];
  /** Spawns once: an emptied slot never refills. */
  once?: boolean;
  /** Aşama 16 (village raiders): the leash is measured from the camp center (x, z), not from each member's home. */
  leashCenter?: boolean;
}

export interface CampsData {
  defaults: {
    /** Fallback notice distance when neither the camp nor the enemy sets one. */
    notice: number;
    /** A chaser gives up and walks home when it is this far from its camp spot. */
    leash: number;
    /** Seconds from a corpse disappearing until the slot refills (no matter where the golem is). */
    respawn: number;
    /** Once every slot of a camp is empty, all of them refill at most this many seconds later. */
    clearedRespawn: number;
    /** Bake: no trees / bushes / rocks within spread + clearing of the camp center (enemies stay visible). */
    clearing: number;
    /** Share of max HP regained per second while walking home (full HP on arrival). */
    regenPerSec: number;
  };
  camps: CampDef[];
}

/** Player death sequence (data/world.json `death`), seconds from the moment of death. */
export interface DeathDef {
  /** Limbs tumble to the ground for this long. */
  collapse: number;
  /** The golem shatters into pieces and dust. */
  shatterAt: number;
  /** The screen starts fading to black, over `fadeOut` seconds. */
  fadeOutAt: number;
  fadeOut: number;
  /** Seconds the screen stays black (the line of text shows); the golem respawns at its end. */
  hold: number;
  /** Fade from black after the respawn. */
  fadeIn: number;
  text: string;
}

/** Seconds from death until the Respawn command. */
export const deathRespawnAt = (d: DeathDef): number => d.fadeOutAt + d.fadeOut + d.hold;

export interface WorldDef {
  theme: string;
  /** Walkable square half size (world units). */
  halfSize: number;
  /** Walkable limit (<= halfSize): where closed road ends / the world border stop movement. */
  walkHalf?: number;
  spawn: { x: number; z: number };
  respawn: { x: number; z: number };
  /** The starting village: entering it autosaves (3d). Outside again only beyond r + exitMargin. */
  village: { name: string; x: number; z: number; r: number; exitMargin: number };
  death: DeathDef;
  chunkSize: number;
  loadRadius: number;
  terrain: TerrainDef;
}

/** Level curve and per-level growth (data/levels.json, step 3c). */
export interface LevelsData {
  /** xpToNext[i]: XP needed to go from level i+1 to i+2. Max level = length + 1. */
  xpToNext: number[];
  /** Added to the golem's base stats on every level up (on top of the limbs). */
  /** Added per level above 1 (level bonus = perLevel × (level − 1)); any golem stat. */
  perLevel: Partial<GolemStats>;
  levelUpHeal: boolean;
  /** XP share by level difference d = enemy level - golem level. */
  levelDiff: { grace: number; below: number; above: number; aboveCap: number; minShare: number };
  /** Every living golem within this distance of a kill gets the XP. */
  shareRange: number;
  /** Aşama 17: enemy HP / attack damage multipliers applied when enemies.json is loaded (missing type = 1). */
  enemyBalance?: EnemyBalance;
}
export interface EnemyBalance {
  hpScale: number;
  hp: Record<string, number>;
  damage: Record<string, number>;
}

export const LEVELS = levelsJson as unknown as LevelsData;
export const MAX_LEVEL = LEVELS.xpToNext.length + 1;

/** XP needed for the next level (Infinity at the max level). */
export const xpToNext = (level: number): number => (level >= MAX_LEVEL ? Infinity : LEVELS.xpToNext[Math.max(1, level) - 1]);

/** XP a golem of `golemLevel` earns for killing an enemy of `enemyLevel` worth `xp` at an equal level. */
export function xpForKill(xp: number, enemyLevel: number, golemLevel: number): number {
  const L = LEVELS.levelDiff;
  const d = enemyLevel - golemLevel;
  let k = 1;
  if (d < -L.grace) k = Math.max(L.minShare, 1 - (-d - L.grace) * L.below);
  else if (d > L.grace) k = Math.min(L.aboveCap, 1 + (d - L.grace) * L.above);
  return Math.max(1, Math.round(xp * k));
}

/** Stats grow in fractional steps (1.2 damage per level): keep them on a fixed grid so sums stay exact. */
export const quantizeStat = (v: number): number => Math.round(v * 1000) / 1000;

/** enemies.json with levels.json enemyBalance applied (Aşama 17): hp = round(hp × hpScale × hp[type]), damage = round(damage × damage[type]). */
export function balancedEnemies(raw: Record<string, EnemyDef>, b: EnemyBalance | undefined): Record<string, EnemyDef> {
  const out: Record<string, EnemyDef> = {};
  for (const [id, d] of Object.entries(raw)) {
    const hp = Math.max(1, Math.round(d.hp * (b?.hpScale ?? 1) * (b?.hp[id] ?? 1)));
    const damage = Math.max(1, Math.round(d.attack.damage * (b?.damage[id] ?? 1)));
    out[id] = { ...d, hp, attack: { ...d.attack, damage } };
  }
  return out;
}
/** Raw enemies.json (before enemyBalance). */
export const ENEMIES_RAW = enemiesJson as unknown as Record<string, EnemyDef>;
export const ENEMIES = balancedEnemies(ENEMIES_RAW, LEVELS.enemyBalance);
export const CAMPS = campsJson as unknown as CampsData;

/** World streaming (R1, Aşama 11): which camps live (see activation.json `_doc`, sim/systems/camps.ts). */
export interface ActivationDef {
  viewDistance: number;
  margin: number;
  hysteresis: number;
  maxActive: number;
  synthetic: { membersPerCamp: number; minRadius: number; maxRadius: number };
}
export const ACTIVATION = activationJson as unknown as ActivationDef;
export const LIMB_BASE = limbsJson.base as GolemStats;
export const LIMBS = limbsJson.items as unknown as LimbDef[];
export const LIMBS_BY_ID = new Map(LIMBS.map((l) => [l.id, l]));
/** materials.json: craft inputs dropped by enemies (loot from the villages). */
export interface MaterialDef {
  id: string;
  name: string;
  /** "#rrggbb": ground stone + pickup text. */
  color: string;
  /** Most a golem can carry of this material. */
  stack: number;
  /** 5h: ground stone x/y/z proportions (instance scale of the one shared model). */
  pickupScale?: [number, number, number];
}
export const MATERIALS = (materialsJson as unknown as { items: MaterialDef[] }).items;
export const MATERIALS_BY_ID = new Map(MATERIALS.map((m) => [m.id, m]));

/** recipes.json: a limb from materials (limbs are only obtained by crafting). */
export interface RecipeDef {
  /** limbs.json id; also the recipe's id. */
  limb: string;
  /** Material id -> amount. */
  cost: Record<string, number>;
  /** Village the recipe needs (not used yet: null = anywhere). */
  village: string | null;
}
export const RECIPES = (recipesJson as unknown as { recipes: RecipeDef[] }).recipes;
export const RECIPES_BY_LIMB = new Map(RECIPES.map((r) => [r.limb, r]));

/** One drop roll of an enemy: `chance` (0..1) for a stack of min..max of `material`. */
export interface DropDef {
  material: string;
  chance: number;
  min: number;
  max: number;
}

/** loot.json: material drops per enemy type, limb inventory and ground limits (step 6). */
export interface LootDef {
  /** Limb inventory slots of a golem (crafted, unequipped limbs). */
  inventoryCapacity: number;
  pickup: {
    /** At most this many stacks on the ground at once (oldest is auto-collected / removed). */
    maxOnGround: number;
    /** A golem collects a stack within this distance (center to pickup). */
    collectRadius: number;
    /** Drops land within +-scatter/2 of the dead enemy. */
    scatter: number;
  };
  /** Per enemy id: independent drop rolls. */
  drops: Record<string, DropDef[]>;
  /** Aşama 16: gold stack of every kill ([min, max] per enemy id) and its look on the ground. */
  gold?: { color: string; pickupScale?: [number, number, number]; drops: Record<string, [number, number]> };
}
export const LOOT = lootJson as unknown as LootDef;
/** Aşama 16: gold is not a material (no stack, not crafted) but lies on the ground like one (pickup id 'gold'). */
export const GOLD_ID = 'gold';
/** Display look of a ground stack: a material, or gold (name, colour, shape). */
export function pickupLook(id: string): Pick<MaterialDef, 'name' | 'color' | 'pickupScale'> | undefined {
  if (id === GOLD_ID) return { name: 'Altın', color: LOOT.gold?.color ?? '#ffd84a', pickupScale: LOOT.gold?.pickupScale };
  return MATERIALS_BY_ID.get(id);
}
export const WORLD = worldJson as unknown as WorldDef;

/** Map screen look (Aşama 10; positions come from villages, camps, world terrain and the baked layout). */
export type MapIconShape = 'arrow' | 'house' | 'dot' | 'camp' | 'ring' | 'anvil';
export interface MapIcon { shape: MapIconShape; color: string; size: number }
export type MapIconId = 'golem' | 'village' | 'npc' | 'camp' | 'station' | 'target';
export interface MapDef {
  pxPerUnit: number;
  light: [number, number];
  shade: number;
  zoom: { min: number; max: number };
  tapPx: number;
  forest: { radius: number; rockRadius: number };
  colors: Record<'lowGrass' | 'highGrass' | 'forest' | 'rock' | 'road' | 'wet' | 'water' | 'village' | 'outside' | 'label', string>;
  icons: Record<MapIconId, MapIcon>;
  enemy: { color: string; radius: number };
  markers: { x: number; z: number; icon: string; label?: string }[];
}
export const MAP = mapJson as unknown as MapDef;
/** Ground height model shared by sim, bake, workers and renderer (static world data). */
export const TERRAIN = new Terrain(WORLD.terrain);

/** Equipped limb id per slot. */
export type Loadout = Record<SlotId, string>;

export const DEFAULT_LOADOUT: Loadout = {
  head: 'head_common',
  chest: 'chest_common',
  arm_l: 'arm_l_common',
  arm_r: 'arm_r_common',
  leg_l: 'leg_l_common',
  leg_r: 'leg_r_common',
};

/** Sum base stats with every equipped limb. */
/** Stats a golem gets from its level alone (levels.json perLevel × (level − 1)). */
export function levelBonus(level: number): Partial<GolemStats> {
  const n = Math.max(1, Math.min(MAX_LEVEL, Math.floor(level))) - 1;
  const out: Partial<GolemStats> = {};
  for (const [k, v] of Object.entries(LEVELS.perLevel)) out[k as keyof GolemStats] = (v as number) * n;
  return out;
}

/** Golem stats: base + limbs + level bonus (then the caps). */
export function computeStats(loadout: Loadout, level = 1): GolemStats {
  const s: GolemStats = { ...LIMB_BASE };
  for (const slot of SLOTS) {
    const limb = LIMBS_BY_ID.get(loadout[slot]);
    if (!limb) continue;
    for (const [k, v] of Object.entries(limb.stats)) s[k as keyof GolemStats] += v as number;
  }
  for (const [k, v] of Object.entries(levelBonus(level))) s[k as keyof GolemStats] += v as number;
  s.dodgeCooldown = Math.max(0.4, s.dodgeCooldown);
  s.critChance = Math.min(0.75, s.critChance);
  return s;
}

/** skills.json: the golem's four skills (button order), unlocked by level (Aşama 13: R7 revision). */
export type SkillKind = 'groundSlam' | 'dustField' | 'headbutt' | 'quake';
/** R13 groundwork: per-rank multipliers (rank 1 = index 0) and the unlock condition. */
export interface SkillRank {
  damage: number;
  /** Radius / range / launch distance. */
  area: number;
  cooldown: number;
  /** Zone and status durations. */
  duration: number;
  unlock: { level: number };
  /** R13 (Aşama 16): price of upgrading TO this rank at the master NPC (rank 1: none). */
  cost?: { gold: number; materials?: Record<string, number> };
}
export interface SkillDef {
  /** Skills window text (Aşama 10). */
  desc?: string;
  id: string;
  name: string;
  /** Button icon (ui/icons.ts). */
  icon: string;
  kind: SkillKind;
  unlockLevel: number;
  /** Seconds. */
  cooldown: number;
  /** × the golem's attack damage (zones: per one-second hit). */
  damageMult: number;
  /** Area radius (groundSlam, dustField, quake). */
  radius?: number;
  /** Cone reach (headbutt) and its full angle in degrees. */
  range?: number;
  angle?: number;
  knockback?: number;
  /** groundSlam: seconds airborne. */
  airborne?: number;
  /** headbutt: launch distance of an airborne enemy (u). */
  launch?: number;
  /** Zone seconds (dustField, quake). */
  duration?: number;
  /** dustField: incoming damage multiplier for the owner's team inside. */
  damageTaken?: number;
  /** dustField: blind seconds and chance per one-second hit. */
  blind?: number;
  blindChance?: number;
  /** quake: knockdown seconds and chance per one-second hit. */
  down?: number;
  downChance?: number;
  ranks: SkillRank[];
}
const skillsData = skillsJson as unknown as { skills: SkillDef[]; legacyIds: Record<string, string> };
export const SKILLS = skillsData.skills;
/** Old skill ids (before Aşama 13) -> new ids, by button order (save / snapshot migration). */
export const SKILL_LEGACY_IDS: Readonly<Record<string, string>> = skillsData.legacyIds;
const NO_RANK: SkillRank = { damage: 1, area: 1, cooldown: 1, duration: 1, unlock: { level: 1 } };
/** Rank multipliers (1-based rank, clamped to the defined ranks). */
export const skillRank = (def: SkillDef, rank = 1): SkillRank => def.ranks[Math.max(0, Math.min(def.ranks.length - 1, Math.floor(rank) - 1))] ?? NO_RANK;

/** Skill ranks (R13): old ids mapped, unknown ids dropped, ranks clamped to the defined ranks (>= 1). */
export function migrateSkillRanks(v: unknown): Record<string, number> {
  const out: Record<string, number> = {};
  if (!v || typeof v !== 'object') return out;
  // Current ids first, then old aliases only where the current id is missing.
  for (const legacy of [false, true])
    for (const [k, r] of Object.entries(v as Record<string, unknown>)) {
      if ((k in SKILL_LEGACY_IDS) !== legacy) continue;
      const id = legacy ? SKILL_LEGACY_IDS[k] : k;
      const def = SKILLS_BY_ID.get(id);
      if (!def || typeof r !== 'number' || !Number.isFinite(r) || id in out) continue;
      out[id] = Math.max(1, Math.min(def.ranks.length, Math.floor(r)));
    }
  return out;
}

/** status.json (Aşama 13): airborne / knockdown / blind / launch parameters (seconds, u). */
export interface StatusData {
  airborne: { arcHeight: number; landDown: number };
  blind: { wanderMult: number; turnSec: number };
  launch: { sec: number; arcHeight: number; blockedFrac: number };
}
export const STATUS = statusJson as unknown as StatusData;
export const SKILLS_BY_ID = new Map(SKILLS.map((s) => [s.id, s]));

/** villages.json (5d): villages with a safe zone, and interactable objects (craft station). */
export type VillageLook = 'clean' | 'ruined';
/** Village state machine (R2/R3, Aşama 15): invaded -> cleared -> repairing -> repaired. */
export type VillageProgress = 'invaded' | 'cleared' | 'repairing' | 'repaired';
export const VILLAGE_PROGRESS: readonly VillageProgress[] = ['invaded', 'cleared', 'repairing', 'repaired'];
/** One house of a village (villages.json buildings): village.json item index, repair stage, door point, fire points. */
export interface VillageBuildingDef {
  item: number;
  stage: number;
  door: [number, number];
  fires: [number, number, number][];
}
export interface VillagerDef {
  house: number;
  spot: [number, number];
  /** Aşama 16: waypoints between the door and the spot (village-relative; none = straight). */
  path?: [number, number][];
  color: string;
  scale: number;
}
export interface VillageDef {
  id: string;
  name: string;
  x: number;
  z: number;
  /** Enemies never enter this circle and never target a golem inside it. */
  safeRadius: number;
  /** Counted as outside again only beyond safeRadius + exitMargin (no flicker at the edge). */
  exitMargin: number;
  /** State when the save has no entry for this village (Aşama 15: invaded). */
  defaultState: VillageProgress;
  /** Aşama 18: the elder's walk from the bridge to the village (village-relative points). */
  escort?: { start: { x: number; z: number }; route: [number, number][]; welcome: { x: number; z: number; rot: number }; speedFactor: number; waitDist: number; resumeDist: number };
  /** Aşama 17: spawn point (new game, after death) while the village is not repaired; relative to the village. */
  outsideSpawn?: { x: number; z: number };
  /** Aşama 17: spawn point once repaired (by the well); relative to the village. */
  insideSpawn?: { x: number; z: number };
  /** Aşama 17: state the safe zone turns on at (default cleared). */
  safeZoneFrom?: 'cleared' | 'repaired';
  /** Aşama 17: healing well (relative x/z, radius u); heals from `healFrom` on. */
  well?: { x: number; z: number; radius: number; healFrom: VillageProgress; fullSec: number; hurtPauseSec: number; tickSec: number };
  /** Fires die down over this many seconds after the village is cleared. */
  extinguishSec?: number;
  repair?: { totalSec: number; stages: number };
  /** Raiders inside the village while invaded: a camp that spawns once (never refills). Points relative to the village. */
  raiders?: { name: string; members: { enemy: string; count: number }[]; points: [number, number][]; leashMargin?: number };
  buildings?: VillageBuildingDef[];
  villagers?: { radius: number; list: VillagerDef[] };
  /** false: a golem inside the safe zone can't attack or use skills (5e). */
  allowCombatInside?: boolean;
}
export type InteractAction = 'openCraft' | 'talk';
export interface InteractableDef {
  id: string;
  type: string;
  /** Village it belongs to; x/z are relative to that village's center. */
  village: string;
  x: number;
  z: number;
  /** Reach from the golem's center. */
  range: number;
  action: InteractAction;
  /** Prompt text. */
  label: string;
  /** NPC id (talk). */
  npc?: string;
  /** Aşama 16: crafting is allowed within reach (the smith NPC; stations are type craftStation). */
  craft?: boolean;
}
export const VILLAGES = villagesJson.villages as unknown as VillageDef[];
export const VILLAGES_BY_ID = new Map(VILLAGES.map((v) => [v.id, v]));
export const INTERACTABLES = villagesJson.interactables as InteractableDef[];

/** npcs.json (5e; Aşama 16: roles, unlock, walk-in paths): talking villagers, placed like interactables. */
export type NpcRole = 'elder' | 'smith' | 'gatherer' | 'trader' | 'master';
export type NpcOpen = 'craft' | 'trade' | 'master';
export interface NpcRoleDef {
  label: string;
  glyph: string;
  color: string;
  /** Aşama 17: interaction button text (default 'Konuş'). */
  prompt?: string;
  /** Aşama 17: the button skips the dialog and opens the NPC's `open` window. */
  direct?: boolean;
}
export interface NpcDef {
  id: string;
  role?: NpcRole;
  name: string;
  village: string;
  x: number;
  z: number;
  /** Facing in degrees (0 = +z). */
  rot: number;
  dialog: string;
  range: number;
  /** Unused since Aşama 15 (procedural humanoid); kept for old data. */
  visual?: string;
  /** Aşama 16: shown / interactable from this village state on (stage: finished repair stages while repairing). */
  unlock?: { state: VillageProgress; stage?: number };
  /** Walk-in start once unlocked: a house door (villages.json buildings index); none = the outside spot / already there. */
  from?: { house: number };
  /** Waypoints between the start and the spot (village-relative). */
  path?: [number, number][];
  /** Window this NPC opens (dialog action `open`). */
  open?: NpcOpen;
  /** Body circle the golem can't walk through (5f; enemies ignore it). */
  radius?: number;
  /** Aşama 15: where the NPC waits while its village is invaded (relative to the village). */
  outside?: { x: number; z: number; rot: number };
  /** Villager look (procedural humanoid): tint and size. */
  color?: string;
  scale?: number;
}
/** villages.json villagerLook (render): walking speed and idle sway of the procedural villagers. */
export interface VillagerLookDef {
  walkSpeed: number;
  bobHz: number;
  bobAmp: number;
  height: number;
}
export const VILLAGER_LOOK: VillagerLookDef = { walkSpeed: 2.2, bobHz: 0.6, bobAmp: 0.04, height: 1.75, ...((villagesJson as unknown as { villagerLook?: Partial<VillagerLookDef> }).villagerLook ?? {}) };
/** villages.json marker (5g): the NPC "!"/"?" marker's look and placement. */
export interface MarkerDef {
  sizePx: number;
  outlinePx: number;
  heightAboveGround: number;
  maxDistance: number;
}
export const MARKER: MarkerDef = { sizePx: 66, outlinePx: 4, heightAboveGround: 2.3, maxDistance: 18, ...((villagesJson as unknown as { marker?: Partial<MarkerDef> }).marker ?? {}) };
export const NPCS = (npcsJson as unknown as { npcs: NpcDef[] }).npcs;
export const NPC_ROLES = (npcsJson as unknown as { roles: Record<NpcRole, NpcRoleDef> }).roles;

/** economy.json (R4, Aşama 16): gold cap, trader prices / stock / restock. */
export interface EconomyDef {
  goldCap: number;
  buyMult: number;
  restockSec: number;
  sell: Record<string, number>;
  stock: Record<string, number>;
}
export const ECONOMY = economyJson as unknown as EconomyDef;

/** intro.json (R11, Aşama 16): opening story pages (placeholder text). */
export const INTRO = introJson as unknown as { pages: { title: string; text: string }[] };
export const NPCS_BY_ID = new Map(NPCS.map((n) => [n.id, n]));

/** quests.json (5e). */
export type Objective =
  | { type: 'kill'; enemy: string | null; count: number; label?: string }
  | { type: 'collect'; material: string; count: number; label?: string }
  | { type: 'deliver'; materials: Record<string, number>; label?: string }
  | { type: 'craft'; limb: string | null; count: number; label?: string }
  | { type: 'reach'; village?: string; x?: number; z?: number; r: number; label?: string }
  | { type: 'clear'; village: string; label?: string };
export interface QuestDef {
  id: string;
  name: string;
  desc: string;
  giver: string | null;
  turnIn: string | null;
  objectives: Objective[];
  rewards: { xp?: number; gold?: number; materials?: Record<string, number>; village?: { id: string; action: 'repair' } };
  next?: string | null;
  /** Aşama 16: can be taken again cooldownSec after it was done (cooldown in the quest log / save). */
  repeatable?: boolean;
  cooldownSec?: number;
}
export const QUESTS = (questsJson as unknown as { quests: QuestDef[] }).quests;
export const QUESTS_BY_ID = new Map(QUESTS.map((q) => [q.id, q]));

/** dialogs.json (5e). */
export type DialogCond =
  | { quest: string; is: 'none' | 'active' | 'ready' | 'done' }
  | { hasMaterials: Record<string, number> }
  | { canDeliver: string }
  | { flag: string; set: boolean }
  | { village: string; is: VillageProgress[] };
export type DialogAction = { startQuest: string } | { completeQuest: string } | { deliver: string } | { setFlag: string } | { open: NpcOpen };
export interface DialogChoice {
  text: string;
  if?: DialogCond[];
  actions?: DialogAction[];
  goto: string | null;
}
export interface DialogNode {
  speaker?: string;
  text?: string;
  choices?: DialogChoice[];
  /** 5h: list the missing deliver materials of this quest with their sources under the text. */
  missing?: { quest: string; title: string };
  next?: { if?: DialogCond[]; goto: string }[];
}
export interface DialogDef {
  id: string;
  start: string;
  nodes: Record<string, DialogNode>;
}
export const DIALOGS = (dialogsJson as unknown as { dialogs: DialogDef[] }).dialogs;
export const DIALOGS_BY_ID = new Map(DIALOGS.map((d) => [d.id, d]));
