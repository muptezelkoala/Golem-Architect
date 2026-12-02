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
  | { type: 'wave'; index: number; total: number }
  | { type: 'stageClear' }
  | { type: 'playerDied'; id: EntityId };
