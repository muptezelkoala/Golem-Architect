import type { DialogAction } from './data';
import type { EntityId } from './entity';

/**
 * Every player intent becomes a Command. Commands are plain data so they can be
 * recorded, replayed or sent over the network later. The simulation is the only
 * thing that changes game state, and only by consuming commands.
 */
export type Command =
  | { type: 'MoveDir'; entityId: EntityId; x: number; z: number }
  | { type: 'MoveTo'; entityId: EntityId; x: number; z: number }
  | { type: 'Stop'; entityId: EntityId }
  | { type: 'Attack'; entityId: EntityId; targetId: EntityId }
  | { type: 'UseSkill'; entityId: EntityId; slot: number; x?: number; z?: number }
  | { type: 'Dodge'; entityId: EntityId }
  /** Craft a limb from carried materials (5d: only within reach of a craft station). */
  | { type: 'Craft'; entityId: EntityId; limbId: string }
  /** One dialog action while talking to NPC `npc` (5e: start / deliver / complete a quest, set a flag). */
  | { type: 'Dialog'; entityId: EntityId; npc: string; action: DialogAction }
  /** Gather node `node` (index in world.nodes; R5): in reach, ready, room in the stack. */
  | { type: 'Gather'; entityId: EntityId; node: number }
  /** Aşama 16: buy / sell `count` of `material` with trader NPC `npc` (in reach). */
  | { type: 'Trade'; entityId: EntityId; npc: string; material: string; count: number; buy: boolean }
  /** Aşama 16 (R13): upgrade `skill` one rank at master NPC `npc` (in reach). */
  | { type: 'RankUp'; entityId: EntityId; npc: string; skill: string }
  /** Bring a dead player back at a location (full health). */
  | { type: 'Respawn'; entityId: EntityId; x: number; z: number };

export type CommandType = Command['type'];

/** A command scheduled for a specific simulation tick. */
export interface TickCommand {
  tick: number;
  cmd: Command;
}
