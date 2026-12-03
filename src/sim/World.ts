import type { Command } from './commands';
import { ARENA_HALF_SIZE, DODGE, TICK_RATE } from './constants';
import { computeStats, ENEMIES, TERRAIN, type Loadout } from './data';
import type { Entity, EntityId, Team } from './entity';
import type { SimEvent } from './events';
import { clamp, quantize } from './math';
import { Rng } from './rng';
import { aiSystem } from './systems/ai';
import { applyAttackCommand, applySkillCommand, attackSystem, projectileSystem } from './systems/combat';
import { movementSystem, separationSystem } from './systems/movement';

export interface WorldSnapshot {
  version: 4;
  halfSize: number;
  tick: number;
  nextId: number;
  rngState: number;
  entities: Entity[];
}

/** Ticks a dead enemy stays in the world (death animation), then it is removed. */
const CORPSE_TICKS = TICK_RATE * 2;

const secondsToTicks = (s: number) => Math.max(1, Math.round(s * TICK_RATE));

/**
 * Authoritative game state. Knows nothing about rendering, input devices or DOM.
 * Advance it only through step(commands).
 */
export class World {
  tick = 0;
  private nextId = 1;
  readonly entities = new Map<EntityId, Entity>();
  readonly rng: Rng;
  /** Walkable square: |x|, |z| <= halfSize (from world data). */
  halfSize = ARENA_HALF_SIZE;
  /** Events produced by the most recent step(). */
  events: SimEvent[] = [];

  constructor(seed = 1) {
    this.rng = new Rng(seed);
  }

  private base(kind: Entity['kind'], team: Team, visual: string, x: number, z: number): Entity {
    return {
      id: this.nextId++,
      kind,
      team,
      visual,
      defId: '',
      pos: { x, z },
      y: quantize(TERRAIN.heightAt(x, z)),
      facing: 0,
      radius: 0.5,
      moveSpeed: 5,
      turnSpeed: Math.PI * 4,
      move: { active: false, target: { x, z }, dir: { x: 0, z: 0 } },
      dodge: { activeTicks: 0, cooldownTicks: 0, cooldownTotal: DODGE.cooldownTicks, dir: { x: 0, z: 1 } },
      hp: 1,
      maxHp: 1,
      armor: 0,
      attack: {
        kind: 'melee',
        damage: 1,
        range: 1,
        arc: 90,
        windupTotal: 1,
        windupTicks: 0,
        cooldownTotal: 1,
        cooldownTicks: 0,
        critChance: 0,
        critMult: 1,
      },
      skills: [],
      deadTicks: 0,
      spawnTicks: 0,
    };
  }

  spawnPlayer(loadout: Loadout, x = 0, z = 0, ownerId = 0): Entity {
    const s = computeStats(loadout);
    const e = this.base('player', 0, 'golem', x, z);
    e.ownerId = ownerId;
    e.radius = 0.6;
    e.moveSpeed = s.moveSpeed;
    e.maxHp = e.hp = Math.round(s.maxHp);
    e.armor = s.armor;
    e.dodge.cooldownTotal = secondsToTicks(s.dodgeCooldown);
    e.attack = {
      kind: 'melee',
      damage: s.damage,
      range: s.range,
      arc: 140,
      windupTotal: 4,
      windupTicks: 0,
      cooldownTotal: secondsToTicks(0.55 / s.attackSpeed),
      cooldownTicks: 0,
      critChance: s.critChance,
      critMult: s.critMult,
    };
    e.skills = [{ id: 'slam', cooldownTotal: secondsToTicks(6), cooldownTicks: 0 }];
    this.entities.set(e.id, e);
    return e;
  }

  spawnEnemy(defId: string, x: number, z: number): Entity {
    const d = ENEMIES[defId];
    if (!d) throw new Error(`unknown enemy ${defId}`);
    const e = this.base('enemy', 1, d.visual, x, z);
    e.defId = defId;
    e.radius = d.radius;
    e.moveSpeed = d.speed;
    e.turnSpeed = Math.PI * 3;
    e.maxHp = e.hp = d.hp;
    e.armor = d.armor;
    const a = d.attack;
    e.attack = {
      kind: a.kind,
      damage: a.damage,
      range: a.range,
      arc: a.arc,
      windupTotal: secondsToTicks(a.windup),
      windupTicks: 0,
      cooldownTotal: secondsToTicks(a.cooldown),
      // Stagger first attacks so a fresh pack doesn't strike in unison.
      cooldownTicks: Math.floor(this.rng.range(0, secondsToTicks(a.cooldown))),
      critChance: 0,
      critMult: 1,
      telegraph: a.telegraph,
      projectile: a.projectile,
    };
    e.spawnTicks = TICK_RATE;
    e.facing = quantize(this.rng.range(-Math.PI, Math.PI));
    this.entities.set(e.id, e);
    this.events.push({ type: 'spawn', id: e.id });
    return e;
  }

  spawnProjectile(source: Entity, dirX: number, dirZ: number): Entity {
    const p = source.attack.projectile!;
    const e = this.base('projectile', source.team, 'projectile.orb', source.pos.x + dirX * 0.6, source.pos.z + dirZ * 0.6);
    e.radius = p.radius;
    e.facing = Math.atan2(dirX, dirZ);
    e.projectile = {
      vx: quantize(dirX * p.speed),
      vz: quantize(dirZ * p.speed),
      damage: source.attack.damage,
      ttl: secondsToTicks(p.life),
      sourceId: source.id,
    };
    this.entities.set(e.id, e);
    return e;
  }

  /** Spawn the world's fixed encounter packs (temporary until camps in 3a). */
  spawnEncounters(list: readonly { enemy: string; x: number; z: number; count: number; spread: number }[]): void {
    for (const g of list)
      for (let i = 0; i < g.count; i++) {
        const a = (i / Math.max(1, g.count)) * Math.PI * 2;
        const e = this.spawnEnemy(g.enemy, quantize(g.x + Math.cos(a) * g.spread), quantize(g.z + Math.sin(a) * g.spread));
        e.spawnTicks = 0;
      }
  }

  despawn(id: EntityId): void {
    this.entities.delete(id);
  }

  get(id: EntityId): Entity | undefined {
    return this.entities.get(id);
  }

  isAlive(e: Entity | undefined): e is Entity {
    return !!e && e.deadTicks === 0 && e.kind !== 'projectile';
  }

  /** Advance exactly one fixed tick. */
  step(commands: readonly Command[]): void {
    this.events = [];
    for (const c of commands) this.apply(c);
    aiSystem(this);
    attackSystem(this);
    projectileSystem(this);
    movementSystem(this.entities.values(), this.halfSize);
    separationSystem(this);
    this.groundSystem();
    this.cleanup();
    this.tick++;
  }

  /** Entities stand on the terrain: y follows the ground height at their position. */
  private groundSystem(): void {
    for (const e of this.entities.values()) e.y = quantize(TERRAIN.heightAt(e.pos.x, e.pos.z));
  }

  private cleanup(): void {
    for (const e of this.entities.values()) {
      if (e.spawnTicks > 0) e.spawnTicks--;
      if (e.deadTicks > 0) {
        e.deadTicks++;
        if (e.kind === 'enemy' && e.deadTicks > CORPSE_TICKS) this.entities.delete(e.id);
      }
    }
  }

  private apply(c: Command): void {
    const e = this.entities.get(c.entityId);
    if (c.type === 'Respawn') {
      if (e && e.kind === 'player' && e.deadTicks > 0) {
        e.deadTicks = 0;
        e.hp = e.maxHp;
        e.pos.x = c.x;
        e.pos.z = c.z;
        e.y = quantize(TERRAIN.heightAt(c.x, c.z));
        e.move.dir.x = e.move.dir.z = 0;
        e.move.active = false;
        e.attack.windupTicks = 0;
        e.dodge.activeTicks = 0;
        this.events.push({ type: 'respawn', id: e.id, x: c.x, z: c.z });
      }
      return;
    }
    if (!e || e.deadTicks > 0) return;
    switch (c.type) {
      case 'MoveTo': {
        const lim = this.halfSize - e.radius;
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
        e.attack.windupTicks = 0; // dodge cancels a swing
        this.events.push({ type: 'dodge', id: e.id });
        break;
      }
      case 'Attack':
        applyAttackCommand(this, e);
        break;
      case 'UseSkill':
        applySkillCommand(this, e, c.slot);
        break;
    }
  }

  serialize(): WorldSnapshot {
    return {
      version: 4,
      halfSize: this.halfSize,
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
    w.halfSize = s.halfSize;
    for (const e of structuredClone(s.entities)) w.entities.set(e.id, e);
    return w;
  }
}
