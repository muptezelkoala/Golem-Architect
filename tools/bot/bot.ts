/**
 * Headless gameplay bot (5f, balance baseline). Plays the starting quest chain
 * on the real world with the real rules: no render, fixed 30 Hz steps, only the
 * commands a player can send (MoveDir, Attack, UseSkill, Respawn) plus the
 * dialog actions the dialog screen sends (World.applyNow, like Game). No
 * teleport, no dev materials/loot, no value changes.
 *
 * Fresh golem: level 1, default limbs, no materials, at the world spawn, village
 * ruined, camps as baked. Straight-line walking (no path finding); a short
 * sidestep when it stops making progress (logged as "stuck").
 */
import { readFileSync } from 'node:fs';
import { CAMPS, DEFAULT_LOADOUT, deathRespawnAt, DIALOGS_BY_ID, ENEMIES, LEVELS, LOOT, MATERIALS_BY_ID, NPCS, QUESTS_BY_ID, SKILLS_BY_ID, VILLAGES, WORLD } from '../../src/sim/data';
import { TICK_RATE } from '../../src/sim/constants';
import type { Command } from '../../src/sim/commands';
import { resolveNode, visibleChoices } from '../../src/sim/dialog';
import type { Entity } from '../../src/sim/entity';
import { npcBlockers, PLACED, safeZonesOf } from '../../src/sim/interact';
import { canDeliver, deliveryOf, newQuestLog, questStatus } from '../../src/sim/quests';
import { skillUnlocked } from '../../src/sim/systems/combat';
import { World } from '../../src/sim/World';
import { applyVillageState, type WorldLayout } from '../../src/world/layout';

const Q1 = 'clear_raiders';
const Q2 = 'return_goods';

let baseLayout: WorldLayout | null = null;
const layoutOf = (state: 'clean' | 'ruined') => {
  baseLayout ??= JSON.parse(readFileSync(new URL('../../public/world/meadow.json', import.meta.url), 'utf8')) as WorldLayout;
  return applyVillageState(baseLayout, state);
};

/** The starting world as Game.startWorld builds it for a new save. */
export function makeBotWorld(seed: number): { world: World; player: Entity } {
  const world = new World(seed);
  world.halfSize = WORLD.halfSize;
  world.walkHalf = WORLD.walkHalf ?? WORLD.halfSize;
  world.setColliders(layoutOf('ruined').colliders);
  const player = world.spawnPlayer(DEFAULT_LOADOUT, WORLD.spawn.x, WORLD.spawn.z, 0, { level: 1, xp: 0 }, [], {});
  player.quests = newQuestLog();
  world.safeZones = safeZonesOf(VILLAGES);
  world.interactables = PLACED;
  world.npcBlockers = npcBlockers();
  world.spawnCamps();
  return { world, player };
}

export interface StuckEvent {
  min: number;
  x: number;
  z: number;
  phase: string;
  target: string;
}

export interface BotResult {
  seed: number;
  result: 'done' | 'timeout';
  /** Phase the bot was in at the end (timeout: where it got stuck in the chain). */
  endPhase: string;
  /** Sim minutes. q1Ready: 8th kill; q1Done: turned in; q2Collect: from q2 start until it carried the delivery; total: q2 done. */
  q1ReadyMin: number | null;
  q1DoneMin: number | null;
  q2CollectMin: number | null;
  totalMin: number | null;
  levelAtQ1: number | null;
  levelAtEnd: number;
  deaths: number;
  damageTaken: number;
  /** Enemy deaths credited to the golem (share range), per type. */
  kills: Record<string, number>;
  /** Materials dropped by those kills, per enemy type. */
  dropsByEnemy: Record<string, Record<string, number>>;
  /** Materials picked up (total). */
  collected: Record<string, number>;
  /** Materials carried when the delivery was made (or at the end). */
  carriedAtDelivery: Record<string, number> | null;
  walked: number;
  stuck: StuckEvent[];
  stuckCount: number;
  /** Separate stuck episodes (stuck checks more than 10 s apart). */
  stuckEpisodes: number;
  /** Final state for determinism checks. */
  finalTick: number;
  finalPos: [number, number];
}

const STACK = (id: string) => MATERIALS_BY_ID.get(id)?.stack ?? 99;
/** Expected count of each material per kill of each enemy type (loot.json). */
export function expectedDrops(): Record<string, Record<string, number>> {
  const out: Record<string, Record<string, number>> = {};
  for (const [enemy, rows] of Object.entries(LOOT.drops)) {
    out[enemy] = {};
    for (const r of rows) out[enemy][r.material] = (out[enemy][r.material] ?? 0) + r.chance * ((r.min + r.max) / 2);
  }
  return out;
}

export class PlayBot {
  readonly world: World;
  readonly p: Entity;
  private phase = 'talk';
  private respawnIn = -1;
  private stuckCheck = { tick: 0, x: 0, z: 0 };
  private detour = 0;
  private detourSign = 1;
  private tries = 0;
  private lastStuckTick = -1e9;
  private lastDir: [number, number] = [0, 0];
  private target = '';
  private q2StartTick = -1;
  private readonly dropOwner = new Map<number, string>();
  readonly r: BotResult;

  constructor(readonly seed: number) {
    const { world, player } = makeBotWorld(seed);
    this.world = world;
    this.p = player;
    this.r = {
      seed,
      result: 'timeout',
      endPhase: '',
      q1ReadyMin: null,
      q1DoneMin: null,
      q2CollectMin: null,
      totalMin: null,
      levelAtQ1: null,
      levelAtEnd: 1,
      deaths: 0,
      damageTaken: 0,
      kills: {},
      dropsByEnemy: {},
      collected: {},
      carriedAtDelivery: null,
      walked: 0,
      stuck: [],
      stuckCount: 0,
      stuckEpisodes: 0,
      finalTick: 0,
      finalPos: [0, 0],
    };
  }

  private get min(): number {
    return Math.round((this.world.tick / TICK_RATE / 60) * 100) / 100;
  }

  /** Run until the chain is done or `maxMinutes` of sim time passed. */
  run(maxMinutes = 60): BotResult {
    const end = maxMinutes * 60 * TICK_RATE;
    while (this.world.tick < end && this.phase !== 'done') this.tick();
    this.r.endPhase = this.phase;
    this.r.result = this.phase === 'done' ? 'done' : 'timeout';
    this.r.levelAtEnd = this.p.level;
    this.r.finalTick = this.world.tick;
    this.r.finalPos = [Math.round(this.p.pos.x * 100) / 100, Math.round(this.p.pos.z * 100) / 100];
    if (!this.r.carriedAtDelivery) this.r.carriedAtDelivery = { ...(this.p.materials ?? {}) };
    return this.r;
  }

  tick(): void {
    const cmds: Command[] = [];
    const emit = (c: Command) => cmds.push(c);
    const px = this.p.pos.x, pz = this.p.pos.z;
    if (this.p.deadTicks > 0 || this.respawnIn >= 0) {
      if (this.respawnIn > 0 && --this.respawnIn === 0) {
        emit({ type: 'Respawn', entityId: this.p.id, x: WORLD.respawn.x, z: WORLD.respawn.z });
        this.respawnIn = -1;
      }
    } else this.decide(emit);
    this.world.step(cmds);
    this.r.walked += Math.hypot(this.p.pos.x - px, this.p.pos.z - pz);
    this.read();
  }

  /** Book-keeping from this tick's events. */
  private read(): void {
    const w = this.world, p = this.p;
    const r2 = LEVELS.shareRange * LEVELS.shareRange;
    const deaths: { x: number; z: number; def: string }[] = [];
    for (const ev of w.events) {
      if (ev.type === 'death') {
        const e = w.get(ev.id);
        if (!e || e.kind !== 'enemy') continue;
        if ((p.pos.x - ev.x) ** 2 + (p.pos.z - ev.z) ** 2 > r2 || p.deadTicks > 0) continue;
        this.r.kills[e.defId] = (this.r.kills[e.defId] ?? 0) + 1;
        deaths.push({ x: ev.x, z: ev.z, def: e.defId });
      } else if (ev.type === 'damage' && ev.target === p.id) this.r.damageTaken += ev.amount;
      else if (ev.type === 'playerDied' && ev.id === p.id) {
        this.r.deaths++;
        this.respawnIn = Math.round(TICK_RATE * deathRespawnAt(WORLD.death));
      } else if (ev.type === 'pickup' && ev.id === p.id) this.r.collected[ev.material] = (this.r.collected[ev.material] ?? 0) + ev.count;
      else if (ev.type === 'villageState') w.setColliders(layoutOf(ev.state).colliders);
    }
    // drops fall in the tick of the death, next to the body: credit the nearest body's type
    for (const ev of w.events) {
      if (ev.type !== 'drop' || deaths.length === 0) continue;
      let best = deaths[0], bd = Infinity;
      for (const d of deaths) {
        const dd = (d.x - ev.x) ** 2 + (d.z - ev.z) ** 2;
        if (dd < bd) (bd = dd), (best = d);
      }
      const m = (this.r.dropsByEnemy[best.def] ??= {});
      m[ev.material] = (m[ev.material] ?? 0) + ev.count;
      this.dropOwner.set(ev.id, best.def);
    }
    const log = p.quests!, mats = p.materials ?? {};
    if (this.r.q1ReadyMin === null && questStatus(log, Q1, mats) === 'ready') this.r.q1ReadyMin = this.min;
    if (this.q2StartTick >= 0 && this.r.q2CollectMin === null && canDeliver(log, Q2, mats)) this.r.q2CollectMin = Math.round(((w.tick - this.q2StartTick) / TICK_RATE / 60) * 100) / 100;
  }

  private decide(emit: (c: Command) => void): void {
    const p = this.p, log = p.quests!, mats = p.materials ?? {};
    const s1 = questStatus(log, Q1, mats), s2 = questStatus(log, Q2, mats);
    if (s2 === 'done') {
      this.phase = 'done';
      return;
    }
    // Talk when the elder has something for us.
    const talk = s1 === 'none' || s1 === 'ready' || (s1 === 'done' && s2 === 'none') || (s2 === 'active' && canDeliver(log, Q2, mats));
    const enemy = this.nearestEnemy(9);
    if (enemy && !this.inZone()) return this.fight(enemy, emit);
    if (talk) {
      this.phase = s1 === 'none' ? 'talk:start' : s1 === 'ready' ? 'talk:turnin1' : 'talk:deliver';
      return this.goTalk(emit);
    }
    const pick = this.nearestPickup(14);
    if (pick) {
      this.phase = s1 === 'active' ? 'q1:loot' : 'q2:loot';
      this.target = `pickup ${pick.material}`;
      return this.walk(pick.x, pick.z, 0.3, emit);
    }
    const camp = s1 === 'active' ? this.nearestCamp() : this.bestCampForDelivery();
    this.phase = s1 === 'active' ? 'q1:hunt' : 'q2:farm';
    this.target = `camp ${camp.id}`;
    // Walk to the camp; its members notice the golem and come (wait at the edge of the clearing).
    this.walk(camp.x, camp.z, 3, emit);
  }

  private inZone(): boolean {
    for (const z of this.world.safeZones) if (Math.hypot(this.p.pos.x - z.x, this.p.pos.z - z.z) <= z.r) return true;
    return false;
  }

  private nearestEnemy(max: number): Entity | null {
    let best: Entity | null = null, bd = max;
    for (const e of this.world.entities.values()) {
      if (e.kind !== 'enemy' || !this.world.isAlive(e) || e.spawnTicks > 0) continue;
      const d = Math.hypot(e.pos.x - this.p.pos.x, e.pos.z - this.p.pos.z) - e.radius;
      if (d < bd) (bd = d), (best = e);
    }
    return best;
  }

  private nearestPickup(max: number) {
    let best = null, bd = max;
    const mats = this.p.materials ?? {};
    for (const k of this.world.pickups) {
      if ((mats[k.material] ?? 0) >= STACK(k.material)) continue;
      const d = Math.hypot(k.x - this.p.pos.x, k.z - this.p.pos.z);
      if (d < bd) (bd = d), (best = k);
    }
    return best;
  }

  /** Members of a camp that are alive (awake or asleep). */
  private campAlive(c: (typeof this.world.camps)[number]): number {
    let n = c.asleep.length;
    for (const s of c.slots) {
      const e = s.entityId ? this.world.get(s.entityId) : undefined;
      if (e && this.world.isAlive(e)) n++;
    }
    return n;
  }

  private nearestCamp() {
    const cs = [...this.world.camps].sort((a, b) => Math.hypot(a.x - this.p.pos.x, a.z - this.p.pos.z) - Math.hypot(b.x - this.p.pos.x, b.z - this.p.pos.z));
    return cs.find((c) => this.campAlive(c) > 0) ?? cs[0];
  }

  /** Camp with the best expected yield of the still-missing delivery materials per distance. */
  private bestCampForDelivery() {
    const need = deliveryOf(QUESTS_BY_ID.get(Q2)!);
    const mats = this.p.materials ?? {};
    const exp = expectedDrops();
    let best = this.world.camps[0], bs = -1;
    for (const c of this.world.camps) {
      const def = CAMPS.camps.find((d) => d.id === c.id);
      let v = 0;
      for (const m of def?.members ?? [])
        for (const [mat, n] of Object.entries(need)) if ((mats[mat] ?? 0) < n) v += m.count * (exp[m.enemy]?.[mat] ?? 0) * (mat === 'wood' ? 1 : 1);
      const alive = this.campAlive(c) > 0 ? 1 : 0.35; // an empty camp still refills (worth waiting at)
      const score = (v * alive) / (20 + Math.hypot(c.x - this.p.pos.x, c.z - this.p.pos.z));
      if (score > bs) (bs = score), (best = c);
    }
    return best;
  }

  private fight(e: Entity, emit: (c: Command) => void): void {
    const p = this.p;
    this.phase = this.phase.startsWith('q2') || questStatus(p.quests, Q1) === 'done' ? 'q2:fight' : 'q1:fight';
    this.target = `enemy ${e.defId}`;
    const d = Math.hypot(e.pos.x - p.pos.x, e.pos.z - p.pos.z) - e.radius - p.radius;
    if (d > p.attack.range * 0.7) this.walk(e.pos.x, e.pos.z, 0, emit);
    else {
      emit({ type: 'MoveDir', entityId: p.id, x: 0, z: 0 });
      this.stuckCheck.tick = this.world.tick; // standing to fight is not being stuck
    }
    emit({ type: 'Attack', entityId: p.id, targetId: 0 });
    // Skills when they'd do something: area ones with an enemy close, the shell when hurt, the beam on its own target check.
    for (let i = 0; i < p.skills.length; i++) {
      const s = p.skills[i];
      const def = SKILLS_BY_ID.get(s.id);
      if (!def || s.cooldownTicks > 0 || !skillUnlocked(p, i)) continue;
      const kind = def.kind;
      if ((kind === 'slam' || kind === 'slowField') && d > 2.5) continue;
      if (kind === 'guard' && (p.hp > p.maxHp * 0.6 || d > 3)) continue;
      emit({ type: 'UseSkill', entityId: p.id, slot: i });
    }
  }

  private goTalk(emit: (c: Command) => void): void {
    const npc = NPCS[0];
    const it = this.world.interactables.find((i) => i.npc === npc.id)!;
    this.target = `npc ${npc.id}`;
    if (Math.hypot(this.p.pos.x - it.wx, this.p.pos.z - it.wz) > it.range - 0.4) return this.walk(it.wx, it.wz, it.range - 0.6, emit);
    emit({ type: 'MoveDir', entityId: this.p.id, x: 0, z: 0 });
    this.talk(npc.id, npc.dialog);
  }

  /** Dialog like a player: take the choice that moves the quest on (actions first), else the next node, else close. */
  private talk(npc: string, dialogId: string): void {
    const d = DIALOGS_BY_ID.get(dialogId)!;
    let node: string | null = d.start;
    for (let hop = 0; node && hop < 12; hop++) {
      const ctx = { log: this.p.quests, mats: this.p.materials ?? {} };
      const r = resolveNode(d, node, ctx);
      if (!r) break;
      const vis = visibleChoices(r.node, ctx);
      const c = vis.find((v) => v.choice.actions?.length)?.choice ?? vis.find((v) => v.choice.goto !== null)?.choice ?? null;
      if (!c) break;
      for (const action of c.actions ?? []) {
        if ('deliver' in action) this.r.carriedAtDelivery = { ...(this.p.materials ?? {}) };
        const evs = this.world.applyNow({ type: 'Dialog', entityId: this.p.id, npc, action });
        for (const ev of evs) {
          if (ev.type !== 'quest') continue;
          if (ev.quest === Q1 && ev.what === 'done') (this.r.q1DoneMin = this.min), (this.r.levelAtQ1 = this.p.level);
          if (ev.quest === Q2 && ev.what === 'start') this.q2StartTick = this.world.tick;
          if (ev.quest === Q2 && ev.what === 'done') this.r.totalMin = this.min;
          if (ev.quest === Q2 && ev.what === 'deliver' && this.r.q2CollectMin === null) this.r.q2CollectMin = Math.round(((this.world.tick - this.q2StartTick) / TICK_RATE / 60) * 100) / 100;
        }
        if (evs.some((e) => e.type === 'villageState')) this.world.setColliders(layoutOf('clean').colliders);
      }
      node = c.goto;
    }
  }

  /** Straight line toward (x, z); stops within `stop`. Sidesteps when no progress for 3 s. */
  private walk(x: number, z: number, stop: number, emit: (c: Command) => void): void {
    const p = this.p;
    let dx = x - p.pos.x, dz = z - p.pos.z;
    const len = Math.hypot(dx, dz);
    if (len <= stop) {
      emit({ type: 'MoveDir', entityId: p.id, x: 0, z: 0 });
      this.stuckCheck = { tick: this.world.tick, x: p.pos.x, z: p.pos.z };
      return;
    }
    dx /= len;
    dz /= len;
    if (this.detour > 0) {
      this.detour--;
      const s = this.detourSign;
      [dx, dz] = [-0.5 * dx - dz * s, -0.5 * dz + dx * s]; // back off and to the side
      const l = Math.hypot(dx, dz);
      dx /= l;
      dz /= l;
    } else if (this.world.tick - this.stuckCheck.tick >= 3 * TICK_RATE) {
      const moved = Math.hypot(p.pos.x - this.stuckCheck.x, p.pos.z - this.stuckCheck.z);
      if (moved >= 0.5 && this.detour === 0) this.tries = 0;
      if (moved < 0.5) {
        this.r.stuckCount++;
        if (this.r.stuck.length < 40) this.r.stuck.push({ min: this.min, x: Math.round(p.pos.x * 10) / 10, z: Math.round(p.pos.z * 10) / 10, phase: this.phase, target: this.target });
        // escalating sidestep: 2, 4, 6 s to one side, then the other side
        this.tries++;
        if (this.tries > 3) (this.tries = 1), (this.detourSign = -this.detourSign);
        this.detour = 2 * this.tries * TICK_RATE;
        if (this.r.stuckCount === 1 || this.world.tick - this.lastStuckTick > 10 * TICK_RATE) this.r.stuckEpisodes++;
        this.lastStuckTick = this.world.tick;
      }
      this.stuckCheck = { tick: this.world.tick, x: p.pos.x, z: p.pos.z };
    }
    this.lastDir = [dx, dz];
    emit({ type: 'MoveDir', entityId: p.id, x: dx, z: dz });
  }
}

/** Analytic: kills of each type for the delivery (expected value), alone and per east-camp round. */
export function analytic(): { perKill: Record<string, Record<string, number>>; need: Record<string, number> } {
  return { perKill: expectedDrops(), need: deliveryOf(QUESTS_BY_ID.get(Q2)!) };
}

export { ENEMIES };
