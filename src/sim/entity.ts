import type { QuestLog } from './quests';
import type { Codex } from './codex';
import type { Vec2 } from './math';
import type { Loadout } from './data';
import type { GatherState } from './nodes';

export type EntityId = number;
export type EntityKind = 'player' | 'enemy' | 'projectile';
export type Team = 0 | 1; // 0 = players, 1 = monsters

/** Airborne (with optional horizontal launch velocity, u/s), knocked down, blind: ticks left. */
export interface StatusState {
  air: number;
  airTotal: number;
  /** Arc peak of the current flight (u). */
  arc: number;
  vx: number;
  vz: number;
  /** Position at the previous tick (launch blocked check). */
  px: number;
  pz: number;
  down: number;
  blind: number;
}

export interface MoveState {
  /** Point-to-point movement (attack-move / AI). */
  active: boolean;
  target: Vec2;
  /** Analog direction from the joystick, length 0..1. Overrides target movement. */
  dir: Vec2;
}

export interface DodgeState {
  /** Ticks left in the current dash (0 = not dashing). Dashing = invulnerable. */
  activeTicks: number;
  cooldownTicks: number;
  cooldownTotal: number;
  dir: Vec2;
}

export type TelegraphShape =
  | { shape: 'circle'; radius: number }
  | { shape: 'cone'; radius: number; angle: number }
  | { shape: 'line'; length: number; width: number };

export interface AttackState {
  kind: 'melee' | 'ranged';
  damage: number;
  /** Reach in world units (measured edge to edge). */
  range: number;
  /** Total hit arc in degrees. */
  arc: number;
  windupTotal: number;
  /** >0 while winding up; the hit lands when it reaches 0. */
  windupTicks: number;
  cooldownTotal: number;
  cooldownTicks: number;
  critChance: number;
  critMult: number;
  telegraph?: TelegraphShape;
  projectile?: { speed: number; radius: number; life: number };
}

export interface SkillState {
  id: string;
  cooldownTotal: number;
  cooldownTicks: number;
}

export interface ProjectileState {
  vx: number;
  vz: number;
  damage: number;
  ttl: number;
  sourceId: EntityId;
}

/** Camp brain modes. */
export const CAMP_IDLE = 0;
export const CAMP_CHASE = 1;
export const CAMP_RETURN = 2;

export interface CampMember {
  id: string;
  slot: number;
  /** Home spot (where the slot spawns and where the enemy returns to). */
  hx: number;
  hz: number;
  mode: 0 | 1 | 2;
  notice: number;
  leash: number;
  /** Aşama 16 (village raiders): leash center (else the home spot). */
  lx?: number;
  lz?: number;
}

/**
 * Entities are plain, JSON-serializable data. No class instances, no references
 * to other objects (only IDs). Behaviour lives in systems.
 */
export interface Entity {
  id: EntityId;
  kind: EntityKind;
  team: Team;
  /** Asset id used by the renderer. The simulation never reads it. */
  visual: string;
  /** Enemy definition id (enemies.json) or '' for players/projectiles. */
  defId: string;
  pos: Vec2;
  /** Ground height under the entity (from the terrain; derived every tick). */
  y: number;
  /** Facing angle in radians, 0 = +Z. */
  facing: number;
  radius: number;
  moveSpeed: number;
  turnSpeed: number;
  move: MoveState;
  dodge: DodgeState;
  hp: number;
  maxHp: number;
  armor: number;
  attack: AttackState;
  skills: SkillState[];
  /** 0 while alive; counts ticks since death (entity is removed later). */
  deadTicks: number;
  /** Ticks left of a spawn animation during which the entity is passive. */
  spawnTicks: number;
  /** Obstacle detour state of chasing enemies (see ai.ts). */
  nav?: { x: number; z: number; t: number; detour: number; sign: number };
  /** Level: golems level up from XP (3c); enemies take theirs from enemies.json. */
  level: number;
  /** Golem XP toward the next level (players only). */
  xp?: number;
  /** Unequipped limbs (limb ids, newest last; players only, see sim/inventory.ts). */
  inventory?: string[];
  /** Equipped limbs (players): level-ups recompute the stats from these + the level. */
  loadout?: Loadout;
  /** Statuses (Aşama 13, systems/status.ts): ticks left; absent = none. */
  status?: StatusState;
  /** Visual height above the ground while airborne (u; render offset only, no collision). */
  lift?: number;
  /** Skill ranks (players; R13 groundwork): skill id -> rank, missing = 1. */
  skillRanks?: Record<string, number>;
  /** Quest log + dialog flags (players only, 5e; see sim/quests.ts). */
  quests?: QuestLog;
  /** Observed enemies / drops (players only, Aşama 10; see sim/codex.ts). */
  codex?: Codex;
  /** Carried materials: id -> amount (players only; at most MaterialDef.stack each). */
  materials?: Record<string, number>;
  /** Gold (players only, Aşama 16; 0..economy.json goldCap). */
  gold?: number;
  /** Gather under way (players, R5; sim/nodes.ts). */
  gather?: GatherState;
  /** Aşama 17 (players): tick of the last damage taken (well healing pauses after it). */
  hurtTick?: number;
  /** Aşama 17 (players): well healing accumulated since the last whole step (HP, fractional). */
  healAcc?: number;
  /** Camp membership of an enemy (undefined = free enemy: always hunts the nearest golem). */
  camp?: CampMember;
  projectile?: ProjectileState;
  ownerId?: number;
}
