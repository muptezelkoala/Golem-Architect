import type { Command } from './commands';
import { escortSystem, stationOpen, villageSystem, wellSystem, type EscortState, type VillageSim } from './village';
import { ARENA_HALF_SIZE, DODGE, MOVE_DIR_MAX, TICK_RATE } from './constants';
import { CAMPS, computeStats, ENEMIES, MAX_LEVEL, migrateSkillRanks, SKILL_LEGACY_IDS, SKILLS, TERRAIN, type CampDef, type Loadout } from './data';
import { skillCooldownTicks } from './golemStats';
import { CAMP_IDLE, type Entity, type EntityId, type Team } from './entity';
import { applyGolemStats } from './golemStats';
import type { SimEvent } from './events';
import { clamp, quantize } from './math';
import { Rng } from './rng';
import { aiSystem } from './systems/ai';
import { campSystem, streamCamps } from './systems/camps';
import { applyAttackCommand, applySkillCommand, attackSystem, projectileSystem } from './systems/combat';
import { statusSystem, type Zone } from './systems/status';
import { collisionSystem } from './systems/collision';
import { movementSystem, separationSystem } from './systems/movement';
import { pickupSystem, type Pickup } from './systems/loot';
import { StaticGrid } from './collision';
import { craft } from './craft';
import { nearestInteractable, type Blocker, type PlacedInteractable, type SafeZone } from './interact';
import { applyDialogAction, questSystem } from './quests';
import { npcInReach, rankUp, sanitizeGold, trade, type ShopState } from './economy';
import { codexSystem } from './codex';
import { cancelGather, NODES, nodeSystem, startGather, type NodeDef, type NodeState } from './nodes';
import type { StaticColliders } from '../world/colliders';

export interface WorldSnapshot {
  version: 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14;
  halfSize: number;
  walkHalf?: number;
  tick: number;
  nextId: number;
  rngState: number;
  entities: Entity[];
  camps: CampState[];
  /** v8 (limbs) / v9 (material stacks): pickups on the ground + the loot RNG (step 6). */
  pickups?: Pickup[];
  lootRngState?: number;
  /** v11 (Aşama 13): skill zones (Taş Tozu, Deprem). */
  zones?: Zone[];
  /** v12 (Aşama 14, R5): gathering node timers (index = world.nodes order) + their RNG. */
  nodeState?: NodeState[];
  nodeRngState?: number;
  /** v13 (Aşama 15): village state machine. */
  villages?: VillageSim[];
  /** v14 (Aşama 16): trader stocks (not in the save). */
  shops?: Record<string, ShopState>;
}

/** One enemy position of a camp: which enemy, where, who lives there now, when it refills. */
export interface CampSlot {
  enemy: string;
  x: number;
  z: number;
  /** Entity currently filling the slot (0 = empty: dormant camp or waiting to refill). */
  entityId: EntityId;
  /** Abstract state (Aşama 11): the member lives (stands at home while the camp is dormant). */
  alive: boolean;
  /** Ticks until the empty, dead slot refills (runs while dormant too). */
  timer: number;
}

export interface CampState {
  id: string;
  /** Camp center (activation distance is measured from here, see campSystem / activation.json). */
  x: number;
  z: number;
  /** Simulated and drawn (members in `World.entities`); false = dormant, slots only. */
  active: boolean;
  notice?: number;
  leash: number;
  respawnTicks: number;
  /** Once every slot is empty, no slot waits longer than this (camp cleared). */
  clearedTicks: number;
  /** Aşama 15 (village raiders): spawned once, emptied slots never refill. */
  once?: boolean;
  /** Aşama 16: leash measured from the camp center (x, z). */
  leashCenter?: boolean;
  slots: CampSlot[];
}

/** Ticks a dead enemy stays in the world (death animation), then it is removed. */
export const CORPSE_TICKS = TICK_RATE * 2;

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
  /** Movement limit (<= halfSize): closed road ends / world border. 0 = same as halfSize. */
  private walkLimit = 0;
  /** Static colliders (trees, rocks, houses...); null = nothing collides. Not part of snapshots: set from the baked layout. */
  statics: StaticGrid | null = null;
  /** Optional timing of the collision pass (stress test). */
  profile: { ms: number; max: number; ticks: number } | null = null;
  /** Last collision-resolved position per body (water slide); derived state, not serialized. */
  readonly lastSafe = new Map<EntityId, { x: number; z: number }>();
  /** Player wall slide (5g): direction of the assisted slide under way, and the tick it last stepped (collisionSystem). */
  readonly slideMemo = new Map<EntityId, { x: number; z: number; tick: number }>();
  get walkHalf(): number {
    return this.walkLimit > 0 ? Math.min(this.walkLimit, this.halfSize) : this.halfSize;
  }
  set walkHalf(v: number) {
    this.walkLimit = v;
  }

  setColliders(c: StaticColliders | null): void {
    this.statics = c ? new StaticGrid(c) : null;
  }

  /** Nearest spot to (x, z) that is dry and free of statics (spiral search). */
  nearestDry(x: number, z: number, r: number): { x: number; z: number } {
    const dry = (px: number, pz: number) => !TERRAIN.isWater(px, pz) && !(this.statics?.hits(px, pz, r) ?? false);
    if (dry(x, z)) return { x, z };
    for (let ring = 1; ring <= 20; ring++)
      for (let k = 0; k < 16; k++) {
        const a = (k / 16) * Math.PI * 2;
        const px = x + Math.cos(a) * ring, pz = z + Math.sin(a) * ring;
        if (Math.abs(px) < this.walkHalf - r && Math.abs(pz) < this.walkHalf - r && dry(px, pz)) return { x: px, z: pz };
      }
    return { x, z };
  }

  /** Village safe zones (5d): enemies stay out and never target a golem inside. Config like the colliders: set by the game, not serialized. */
  safeZones: SafeZone[] = [];
  /** Aşama 18: the elder's escort walk (null = none; new game only, not saved). */
  escort: EscortState | null = null;
  /** Interactables with world positions (5d): the craft command needs a station in reach. */
  /** Golem-only static circles (5f: NPC bodies). */
  npcBlockers: Blocker[] = [];
  interactables: PlacedInteractable[] = [];

  /** Camps go dormant away from the golem (Aşama 11, activation.json). Off = every camp always simulates, no limit (tests). */
  campSleep = true;
  /** 5h diagnosis (?debugloot=1): rollDrop reports every roll as a `lootRoll` event. No effect on the rolls. */
  debugLoot = false;

  /** Enemy camps (see spawnCamps). Part of snapshots. */
  camps: CampState[] = [];

  /** Events produced by the most recent step(). */
  events: SimEvent[] = [];

  /** Skill zones (Aşama 13, systems/status.ts). Part of snapshots. */
  zones: Zone[] = [];

  /** Limbs on the ground, oldest first (step 6; see systems/loot.ts). Part of snapshots. */
  pickups: Pickup[] = [];
  /** Drop rolls: a seeded stream of its own so loot does not shift combat / AI rolls. */
  readonly lootRng: Rng;
  /** Gathering yields (R5): a stream of its own, like loot. */
  readonly nodeRng: Rng;
  /** Gathering nodes (static placement, sim/nodes.ts) and their timers (part of snapshots). Empty until spawnNodes(). */
  nodes: readonly NodeDef[] = [];
  nodeState: NodeState[] = [];
  /** Village state machine (Aşama 15, sim/village.ts). Part of snapshots. Empty = no village logic (tests, stress). */
  villages: VillageSim[] = [];
  /** Trader stocks (Aşama 16, sim/economy.ts): npc id -> stock + refill tick. Part of snapshots, not of the save. */
  shops: Record<string, ShopState> = {};

  constructor(seed = 1) {
    this.rng = new Rng(seed);
    this.lootRng = new Rng((seed ^ 0x9e3779b9) | 0);
    this.nodeRng = new Rng((seed ^ 0x51ed270b) | 0);
  }

  /** Put the gathering nodes in (every one ready). */
  spawnNodes(defs: readonly NodeDef[] = NODES): void {
    this.nodes = defs;
    this.nodeState = defs.map(() => ({ regrowAt: 0 }));
  }

  /** Next id from the shared entity counter (pickups use it too). */
  allocId(): number {
    return this.nextId++;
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
      level: 1,
    };
  }

  /** Golem with the stats of its limbs plus its level bonus (computeStats(loadout, level)). */
  spawnPlayer(loadout: Loadout, x = 0, z = 0, ownerId = 0, progress: { level: number; xp: number } = { level: 1, xp: 0 }, inventory: readonly string[] = [], materials: Readonly<Record<string, number>> = {}, skillRanks: Readonly<Record<string, number>> = {}, gold = 0): Entity {
    const level = Math.max(1, Math.min(MAX_LEVEL, Math.floor(progress.level)));
    const e = this.base('player', 0, 'golem', x, z);
    e.ownerId = ownerId;
    e.radius = 0.6;
    e.loadout = { ...loadout };
    e.level = level;
    applyGolemStats(e, computeStats(loadout, level));
    e.hp = e.maxHp;
    // The four skills in button order (skills.json); locked ones are refused by level in combat.ts.
    e.skillRanks = migrateSkillRanks(skillRanks);
    e.skills = SKILLS.map((d) => ({ id: d.id, cooldownTotal: skillCooldownTicks(e, d), cooldownTicks: 0 }));
    e.xp = Math.max(0, Math.floor(progress.xp));
    e.inventory = [...inventory];
    e.materials = { ...materials };
    e.gold = sanitizeGold(gold);
    this.entities.set(e.id, e);
    return e;
  }

  spawnEnemy(defId: string, x: number, z: number): Entity {
    const d = ENEMIES[defId];
    if (!d) throw new Error(`unknown enemy ${defId}`);
    const e = this.base('enemy', 1, d.visual, x, z);
    e.defId = defId;
    e.level = d.level ?? 1;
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

  /** Create the camps: their members stand at home from the start; later they refill by timer (campSystem). */
  spawnCamps(defs: readonly CampDef[] = CAMPS.camps, prepare?: (camp: CampState) => void): void {
    for (const def of defs) {
      const slots: CampSlot[] = [];
      const total = def.members.reduce((n, m) => n + m.count, 0);
      for (const m of def.members)
        for (let i = 0; i < m.count; i++) {
          const a = (slots.length / Math.max(1, total)) * Math.PI * 2;
          const r = ENEMIES[m.enemy]?.radius ?? 0.5;
          const pt = def.points?.[slots.length];
          const home = this.nearestDry(pt ? pt[0] : def.x + Math.cos(a) * def.spread, pt ? pt[1] : def.z + Math.sin(a) * def.spread, r);
          slots.push({ enemy: m.enemy, x: quantize(home.x), z: quantize(home.z), entityId: 0, alive: true, timer: 0 });
        }
      const camp: CampState = {
        id: def.id,
        x: def.x,
        z: def.z,
        active: false,
        notice: def.notice,
        leash: def.leash ?? CAMPS.defaults.leash,
        respawnTicks: secondsToTicks(def.respawn ?? CAMPS.defaults.respawn),
        clearedTicks: secondsToTicks(def.clearedRespawn ?? CAMPS.defaults.clearedRespawn),
        slots,
      };
      if (def.once) camp.once = true;
      if (def.leashCenter) camp.leashCenter = true;
      prepare?.(camp);
      this.camps.push(camp);
    }
    // Near a golem (or without streaming): members stand at once; the rest stays dormant.
    streamCamps(this);
  }

  /** Put a slot's enemy into the world (`instant`: already standing, no rise animation). */
  spawnCampMember(camp: CampState, slot: CampSlot, instant: boolean): Entity {
    const e = this.spawnEnemy(slot.enemy, slot.x, slot.z);
    e.camp = {
      id: camp.id,
      slot: camp.slots.indexOf(slot),
      hx: slot.x,
      hz: slot.z,
      mode: CAMP_IDLE,
      notice: camp.notice ?? ENEMIES[slot.enemy].notice ?? CAMPS.defaults.notice,
      leash: camp.leash,
      ...(camp.leashCenter ? { lx: camp.x, lz: camp.z } : {}),
    };
    if (instant) {
      e.spawnTicks = 0;
      const last = this.events[this.events.length - 1];
      if (last?.type === 'spawn' && last.id === e.id) this.events.pop(); // already standing: no rise animation
    }
    slot.entityId = e.id;
    slot.alive = true;
    slot.timer = 0;
    return e;
  }

  despawn(id: EntityId): void {
    this.entities.delete(id);
    this.lastSafe.delete(id);
    this.slideMemo.delete(id);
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
    campSystem(this);
    statusSystem(this);
    aiSystem(this);
    attackSystem(this);
    projectileSystem(this);
    movementSystem(this.entities.values(), this.walkHalf);
    separationSystem(this);
    if (this.profile) {
      const t0 = performance.now();
      collisionSystem(this);
      const dt = performance.now() - t0;
      this.profile.ms += dt;
      this.profile.max = Math.max(this.profile.max, dt);
      this.profile.ticks++;
    } else collisionSystem(this);
    this.groundSystem();
    pickupSystem(this);
    nodeSystem(this);
    villageSystem(this);
    wellSystem(this);
    escortSystem(this);
    questSystem(this);
    codexSystem(this);
    this.cleanup();
    this.tick++;
  }

  /**
   * Apply one command now, between ticks, without advancing time (5e: dialog
   * choices while the run is paused). Same code path as a command at the start
   * of the next tick; returns the events it produced.
   */
  applyNow(c: Command): SimEvent[] {
    const keep = this.events;
    this.events = [];
    this.apply(c);
    const out = this.events;
    this.events = keep;
    return out;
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
        if (e.kind === 'enemy' && e.deadTicks > CORPSE_TICKS) {
          this.entities.delete(e.id);
          this.lastSafe.delete(e.id);
        }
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
    // A gather (R5) stops when the golem moves, attacks or dodges.
    if (e.gather && (c.type === 'MoveTo' || c.type === 'Attack' || c.type === 'UseSkill' || c.type === 'Dodge' || (c.type === 'MoveDir' && (c.x !== 0 || c.z !== 0)))) cancelGather(this, e);
    switch (c.type) {
      case 'Gather':
        startGather(this, e, c.node);
        break;
      case 'MoveTo': {
        const lim = this.walkHalf - e.radius;
        e.move.target.x = clamp(c.x, -lim, lim);
        e.move.target.z = clamp(c.z, -lim, lim);
        e.move.active = true;
        break;
      }
      case 'MoveDir': {
        // Clamp so a modified client can't move faster (iso input may exceed 1, see MOVE_DIR_MAX).
        const len = Math.sqrt(c.x * c.x + c.z * c.z);
        const k = len > MOVE_DIR_MAX ? MOVE_DIR_MAX / len : 1;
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
      case 'Dialog': {
        // Only next to that NPC (5e); the quest rules are checked in applyDialogAction.
        const it = this.interactables.find((i) => i.npc === c.npc);
        if (e.kind !== 'player' || !it || Math.hypot(e.pos.x - it.wx, e.pos.z - it.wz) > it.range + 1) break;
        applyDialogAction(this, e, c.npc, c.action);
        break;
      }
      case 'Trade':
        if (e.kind === 'player' && npcInReach(this, e, c.npc, 'trade')) trade(this, e, c.npc, c.material, c.count, c.buy);
        break;
      case 'RankUp':
        if (e.kind === 'player' && npcInReach(this, e, c.npc, 'master')) rankUp(this, e, c.skill);
        break;
      case 'Craft': {
        // Only at a craft station (village workshop, 5d); same rules as the craft screen (sim/craft.ts).
        // Aşama 16: the smith NPC (interactable with `craft`) is a workshop too.
        const st = e.kind === 'player' ? nearestInteractable(e.pos.x, e.pos.z, this.interactables.filter((i) => i.type === 'craftStation' || i.craft)) : null;
        if (!st) {
          this.events.push({ type: 'crafted', id: e.id, limb: c.limbId, result: 'noStation' });
          break;
        }
        // Aşama 15: the workshop of an invaded village is closed.
        if (!stationOpen(this, st.village)) {
          this.events.push({ type: 'crafted', id: e.id, limb: c.limbId, result: 'invaded' });
          break;
        }
        const result = craft((e.materials ??= {}), (e.inventory ??= []), c.limbId);
        this.events.push({ type: 'crafted', id: e.id, limb: c.limbId, result });
        break;
      }
    }
  }

  serialize(): WorldSnapshot {
    return {
      version: 14, // v14 (Aşama 16): shops; v13 (Aşama 15): villages; v12 (Aşama 14): gathering nodes; v11 (Aşama 13): R7 skills (new ids, statuses, zones); v10: camps keep abstract slots
      halfSize: this.halfSize,
      walkHalf: this.walkLimit,
      tick: this.tick,
      nextId: this.nextId,
      rngState: this.rng.state,
      entities: structuredClone([...this.entities.values()]),
      camps: structuredClone(this.camps),
      pickups: structuredClone(this.pickups),
      lootRngState: this.lootRng.state,
      zones: structuredClone(this.zones),
      nodeState: structuredClone(this.nodeState),
      nodeRngState: this.nodeRng.state,
      villages: structuredClone(this.villages),
      shops: structuredClone(this.shops),
    };
  }

  static deserialize(s: WorldSnapshot): World {
    const w = new World();
    w.tick = s.tick;
    w.nextId = s.nextId;
    w.rng.state = s.rngState;
    w.halfSize = s.halfSize;
    w.walkHalf = s.walkHalf ?? 0;
    w.zones = structuredClone(s.zones ?? []);
    for (const e of structuredClone(s.entities)) {
      e.level ??= 1;
      // v10 and older: pre-R7 skill ids (button order) and their slow / guard fields.
      for (const sk of e.skills) sk.id = SKILL_LEGACY_IDS[sk.id] ?? sk.id;
      if (e.skillRanks) e.skillRanks = migrateSkillRanks(e.skillRanks);
      const old = e as unknown as Record<string, unknown>;
      delete old.slowTicks;
      delete old.slowMult;
      delete old.guardTicks;
      delete old.guardMult;
      w.entities.set(e.id, e);
    }
    w.camps = structuredClone(s.camps ?? []);
    // v8 pickups were limbs (no `material`): dropped. v9: material stacks.
    w.pickups = structuredClone(s.pickups ?? []).filter((p) => typeof p.material === 'string' && p.count > 0);
    if (typeof s.lootRngState === 'number') w.lootRng.state = s.lootRngState;
    // v11 and older: no nodes in the snapshot (the game calls spawnNodes on a new run).
    if (Array.isArray(s.nodeState) && s.nodeState.length === NODES.length) {
      w.nodes = NODES;
      w.nodeState = structuredClone(s.nodeState);
    }
    if (typeof s.nodeRngState === 'number') w.nodeRng.state = s.nodeRngState;
    // v12 and older: no villages (the game calls spawnVillages on a new run; zones / NPC places: syncVillages).
    w.villages = structuredClone(s.villages ?? []);
    w.shops = structuredClone(s.shops ?? {});
    for (const c of w.camps) {
      // v9 and older: sleeping members kept as entities (`asleep`, `sleptAt`) -> abstract slots.
      const old = c as CampState & { asleep?: Entity[]; sleptAt?: number };
      if (typeof c.active !== 'boolean') {
        const sleeping = (old.sleptAt ?? -1) >= 0;
        c.active = !sleeping;
        for (const slot of c.slots) {
          if (sleeping) slot.alive = slot.entityId !== 0;
          else slot.alive = slot.entityId !== 0 && w.entities.has(slot.entityId);
          if (sleeping) slot.entityId = 0;
        }
      }
      for (const slot of c.slots) slot.alive ??= slot.entityId !== 0;
      delete old.asleep;
      delete old.sleptAt;
      delete (old as unknown as Record<string, unknown>).wake;
      delete (old as unknown as Record<string, unknown>).sleep;
      c.clearedTicks ??= secondsToTicks(CAMPS.defaults.clearedRespawn);
    }
    return w;
  }
}

