import type { Command } from './commands';
import type { Entity, EntityId, EntityKind } from './entity';
import { ARENA_HALF_SIZE, DODGE } from './constants';
import { clamp, quantize } from './math';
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
      move: { active: false, target: { x: p.x, z: p.z }, dir: { x: 0, z: 0 } },
      dodge: { activeTicks: 0, cooldownTicks: 0, cooldownTotal: DODGE.cooldownTicks, dir: { x: 0, z: 1 } },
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
      case 'MoveDir': {
        // Clamp to unit length so a modified client can't move faster.
        const len = Math.sqrt(c.x * c.x + c.z * c.z);
        const k = len > 1 ? 1 / len : 1;
        e.move.dir.x = quantize(c.x * k);
        e.move.dir.z = quantize(c.z * k);
        break;
      }
      case 'Stop':
        e.move.active = false;
        e.move.dir.x = e.move.dir.z = 0;
        break;
      case 'Dodge': {
        const d = e.dodge;
        if (d.cooldownTicks > 0 || d.activeTicks > 0) break;
        // Dash toward the joystick direction, or forward if standing still.
        let dx = e.move.dir.x;
        let dz = e.move.dir.z;
        const len = Math.sqrt(dx * dx + dz * dz);
        if (len < 0.1) {
          dx = Math.sin(e.facing);
          dz = Math.cos(e.facing);
        } else {
          dx /= len;
          dz /= len;
        }
        d.dir.x = quantize(dx);
        d.dir.z = quantize(dz);
        d.activeTicks = DODGE.durationTicks;
        d.cooldownTicks = d.cooldownTotal;
        e.facing = quantize(Math.atan2(dx, dz));
        e.move.active = false;
        break;
      }
      // Implemented in stage 2 (combat & skills).
      case 'Attack':
      case 'UseSkill':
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
