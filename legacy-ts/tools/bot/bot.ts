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
 *
 * 5g: profiles (profiles.json): "ideal" reacts perfectly every tick (the 5f
 * baseline); "human" sends every command reactionMs late, waits targetDelayMs
 * before switching to a new enemy, uses a ready skill only with skillChance per
 * opportunity, spends dialogSec in each conversation and turnInWaitSec after
 * each hand-in. The bot's own choices use its own seeded RNG (never the sim's).
 *
 * Post-chain mode (`post`): after the chain the bot farms camps and crafts at
 * the workshop until a level or a time limit. Craft rule: an upgrade is a limb
 * of higher rarity than the one in its slot (no slot is ever empty: the default
 * limbs are common); whenever any upgrade is affordable it walks to the
 * workshop and crafts the highest-rarity one (ties: recipes.json order), then
 * equips it like the golem screen does (equipFromInventory; the replaced limb
 * goes back to the inventory) and the golem's stats are recomputed as at a new
 * run (hp keeps its share). It farms the camp with the best expected yield of
 * the cheapest upgrade's missing materials per distance.
 */
import type { SaveData } from '../../src/save/save';
import { missingFor, nodeSources, targetCampFor } from '../../src/sim/hints';
import { NODES_DATA, nodeReady } from '../../src/sim/nodes';
import { readFileSync } from 'node:fs';
import { CAMPS, computeStats, DEFAULT_LOADOUT, deathRespawnAt, DIALOGS_BY_ID, ENEMIES, LEVELS, LIMBS_BY_ID, LOOT, MATERIALS_BY_ID, NPCS, QUESTS_BY_ID, RECIPES, SKILLS_BY_ID, TERRAIN, VILLAGES, WORLD, type RecipeDef } from '../../src/sim/data';
import { applyGolemStats } from '../../src/sim/golemStats';
import { equipFromInventory } from '../../src/sim/inventory';
import { Rng } from '../../src/sim/rng';
import profilesJson from './profiles.json';
import { TICK_RATE } from '../../src/sim/constants';
import type { Command } from '../../src/sim/commands';
import { resolveNode, visibleChoices } from '../../src/sim/dialog';
import type { Entity } from '../../src/sim/entity';
import { npcBlockers, PLACED, safeZonesOf } from '../../src/sim/interact';
import { canDeliver, cloneQuestLog, deliveryOf, newQuestLog, questStatus } from '../../src/sim/quests';
import { skillUnlocked } from '../../src/sim/systems/combat';
import { World } from '../../src/sim/World';
import { villageMix, type WorldLayout } from '../../src/world/layout';
import { raidCampId, repairedItems, respawnPoint, spawnVillages, villageSaves, villageStateMap } from '../../src/sim/village';

export interface BotProfile {
  reactionMs: number;
  targetDelayMs: number;
  skillChance: number;
  skillRetryMs: number;
  dialogSec: number;
  turnInWaitSec: number;
  /** 5h: a ground stack farther than this (u) is not noticed (not walked to); 0 = never walks to drops (only what it steps on). */
  pickupNotice: number;
  /** 5h: how the bot picks the camp to farm for missing materials. loot = knows loot.json (5f/5g bots); nearest = no knowledge (nearest camp with someone alive); hint = only what the game shows (quest hint source camp). */
  campChoice?: 'loot' | 'nearest' | 'hint';
  /**
   * Aşama 17: gather / mine for Q2 (default on): a missing delivery material
   * with a node source in the quest hint (hints.ts nodeSources) -> the nearest
   * ready node of that type within gatherMaxDist (u); none -> camps as before.
   */
  gather?: boolean;
  gatherMaxDist?: number;
}
export type ProfileName = 'ideal' | 'human';
export const PROFILES: Record<ProfileName, BotProfile> = { ideal: profilesJson.ideal, human: profilesJson.human };

/** Problems with a profile's values (empty = valid). */
export function checkProfile(p: BotProfile): string[] {
  const bad: string[] = [];
  const num = (k: keyof BotProfile, lo: number, hi: number) => {
    const v = p[k];
    if (typeof v !== 'number' || !Number.isFinite(v) || v < lo || v > hi) bad.push(`${k}=${v} (${lo}..${hi})`);
  };
  num('reactionMs', 0, 2000);
  num('targetDelayMs', 0, 5000);
  num('skillChance', 0, 1);
  num('skillRetryMs', 0, 20000);
  num('dialogSec', 0, 120);
  num('turnInWaitSec', 0, 60);
  num('pickupNotice', 0, 30);
  if (p.campChoice !== undefined && !['loot', 'nearest', 'hint'].includes(p.campChoice)) bad.push(`campChoice=${p.campChoice}`);
  if (p.gatherMaxDist !== undefined) num('gatherMaxDist', 0, 300);
  return bad;
}

const RARITY = ['common', 'rare', 'epic', 'legendary'];
const rarityOf = (limbId: string | undefined) => RARITY.indexOf(LIMBS_BY_ID.get(limbId ?? '')?.rarity ?? 'common');
const msToTicks = (ms: number) => Math.round((ms / 1000) * TICK_RATE);

const Q1 = 'clear_raiders';
const Q2 = 'return_goods';

let baseLayout: WorldLayout | null = null;
/** Aşama 15: the layout as the world's starting village looks now (staged repair). */
const layoutOf = (world: World) => {
  baseLayout ??= JSON.parse(readFileSync(new URL('../../public/world/meadow.json', import.meta.url), 'utf8')) as WorldLayout;
  const v = world.villages.find((k) => k.id === VILLAGES[0].id);
  return villageMix(baseLayout, v ? repairedItems(VILLAGES[0], v) : () => false);
};

/** The starting world as Game.startWorld builds it for a new save. */
export function makeBotWorld(seed: number, village: 'ruined' | 'clean' = 'ruined', save: SaveData | null = null, startAt?: { x: number; z: number }): { world: World; player: Entity } {
  const world = new World(seed);
  world.halfSize = WORLD.halfSize;
  world.walkHalf = WORLD.walkHalf ?? WORLD.halfSize;
  // 5h: a (migrated) save starts the bot like Game does: its golem, materials, quest log, village look and position.
  const g = save?.golem;
  // Aşama 17: a new game starts at the village spawn point (outside while not repaired).
  const at = startAt ?? (g && Number.isFinite(g.pos.x) && Number.isFinite(g.pos.z) ? g.pos : respawnPoint({ [VILLAGES[0].id]: village === 'clean' ? 'repaired' : 'invaded' }));
  const player = world.spawnPlayer(g ? { ...g.loadout } : DEFAULT_LOADOUT, at.x, at.z, 0, { level: g?.level ?? 1, xp: g?.xp ?? 0 }, g ? [...g.inventory] : [], g ? { ...g.materials } : {});
  player.quests = save ? cloneQuestLog(save.progress) : newQuestLog();
  world.safeZones = safeZonesOf(VILLAGES);
  world.interactables = PLACED;
  world.npcBlockers = npcBlockers();
  world.spawnCamps();
  world.spawnNodes(); // Aşama 17: gathering nodes, as Game.startWorld
  // Aşama 15: village state machine (save, else invaded = a new game; 'clean' = already repaired).
  spawnVillages(world, save ? save.world.villages : villageSaves({ start: { state: village === 'clean' ? 'repaired' : 'invaded', sec: 0 } }));
  world.setColliders(layoutOf(world).colliders);
  return { world, player };
}

export interface StuckEvent {
  min: number;
  x: number;
  z: number;
  phase: string;
  target: string;
}

export interface PostChain {
  /** Stop at this level ... */
  level: number;
  /** ... or after this many sim minutes in total. */
  maxMin: number;
}

export interface CraftLog {
  min: number;
  level: number;
  limb: string;
  slot: string;
  rarity: string;
  replaced: string;
}

export interface PostResult {
  /** Sim minute each level was reached (index = level). */
  levelAt: Record<number, number>;
  crafts: CraftLog[];
  /** Carried materials once a minute (after the chain too). */
  matsByMin: { min: number; mats: Record<string, number> }[];
  /** Sim minutes spent near (≤ 12 u of) each camp, and in the village zone. */
  stay: Record<string, number>;
  deathsAfterChain: number;
  damageAfterChain: number;
  endReason: 'level' | 'time';
  loadout: Record<string, string>;
}

export interface BotResult {
  seed: number;
  profile: ProfileName | 'custom';
  result: 'done' | 'timeout';
  /** Phase the bot was in at the end (timeout: where it got stuck in the chain). */
  endPhase: string;
  /** Sim minutes. q1Ready: 8th kill; q1Done: turned in; q2Collect: from q2 start until it carried the delivery; total: q2 done. */
  /** Sim minute quest 1 was taken (end of the first conversation). */
  q1StartMin: number | null;
  q1ReadyMin: number | null;
  q1DoneMin: number | null;
  q2CollectMin: number | null;
  totalMin: number | null;
  levelAtQ1: number | null;
  levelAtEnd: number;
  /** Aşama 16: gold carried at the end (picked-up kill gold; the bot does not trade). */
  gold: number;
  /** Level when quest 1 was taken (Q1 clear time is measured from there). */
  levelAtQ1Start: number | null;
  /** Sim minute the starting village became cleared (all raiders dead) and the golem level then. */
  clearMin: number | null;
  levelAtClear: number | null;
  deaths: number;
  damageTaken: number;
  /** Enemy deaths credited to the golem (share range), per type. */
  kills: Record<string, number>;
  /** Materials dropped by those kills, per enemy type. */
  dropsByEnemy: Record<string, Record<string, number>>;
  /** Materials picked up (total). */
  collected: Record<string, number>;
  /** Aşama 17: materials gathered / mined from nodes (total). */
  gathered: Record<string, number>;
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
  post?: PostResult;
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
  readonly prof: BotProfile;
  /** Bot's own decisions (skill dice); never the sim's RNG. */
  private readonly rng: Rng;
  /** Commands decided but not yet sent (reaction delay): [send tick, command]. */
  private readonly queue: [number, Command][] = [];
  /** Standing still (dialog screen / after a hand-in) until this tick. */
  private waitUntil = -1;
  private talkStart = -1;
  /** Enemy the bot has committed to, and a newly seen one it is still reacting to. */
  private engagedId = 0;
  private pendingId = 0;
  private pendingSince = 0;
  private readonly skillRoll: number[] = [];
  private q2DoneTick = -1;
  private wantCraft: RecipeDef | null = null;
  private lastMatsMin = -1;
  private chainDeaths = 0;
  private chainDamage = 0;

  constructor(readonly seed: number, profile: ProfileName | BotProfile = 'ideal', readonly post: PostChain | null = null, save: SaveData | null = null) {
    const { world, player } = makeBotWorld(seed, 'ruined', save);
    this.world = world;
    this.p = player;
    this.prof = typeof profile === 'string' ? PROFILES[profile] : profile;
    const bad = checkProfile(this.prof);
    if (bad.length) throw new Error(`bot profile: ${bad.join(', ')}`);
    this.rng = new Rng((seed * 0x9e3779b1) ^ 0x5bd1e995);
    this.r = {
      seed,
      profile: typeof profile === 'string' ? profile : 'custom',
      result: 'timeout',
      endPhase: '',
      q1StartMin: null,
      q1ReadyMin: null,
      q1DoneMin: null,
      q2CollectMin: null,
      totalMin: null,
      levelAtQ1: null,
      levelAtEnd: 1,
      deaths: 0,
      gold: 0,
      levelAtQ1Start: null,
      clearMin: null,
      levelAtClear: null,
      damageTaken: 0,
      kills: {},
      dropsByEnemy: {},
      collected: {}, gathered: {},
      carriedAtDelivery: null,
      walked: 0,
      stuck: [],
      stuckCount: 0,
      stuckEpisodes: 0,
      finalTick: 0,
      finalPos: [0, 0],
    };
    if (post) this.r.post = { levelAt: { 1: 0 }, crafts: [], matsByMin: [], stay: {}, deathsAfterChain: 0, damageAfterChain: 0, endReason: 'time', loadout: {} };
  }

  private get min(): number {
    return Math.round((this.world.tick / TICK_RATE / 60) * 100) / 100;
  }

  /** Run until the chain is done or `maxMinutes` of sim time passed. */
  run(maxMinutes = 60): BotResult {
    const end = maxMinutes * 60 * TICK_RATE;
    if (this.post) maxMinutes = Math.max(maxMinutes, this.post.maxMin);
    const stop = this.post ? this.post.maxMin * 60 * TICK_RATE : end;
    while (this.world.tick < Math.min(end, stop) && this.phase !== 'done' && this.phase !== 'post:done') this.tick();
    if (this.post) this.finishPost();
    this.r.endPhase = this.phase;
    this.r.result = this.phase === 'done' || this.r.totalMin !== null ? 'done' : 'timeout';
    this.r.levelAtEnd = this.p.level;
    this.r.gold = this.p.gold ?? 0;
    this.r.finalTick = this.world.tick;
    this.r.finalPos = [Math.round(this.p.pos.x * 100) / 100, Math.round(this.p.pos.z * 100) / 100];
    if (!this.r.carriedAtDelivery) this.r.carriedAtDelivery = { ...(this.p.materials ?? {}) };
    return this.r;
  }

  tick(): void {
    const cmds: Command[] = [];
    const emit = (c: Command) => cmds.push(c);
    const px = this.p.pos.x, pz = this.p.pos.z;
    const delay = msToTicks(this.prof.reactionMs);
    const later = (c: Command) => (delay > 0 ? this.queue.push([this.world.tick + delay, c]) : cmds.push(c));
    if (this.p.deadTicks > 0 || this.respawnIn >= 0) {
      if (this.respawnIn > 0 && --this.respawnIn === 0) {
        const at = respawnPoint(villageStateMap(this.world)); // outside an invaded village (Aşama 15)
        later({ type: 'Respawn', entityId: this.p.id, x: at.x, z: at.z });
        this.respawnIn = -1;
      }
    } else if (this.world.tick < this.waitUntil) later({ type: 'MoveDir', entityId: this.p.id, x: 0, z: 0 });
    else this.decide(later);
    while (this.queue.length && this.queue[0][0] <= this.world.tick) cmds.push(this.queue.shift()![1]);
    void emit;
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
        this.queue.length = 0; // what was still on the way is moot for a dead golem
        this.respawnIn = Math.round(TICK_RATE * deathRespawnAt(WORLD.death));
      } else if (ev.type === 'pickup' && ev.id === p.id) this.r.collected[ev.material] = (this.r.collected[ev.material] ?? 0) + ev.count;
      else if (ev.type === 'gather' && ev.what === 'done' && ev.id === p.id) this.r.gathered[ev.material] = (this.r.gathered[ev.material] ?? 0) + ev.count;
      else if (ev.type === 'villageState' || ev.type === 'villageStage') {
        w.setColliders(layoutOf(w).colliders);
        if (ev.type === 'villageState' && ev.state === 'cleared' && this.r.clearMin === null) (this.r.clearMin = this.min), (this.r.levelAtClear = p.level);
      }
      else if (ev.type === 'crafted' && ev.id === p.id && ev.result === 'ok') this.equipCrafted(ev.limb);
      else if (ev.type === 'levelUp' && ev.id === p.id && this.r.post) this.r.post.levelAt[ev.level] = this.min;
    }
    if (this.r.post) this.postBook();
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
      if (!this.post) {
        this.phase = 'done';
        return;
      }
      return this.decidePost(emit);
    }
    // Talk when the elder has something for us.
    const talk = s1 === 'none' || s1 === 'ready' || (s1 === 'done' && s2 === 'none') || (s2 === 'active' && canDeliver(log, Q2, mats));
    const enemy = this.engage(this.nearestEnemy(9));
    if (enemy && !this.inZone()) return this.fight(enemy, emit);
    if (talk) {
      this.phase = s1 === 'none' ? 'talk:start' : s1 === 'ready' ? 'talk:turnin1' : 'talk:deliver';
      return this.goTalk(emit);
    }
    const pick = this.nearestPickup(this.prof.pickupNotice);
    if (pick) {
      this.phase = s1 === 'active' ? 'q1:loot' : 'q2:loot';
      this.target = `pickup ${pick.material}`;
      return this.walk(pick.x, pick.z, 0.3, emit);
    }
    // Aşama 17: gather / mine the missing Q2 materials the hint names a node type for.
    if (s1 === 'done' && s2 === 'active' && this.prof.gather !== false) {
      if (this.p.gather) {
        this.phase = 'q2:gather';
        return; // standing still while the gather runs (moving would cancel it)
      }
      const i = this.gatherTarget();
      if (i >= 0) {
        const n = this.world.nodes[i];
        this.phase = 'q2:gather';
        this.target = `node ${n.id} ${n.type}`;
        if (Math.hypot(n.x - this.p.pos.x, n.z - this.p.pos.z) <= NODES_DATA.range) {
          emit({ type: 'MoveDir', entityId: this.p.id, x: 0, z: 0 });
          emit({ type: 'Gather', entityId: this.p.id, node: i });
          // wait for the (delayed) command to start the gather before deciding again
          this.waitUntil = this.world.tick + msToTicks(this.prof.reactionMs) + 2;
          return;
        }
        return this.walk(n.x, n.z, NODES_DATA.range - 0.4, emit);
      }
    }
    // Aşama 15: Q1 = clear the village raiders (their camp), else the delivery farm.
    const raid = this.world.camps.find((c) => c.id === raidCampId(VILLAGES[0].id) && this.campAlive(c) > 0);
    const camp = s1 === 'active' ? raid ?? this.nearestCamp() : this.bestCampForDelivery();
    this.phase = s1 === 'active' ? 'q1:hunt' : 'q2:farm';
    this.target = `camp ${camp.id}`;
    // Walk to the camp; its members notice the golem and come (wait at the edge of the clearing).
    this.walk(camp.x, camp.z, 3, emit);
  }

  /** Nearest ready node whose type the Q2 hint lists for a still-missing material (within gatherMaxDist), or -1. */
  private gatherTarget(): number {
    const missing = new Set(missingFor(Q2, this.p.materials ?? {}).map(([m]) => m));
    const hinted = new Set(Object.entries(NODES_DATA.types).filter(([, t]) => missing.has(t.material) && nodeSources(t.material).includes(t.name)).map(([id]) => id));
    let best = -1, bd = this.prof.gatherMaxDist ?? 60;
    for (let i = 0; i < this.world.nodes.length; i++) {
      const n = this.world.nodes[i];
      if (!hinted.has(n.type) || !nodeReady(this.world, i)) continue;
      const d = Math.hypot(n.x - this.p.pos.x, n.z - this.p.pos.z);
      if (d >= bd) continue;
      // The bot walks straight (no path finding): only nodes with a clear line from here and back to the elder.
      const el = this.world.interactables.find((k) => k.npc === 'elder');
      if (!this.clearLine(this.p.pos.x, this.p.pos.z, n.x, n.z) || (el && !this.clearLine(n.x, n.z, el.wx, el.wz))) continue;
      (bd = d), (best = i);
    }
    return best;
  }

  /** No static collider / water on the straight line a→b (0.5 u steps, golem-sized), the last 2 u excluded. */
  private clearLine(ax: number, az: number, bx: number, bz: number): boolean {
    const st = this.world.statics;
    const len = Math.hypot(bx - ax, bz - az);
    for (let t = 0.5; t < len - 2; t += 0.5) {
      const x = ax + ((bx - ax) * t) / len, z = az + ((bz - az) * t) / len;
      if (st?.hits(x, z, 0.6) || TERRAIN.isWater(x, z)) return false;
    }
    return true;
  }

  private inZone(): boolean {
    for (const z of this.world.safeZones) if (!z.off && Math.hypot(this.p.pos.x - z.x, this.p.pos.z - z.z) <= z.r) return true;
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
    let n = 0;
    for (const s of c.slots) {
      const e = s.entityId ? this.world.get(s.entityId) : undefined;
      if (e ? this.world.isAlive(e) : s.alive) n++;
    }
    return n;
  }

  private nearestCamp() {
    const cs = [...this.world.camps].sort((a, b) => Math.hypot(a.x - this.p.pos.x, a.z - this.p.pos.z) - Math.hypot(b.x - this.p.pos.x, b.z - this.p.pos.z));
    return cs.find((c) => this.campAlive(c) > 0) ?? cs[0];
  }

  /** Camp with the best expected yield of the still-missing delivery materials per distance. */
  private bestCampForDelivery() {
    if (this.prof.campChoice === 'nearest') return this.nearestCamp();
    if (this.prof.campChoice === 'hint') {
      // Only what the game shows: the quest hint's target camp (dialog list / map ring).
      const id = targetCampFor(missingFor(Q2, this.p.materials ?? {}));
      const c = id ? this.world.camps.find((k) => k.id === id) : undefined;
      if (c) return c;
    }
    return this.bestCampFor(deliveryOf(QUESTS_BY_ID.get(Q2)!));
  }

  private bestCampFor(need: Record<string, number>) {
    const mats = this.p.materials ?? {};
    const exp = expectedDrops();
    let best = this.world.camps[0], bs = -1;
    for (const c of this.world.camps) {
      const def = CAMPS.camps.find((d) => d.id === c.id);
      let v = 0;
      for (const m of def?.members ?? [])
        for (const [mat, n] of Object.entries(need)) if ((mats[mat] ?? 0) < n) v += m.count * (exp[m.enemy]?.[mat] ?? 0);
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
    // Skills when they'd do something (see the kind checks below).
    for (let i = 0; i < p.skills.length; i++) {
      const s = p.skills[i];
      const def = SKILLS_BY_ID.get(s.id);
      if (!def || s.cooldownTicks > 0 || !skillUnlocked(p, i)) continue;
      const kind = def.kind;
      // Aşama 13 (R7): area skills with the enemy close, the cone with it in reach.
      if ((kind === 'groundSlam' || kind === 'dustField') && d > 2.5) continue;
      if (kind === 'quake' && d > 4) continue;
      if (kind === 'headbutt' && d > 3) continue;
      // a usable moment: human profile takes it with skillChance, else looks again after skillRetryMs
      if (this.prof.skillChance < 1) {
        if (this.world.tick < (this.skillRoll[i] ?? 0)) continue;
        if (this.rng.next() >= this.prof.skillChance) {
          this.skillRoll[i] = this.world.tick + msToTicks(this.prof.skillRetryMs);
          continue;
        }
        this.skillRoll[i] = this.world.tick + p.skills[i].cooldownTotal; // used: next chance after its cooldown
      }
      emit({ type: 'UseSkill', entityId: p.id, slot: i });
    }
  }

  private goTalk(emit: (c: Command) => void): void {
    const npc = NPCS[0];
    const it = this.world.interactables.find((i) => i.npc === npc.id)!;
    this.target = `npc ${npc.id}`;
    if (Math.hypot(this.p.pos.x - it.wx, this.p.pos.z - it.wz) > it.range - 0.4) return this.walk(it.wx, it.wz, it.range - 0.6, emit);
    emit({ type: 'MoveDir', entityId: this.p.id, x: 0, z: 0 });
    // the dialog screen is open for dialogSec (the world keeps running, as in the game)
    if (this.talkStart < 0) this.talkStart = this.world.tick;
    if (this.world.tick - this.talkStart < this.prof.dialogSec * TICK_RATE) return;
    this.talkStart = -1;
    this.talk(npc.id, npc.dialog);
  }

  /** Dialog like a player: take the choice that moves the quest on (actions first), else the next node, else close. */
  private talk(npc: string, dialogId: string): void {
    const d = DIALOGS_BY_ID.get(dialogId)!;
    let node: string | null = d.start;
    for (let hop = 0; node && hop < 12; hop++) {
      const ctx = { log: this.p.quests, mats: this.p.materials ?? {}, villages: villageStateMap(this.world) };
      const r = resolveNode(d, node, ctx);
      if (!r) break;
      const vis = visibleChoices(r.node, ctx);
      const c = vis.find((v) => v.choice.actions?.length)?.choice ?? vis.find((v) => v.choice.goto !== null)?.choice ?? null;
      if (!c) break;
      for (const action of c.actions ?? []) {
        if ('deliver' in action) this.r.carriedAtDelivery = { ...(this.p.materials ?? {}) };
        const evs = this.world.applyNow({ type: 'Dialog', entityId: this.p.id, npc, action });
        for (const ev of evs) {
          if (ev.type === 'levelUp' && ev.id === this.p.id && this.r.post) this.r.post.levelAt[ev.level] = this.min;
          if (ev.type !== 'quest') continue;
          if (ev.quest === Q1 && ev.what === 'start') (this.r.q1StartMin = Math.round((this.world.tick / TICK_RATE / 60) * 10000) / 10000), (this.r.levelAtQ1Start = this.p.level);
          if (ev.quest === Q1 && ev.what === 'done') (this.r.q1DoneMin = this.min), (this.r.levelAtQ1 = this.p.level);
          if (ev.quest === Q2 && ev.what === 'start') this.q2StartTick = this.world.tick;
          if (ev.quest === Q2 && ev.what === 'done') (this.r.totalMin = this.min), (this.q2DoneTick = this.world.tick), (this.chainDeaths = this.r.deaths), (this.chainDamage = this.r.damageTaken);
          if (ev.what === 'done' || ev.what === 'deliver') this.waitUntil = Math.max(this.waitUntil, this.world.tick) + Math.round(this.prof.turnInWaitSec * TICK_RATE);
          if (ev.quest === Q2 && ev.what === 'deliver' && this.r.q2CollectMin === null) this.r.q2CollectMin = Math.round(((this.world.tick - this.q2StartTick) / TICK_RATE / 60) * 100) / 100;
        }
        if (evs.some((e) => e.type === 'villageState' || e.type === 'villageStage')) this.world.setColliders(layoutOf(this.world).colliders);
      }
      node = c.goto;
    }
  }

  /** Target switching with the profile's delay: a new nearest enemy is engaged only after targetDelayMs. */
  private engage(e: Entity | null): Entity | null {
    if (!e) {
      this.pendingId = 0;
      return null;
    }
    const cur = this.engagedId ? this.world.get(this.engagedId) : undefined;
    if (e.id === this.engagedId) return e;
    if (this.prof.targetDelayMs <= 0) {
      this.engagedId = e.id;
      return e;
    }
    if (this.pendingId !== e.id) {
      this.pendingId = e.id;
      this.pendingSince = this.world.tick;
    }
    if (this.world.tick - this.pendingSince >= msToTicks(this.prof.targetDelayMs)) {
      this.engagedId = e.id;
      this.pendingId = 0;
      return e;
    }
    // still reacting: keep on the old target while it lives and is near
    return cur && this.world.isAlive(cur) && Math.hypot(cur.pos.x - this.p.pos.x, cur.pos.z - this.p.pos.z) < 9 ? cur : null;
  }

  // ---- post-chain: farm + craft (see the header) ----

  /** Upgrades affordable now, best first (rarity, then recipes.json order). */
  private affordableUpgrade(): RecipeDef | null {
    const mats = this.p.materials ?? {}, lo = this.p.loadout!;
    let best: RecipeDef | null = null;
    for (const r of RECIPES) {
      const limb = LIMBS_BY_ID.get(r.limb);
      if (!limb || rarityOf(r.limb) <= rarityOf(lo[limb.slot])) continue;
      if (Object.entries(r.cost).some(([m, n]) => (mats[m] ?? 0) < n)) continue;
      if (!best || rarityOf(r.limb) > rarityOf(best.limb)) best = r;
    }
    return best;
  }

  /** The upgrade closest to affordable (fewest missing materials), for choosing where to farm. */
  private nextGoal(): RecipeDef | null {
    const mats = this.p.materials ?? {}, lo = this.p.loadout!;
    let best: RecipeDef | null = null, bm = Infinity;
    for (const r of RECIPES) {
      const limb = LIMBS_BY_ID.get(r.limb);
      if (!limb || rarityOf(r.limb) !== rarityOf(lo[limb.slot]) + 1) continue;
      let miss = 0;
      for (const [m, n] of Object.entries(r.cost)) miss += Math.max(0, n - (mats[m] ?? 0));
      if (miss < bm) (bm = miss), (best = r);
    }
    return best;
  }

  private decidePost(emit: (c: Command) => void): void {
    const post = this.post!;
    if (this.p.level >= post.level) {
      this.phase = 'post:done';
      this.r.post!.endReason = 'level';
      return;
    }
    const enemy = this.engage(this.nearestEnemy(9));
    if (enemy && !this.inZone()) {
      this.fight(enemy, emit);
      this.phase = 'post:fight';
      return;
    }
    this.wantCraft ??= this.affordableUpgrade();
    if (this.wantCraft) {
      const st = this.world.interactables.find((i) => i.craft) ?? this.world.interactables.find((i) => i.npc === 'smith')!; // Aşama 18: only the smith crafts
      this.phase = 'post:craft';
      this.target = `craft ${this.wantCraft.limb}`;
      if (Math.hypot(this.p.pos.x - st.wx, this.p.pos.z - st.wz) > st.range - 0.4) return this.walk(st.wx, st.wz, st.range - 0.6, emit);
      emit({ type: 'MoveDir', entityId: this.p.id, x: 0, z: 0 });
      emit({ type: 'Craft', entityId: this.p.id, limbId: this.wantCraft.limb });
      this.waitUntil = this.world.tick + Math.round(this.prof.turnInWaitSec * TICK_RATE) + msToTicks(this.prof.reactionMs) + 1;
      this.wantCraft = null;
      return;
    }
    const pick = this.nearestPickup(this.prof.pickupNotice);
    if (pick) {
      this.phase = 'post:loot';
      this.target = `pickup ${pick.material}`;
      return this.walk(pick.x, pick.z, 0.3, emit);
    }
    const goal = this.nextGoal();
    const camp = goal ? this.bestCampFor(goal.cost) : this.nearestCamp();
    this.phase = 'post:farm';
    this.target = `camp ${camp.id}`;
    this.walk(camp.x, camp.z, 3, emit);
  }

  private equipCrafted(limbId: string): void {
    const p = this.p, inv = (p.inventory ??= []);
    const i = inv.lastIndexOf(limbId);
    const limb = LIMBS_BY_ID.get(limbId);
    if (i < 0 || !limb || !this.r.post) return;
    const replaced = p.loadout![limb.slot];
    if (rarityOf(limbId) <= rarityOf(replaced)) return;
    equipFromInventory(p.loadout!, inv, i);
    const share = p.hp / p.maxHp;
    applyGolemStats(p, computeStats(p.loadout!, p.level));
    p.hp = Math.max(1, Math.round(p.maxHp * share));
    this.r.post.crafts.push({ min: this.min, level: p.level, limb: limbId, slot: limb.slot, rarity: limb.rarity, replaced });
  }

  private postBook(): void {
    const post = this.r.post!, w = this.world, p = this.p;
    const m = Math.floor(w.tick / TICK_RATE / 60);
    if (m !== this.lastMatsMin) {
      this.lastMatsMin = m;
      post.matsByMin.push({ min: m, mats: { ...(p.materials ?? {}) } });
    }
    let where = 'yol';
    if (this.inZone()) where = 'köy';
    else
      for (const c of w.camps)
        if (Math.hypot(c.x - p.pos.x, c.z - p.pos.z) <= 12) {
          where = c.id;
          break;
        }
    post.stay[where] = (post.stay[where] ?? 0) + 1;
  }

  private finishPost(): void {
    const post = this.r.post!;
    if (this.phase !== 'post:done') post.endReason = 'time';
    for (const k of Object.keys(post.stay)) post.stay[k] = Math.round((post.stay[k] / TICK_RATE / 60) * 100) / 100;
    post.deathsAfterChain = this.r.deaths - this.chainDeaths;
    post.damageAfterChain = this.r.damageTaken - this.chainDamage;
    post.loadout = { ...this.p.loadout! };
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
