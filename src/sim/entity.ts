import type { Vec2 } from './math';

export type EntityId = number;
export type EntityKind = 'player' | 'enemy' | 'projectile';

export interface MoveState {
  /** Point-to-point movement (used later for attack-move / AI). */
  active: boolean;
  target: Vec2;
  /** Analog direction from the joystick, length 0..1. Overrides target movement. */
  dir: Vec2;
}

export interface DodgeState {
  /** Ticks left in the current dash (0 = not dashing). */
  activeTicks: number;
  /** Ticks until dodge can be used again. */
  cooldownTicks: number;
  /** Total cooldown length (for UI fill). */
  cooldownTotal: number;
  dir: Vec2;
}

/**
 * Entities are plain, JSON-serializable data. No class instances, no references
 * to other objects (only IDs). Behaviour lives in systems.
 */
export interface Entity {
  id: EntityId;
  kind: EntityKind;
  /** Asset id used by the renderer to pick a visual. Simulation never reads it. */
  visual: string;
  pos: Vec2;
  /** Facing angle in radians, 0 = +Z. */
  facing: number;
  radius: number;
  /** Units per second. */
  moveSpeed: number;
  /** Radians per second. */
  turnSpeed: number;
  move: MoveState;
  dodge: DodgeState;
  /** Optional owner (e.g. which player controls it). Useful for multiplayer later. */
  ownerId?: number;
}
