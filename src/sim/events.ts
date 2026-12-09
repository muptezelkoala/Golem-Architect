import type { VillageProgress } from './data';
import type { CraftCheck } from './craft';
import type { EntityId, TelegraphShape } from './entity';

/**
 * Things that happened during a tick. The renderer/UI turn these into
 * animations, particles, sounds and damage numbers. They are also what a
 * server would broadcast in multiplayer.
 */
export type SimEvent =
  | { type: 'spawn'; id: EntityId }
  | { type: 'windup'; id: EntityId; ticks: number; x: number; z: number; facing: number; telegraph?: TelegraphShape }
  | { type: 'strike'; id: EntityId }
  | { type: 'damage'; target: EntityId; source: EntityId; amount: number; crit: boolean; x: number; z: number }
  /** Aşama 18: the elder's escort reached the welcome point. */
  | { type: 'escortDone' }
  /** Aşama 17: well healing (villages.json well), once per tickSec while it heals. */
  | { type: 'heal'; id: EntityId; amount: number; x: number; z: number }
  /** by (Aşama 10): the entity whose hit killed it (codex credits golem kills). */
  | { type: 'death'; id: EntityId; x: number; z: number; by?: EntityId }
  | { type: 'dodge'; id: EntityId }
  /** A skill went off. headbutt: facing + cone angle (deg), radius = reach. */
  | { type: 'skill'; id: EntityId; skill: string; kind: string; x: number; z: number; radius: number; facing?: number; angle?: number }
  /** A skill zone hit (Taş Tozu / Deprem, once per second). */
  | { type: 'zoneTick'; skill: string; kind: string; x: number; z: number; radius: number }
  /** A status started (Aşama 13): air = thrown up, launch = thrown forward, down = knocked down, blind. */
  | { type: 'status'; id: EntityId; status: 'air' | 'launch' | 'down' | 'blind'; x: number; z: number }
  /** A blind enemy's melee swing missed (Taş Tozu). */
  | { type: 'miss'; id: EntityId; x: number; z: number }
  /** An airborne enemy landed (then lies down for status.json landDown). */
  | { type: 'land'; id: EntityId; x: number; z: number }
  | { type: 'projectileHit'; id: EntityId; x: number; z: number }
  | { type: 'respawn'; id: EntityId; x: number; z: number }
  | { type: 'playerDied'; id: EntityId }
  | { type: 'xp'; id: EntityId; amount: number; x: number; z: number }
  | { type: 'levelUp'; id: EntityId; level: number; x: number; z: number }
  /** A stack of `count` `material` fell to the ground (pickup id). */
  | { type: 'drop'; id: number; material: string; count: number; x: number; z: number }
  /** Golem `id` collected `count` of a ground stack (auto: the ground was full and the oldest stack was handed over). */
  /** Craft command result (5d): 'ok' or why it was refused. */
  | { type: 'crafted'; id: EntityId; limb: string; result: CraftCheck | 'noStation' | 'invaded' }
  /** Quest log change of golem `id` (5e). */
  | { type: 'quest'; id: EntityId; quest: string; what: 'start' | 'progress' | 'ready' | 'deliver' | 'done' }
  /** Village state machine (Aşama 15, sim/village.ts): a village entered `state`. */
  | { type: 'villageState'; village: string; state: VillageProgress }
  /** Repair stage `stage` (1..stages) of a repairing village is done (the look of that stage's buildings changes). */
  | { type: 'villageStage'; village: string; stage: number }
  /** Attack / skill refused: golem `id` is inside a village safe zone without combat (5e). */
  | { type: 'combatBlocked'; id: EntityId }
  /** src (Aşama 10): enemy type the stack dropped from (codex). */
  | { type: 'pickup'; id: EntityId; pickupId: number; material: string; count: number; x: number; z: number; auto: boolean; src?: string }
  /** A ground stack vanished: ground full and no golem had room. */
  | { type: 'pickupLost'; pickupId: number }
  /** `world.debugLoot` only (5h, ?debugloot=1): one loot table row rolled for a dead enemy (row -1: the type has no table). */
  | { type: 'lootRoll'; enemyId: EntityId; enemy: string; row: number; material: string; chance: number; roll: number; hit: boolean; count: number; x: number; z: number }
  /** Gathering (R5): start / cancel / done (count = amount that fit; the node is depleted). */
  | { type: 'gather'; id: EntityId; node: number; what: 'start' | 'cancel' | 'done'; material: string; count: number; x: number; z: number; nodeType?: string }
  /** A depleted node grew back. */
  | { type: 'nodeRegrow'; node: number; x: number; z: number }
  /** Aşama 16: a trade done (gold: + earned / - paid). */
  | { type: 'trade'; id: EntityId; npc: string; material: string; count: number; buy: boolean; gold: number }
  /** Aşama 16 (R13): rank upgrade result (rank = the rank now). */
  | { type: 'rankUp'; id: EntityId; skill: string; rank: number; result: string }
  /** Golem `id` stands on a stack but already carries the most it can of that material. */
  | { type: 'materialFull'; id: EntityId; material: string; x: number; z: number };
