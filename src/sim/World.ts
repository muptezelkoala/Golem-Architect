import type { Command } from './commands';
import type { Entity, EntityId, EntityKind } from './entity';
import { ARENA_HALF_SIZE } from './constants';
import { clamp } from './math';
import { Rng } from './rng';
import { movementSystem } from './systems/movement';

export interface WorldSnapshot {
  version: 1;
  tick: number;
  nextId: number;
  rngState: number;
  entities: Entity[];
}

export interface SpawnParams {
  kind: EntityKind;
  visual: string;
  x: number;
  z: number;
  radius?: number;
  moveSpeed?: number;
  ownerId?: number;
}

/**
 * Authoritative game state. Knows nothing about rendering, input devices or DOM.
 * Advance it only through step(commands).
 */
export class World {
  tick = 0;
  private nextId = 1;
  readonly entities = new Map<EntityId, Entity>();
  readonly rng: Rng;

  constructor(seed = 1) {
    this.rng = new Rng(seed);
  }

  spawn(p: SpawnParams): Entity {
    const e: Entity = {
      id: this.nextId++,
      kind: p.kind,
      visual: p.visual,
      pos: { x: p.x, z: p.z },
      facing: 0,
      radius: p.radius ?? 0.5,
      moveSpeed: p.moveSpeed ?? 5,
      turnSpeed: Math.PI * 4,
      move: { active: false, target: { x: p.x, z: p.z } },
      ownerId: p.ownerId,
    };
    this.entities.set(e.id, e);
    return e;
  }

  despawn(id: EntityId): void {
    this.entities.delete(id);
  }

  get(id: EntityId): Entity | undefined {
    return this.entities.get(id);
  }

  /** Advance exactly one fixed tick. */
  step(commands: readonly Command[]): void {
    for (const c of commands) this.apply(c);
    movementSystem(this.entities.values());
    this.tick++;
  }

  private apply(c: Command): void {
    const e = this.entities.get(c.entityId);
    if (!e) return;
    switch (c.type) {
      case 'MoveTo': {
        const lim = ARENA_HALF_SIZE - e.radius;
        e.move.target.x = clamp(c.x, -lim, lim);
        e.move.target.z = clamp(c.z, -lim, lim);
        e.move.active = true;
        break;
      }
      case 'Stop':
        e.move.active = false;
        break;
      // Implemented in later stages (combat, skills, dodge).
      case 'Attack':
      case 'UseSkill':
      case 'Dodge':
        break;
    }
  }

  serialize(): WorldSnapshot {
    return {
      version: 1,
      tick: this.tick,
      nextId: this.nextId,
      rngState: this.rng.state,
      entities: structuredClone([...this.entities.values()]),
    };
  }

  static deserialize(s: WorldSnapshot): World {
    const w = new World();
    w.tick = s.tick;
    w.nextId = s.nextId;
    w.rng.state = s.rngState;
    for (const e of structuredClone(s.entities)) w.entities.set(e.id, e);
    return w;
  }
}
