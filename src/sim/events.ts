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
  | { type: 'death'; id: EntityId; x: number; z: number }
  | { type: 'dodge'; id: EntityId }
  | { type: 'skill'; id: EntityId; skill: string; x: number; z: number; radius: number }
  | { type: 'projectileHit'; id: EntityId; x: number; z: number }
  | { type: 'respawn'; id: EntityId; x: number; z: number }
  | { type: 'playerDied'; id: EntityId }
  | { type: 'xp'; id: EntityId; amount: number; x: number; z: number }
  | { type: 'levelUp'; id: EntityId; level: number; x: number; z: number }
  /** A limb fell to the ground (pickup id). */
  | { type: 'drop'; id: number; limbId: string; x: number; z: number }
  /** Golem `id` collected a limb (auto: the ground was full and the oldest limb was handed over). */
  | { type: 'pickup'; id: EntityId; pickupId: number; limbId: string; x: number; z: number; auto: boolean }
  /** A ground limb vanished: ground full and no golem had room. */
  | { type: 'pickupLost'; pickupId: number }
  /** Golem `id` stands on a limb but its inventory is full. */
  | { type: 'inventoryFull'; id: EntityId; x: number; z: number };
