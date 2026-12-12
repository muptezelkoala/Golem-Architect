import type { Command } from '../sim/commands';
import { TICK_RATE } from '../sim/constants';
import type { EntityId } from '../sim/entity';
import type { World } from '../sim/World';
import { RouteFollower, STRESS_HALF, STRESS_ROUTE } from './stressRoute';
import type { ChunkStats } from '../render/chunks/ChunkManager';
import type { ResizeRecord } from '../render/GameRenderer';
import { LOOT, MATERIALS, VILLAGES } from '../sim/data';
import { zoneAt } from '../sim/interact';
import { spawnPickup } from '../sim/systems/loot';
import { skillUnlocked } from '../sim/systems/combat';

/** In-village stress loop (5d): a 5 u circle around the starting village's well square. */
const VILLAGE_LOOP: [number, number][] = Array.from({ length: 10 }, (_, k) => {
  const a = (k / 10) * Math.PI * 2;
  return [Math.round((VILLAGES[0].x + Math.cos(a) * 5) * 10) / 10, Math.round((VILLAGES[0].z + Math.sin(a) * 5) * 10) / 10] as [number, number];
});

/**
 * Dense in-village run (5g, `?invillage=dense`): the golem walks an 8 u circle
 * inside the zone and 32 enemies stand fixed in the 15.5-18 u ring just outside
 * it (the crowd a player sees from the village when a pack gathers at the edge).
 */
const DENSE_LOOP: [number, number][] = Array.from({ length: 12 }, (_, k) => {
  const a = (k / 12) * Math.PI * 2;
  return [Math.round((VILLAGES[0].x + Math.cos(a) * 8) * 10) / 10, Math.round((VILLAGES[0].z + Math.sin(a) * 8) * 10) / 10] as [number, number];
});
const DENSE_RING: [number, number] = [15.5, 18];
const villageParam = new URLSearchParams(location.search).get('invillage');

/** Temporary (2a decision gate): worst-case scene driver + frame metrics. */
export const STRESS = {
  /** 2 minutes; `?stress=20` in the URL shortens it (for quick checks). */
  durationSec: Number(new URLSearchParams(location.search).get('stress')) || 120,
  /** `?enemies=64` in the URL raises it (benchmark matrix: finding the limit). */
  enemies: Number(new URLSearchParams(location.search).get('enemies')) || 32,
  /** `?pickups=20`: keep this many limbs on the ground near the golem (pickup render cost). */
  pickups: Math.max(0, Number(new URLSearchParams(location.search).get('pickups')) || 0),
  /** `?skills=1`: the golem starts at the level that unlocks every skill and the bot uses all four whenever ready. */
  skills: new URLSearchParams(location.search).get('skills') === '1' || new URLSearchParams(location.search).get('autoskill') === '1',
  /** `?autoskill=1` (Aşama 13): same as skills=1 (all four skills cast whenever ready), named for the skill-effect bench. */
  /** `?camps=N` (Aşama 11): N synthetic camps (~10 enemies each) around the start; the free pack is then off (camp streaming only). */
  camps: Math.max(0, Math.floor(Number(new URLSearchParams(location.search).get('camps')) || 0)),
  /** `?invillage=1` (5d): the golem circles inside the starting village with the safe zones on; the pack waits outside. */
  inVillage: villageParam === '1' || villageParam === 'dense',
  /** `?invillage=dense` (5g): enemies pinned in the ring just outside the zone (see DENSE_LOOP). */
  dense: villageParam === 'dense',
  /** World: public/world/meadow_stress.json (3x the meadow scatter, baked at build time). */
  /** Golem runs slower than usual so the pack keeps up and keeps fighting. */
  runSpeed: 3.4,
  /** A hitch is a frame below 30 FPS; with the 30 FPS cap: 1.5x the 33.3 ms target. */
  /** Stress world is 200x200 (same terrain as the real world) so the golem keeps crossing into unloaded chunks. */
  halfSize: STRESS_HALF,
  hitchMs: 1000 / 30 + 1.5,
  hitchMsCapped: (1000 / 30) * 1.5,
};

const ENEMY_MIX = ['minion', 'minion', 'rogue', 'minion', 'warrior', 'rogue', 'mage', 'minion'];

/**
 * Drives the player like a bot: follows STRESS_ROUTE, keeps swinging, uses
 * the slam on cooldown, and keeps ~32 enemies around it (respawning ahead of
 * the golem). The player is invulnerable so the run always lasts the full
 * duration.
 */
export class StressDriver {
  private t = 0;
  private spawnIdx = 0;
  private readonly route = STRESS.dense ? DENSE_LOOP : STRESS.inVillage ? VILLAGE_LOOP : STRESS_ROUTE;
  private readonly follower = new RouteFollower(this.route, STRESS.runSpeed, TICK_RATE);
  /** Dense run: where each pinned enemy stands. */
  private readonly anchors = new Map<EntityId, [number, number]>();
  private readonly dir: [number, number] = [0, 0];
  /** Camp sleep bookkeeping (3b): camp-ticks asleep, sleep/wake transitions, enemy position jumps. */
  private sleepTicks = 0;
  private campTicks = 0;
  private transitions = 0;
  private jumps = 0;
  private wasAsleep: boolean[] = [];
  private readonly lastPos = new Map<EntityId, [number, number]>();
  private ticks = 0;

  constructor(private readonly playerId: EntityId) {}

  tick(world: World, emit: (c: Command) => void): void {
    this.t += 1 / TICK_RATE;
    const p = world.get(this.playerId);
    if (!p) return;
    p.hp = p.maxHp;
    p.deadTicks = 0;
    p.moveSpeed = STRESS.runSpeed;

    // Path: waypoint loop over the terrain (with stuck handling).
    this.follower.step(p.pos.x, p.pos.z, this.dir);
    const [mx, mz] = this.dir;
    const [tx, tz] = this.route[this.follower.wp];
    const dx = tx - p.pos.x;
    const dz = tz - p.pos.z;
    emit({ type: 'MoveDir', entityId: p.id, x: mx, z: mz });
    emit({ type: 'Attack', entityId: p.id, targetId: 0 });
    const nSkills = STRESS.skills ? p.skills.length : 1;
    for (let i = 0; i < nSkills; i++) if (p.skills[i]?.cooldownTicks === 0 && skillUnlocked(p, i)) emit({ type: 'UseSkill', entityId: p.id, slot: i });

    this.trackSleep(world);
    if (STRESS.dense) return this.keepRing(world);
    if (STRESS.pickups > 0 && world.tick % 10 === 0) this.keepPickups(world, p.pos.x, p.pos.z, Math.atan2(dz, dx));
    // Keep the pack around the golem (camp members count as part of it and are never despawned).
    let alive = 0;
    for (const e of world.entities.values()) {
      if (e.kind !== 'enemy' || e.deadTicks > 0) continue;
      const far = Math.hypot(e.pos.x - p.pos.x, e.pos.z - p.pos.z);
      if (far > (STRESS.inVillage ? 32 : 17) && !e.camp) {
        world.despawn(e.id);
        continue;
      }
      alive++;
    }
    const lim = world.halfSize - 2;
    const heading = Math.atan2(dz, dx);
    for (let i = alive; i < (STRESS.camps ? 0 : STRESS.enemies); i++) {
      // Mostly ahead of the golem, at the edge of the view.
      const a = heading + (world.rng.next() - 0.5) * Math.PI * 1.6;
      const r = 6 + world.rng.next() * 6;
      let x = Math.max(-lim, Math.min(lim, p.pos.x + Math.cos(a) * r));
      let z = Math.max(-lim, Math.min(lim, p.pos.z + Math.sin(a) * r));
      const zi = world.safeZones.length ? zoneAt(world.safeZones, x, z, 1) : -1;
      if (zi >= 0) {
        // In-village run: the pack appears just outside the safe zone (it can't stand inside).
        const s = world.safeZones[zi], d = Math.hypot(x - s.x, z - s.z) || 1;
        x = s.x + ((x - s.x) / d) * (s.r + 1.5);
        z = s.z + ((z - s.z) / d) * (s.r + 1.5);
      }
      const e = world.spawnEnemy(ENEMY_MIX[this.spawnIdx++ % ENEMY_MIX.length], x, z);
      e.spawnTicks = Math.min(e.spawnTicks, 12);
    }
  }

  /** Dense run: STRESS.enemies enemies fixed in the ring around the village (refilled if one ever dies). */
  private keepRing(world: World): void {
    const v = VILLAGES[0];
    for (const [id, [x, z]] of this.anchors) {
      const e = world.get(id);
      if (!e || e.deadTicks > 0) {
        this.anchors.delete(id);
        continue;
      }
      e.pos.x = x;
      e.pos.z = z;
      e.moveSpeed = 0;
      world.lastSafe.delete(id);
    }
    for (let i = this.anchors.size; i < STRESS.enemies; i++) {
      const a = ((this.spawnIdx % STRESS.enemies) / STRESS.enemies) * Math.PI * 2 + (world.rng.next() - 0.5) * 0.15;
      const r = DENSE_RING[0] + world.rng.next() * (DENSE_RING[1] - DENSE_RING[0]);
      const x = v.x + Math.cos(a) * r, z = v.z + Math.sin(a) * r;
      const e = world.spawnEnemy(ENEMY_MIX[this.spawnIdx++ % ENEMY_MIX.length], x, z);
      e.spawnTicks = Math.min(e.spawnTicks, 12);
      e.moveSpeed = 0;
      this.anchors.set(e.id, [e.pos.x, e.pos.z]);
    }
  }

  /** `?pickups=N`: N material stacks on the ground ahead of the golem (refilled; far ones removed). */
  private keepPickups(world: World, px: number, pz: number, heading: number): void {
    for (let i = world.pickups.length - 1; i >= 0; i--) {
      const k = world.pickups[i];
      if (Math.hypot(k.x - px, k.z - pz) > 16) world.pickups.splice(i, 1);
    }
    while (world.pickups.length < Math.min(STRESS.pickups, LOOT.pickup.maxOnGround)) {
      // Loot RNG: keeps the combat / AI rolls the same as a run without pickups.
      const a = heading + (world.lootRng.next() - 0.5) * Math.PI * 1.8;
      const r = 3 + world.lootRng.next() * 7;
      spawnPickup(world, MATERIALS[this.spawnIdx++ % MATERIALS.length].id, 1 + (this.spawnIdx % 3), px + Math.cos(a) * r, pz + Math.sin(a) * r);
    }
  }

  /** Sleep statistics + enemy jump detection (an enemy moving > 2 u in one tick = teleport / pop). */
  private trackSleep(world: World): void {
    this.ticks++;
    world.camps.forEach((c, i) => {
      const asleep = !c.active;
      if (asleep) this.sleepTicks++;
      if (this.wasAsleep[i] !== undefined && this.wasAsleep[i] !== asleep) this.transitions++;
      this.wasAsleep[i] = asleep;
      this.campTicks++;
    });
    for (const e of world.entities.values()) {
      if (e.kind !== 'enemy') continue;
      const prev = this.lastPos.get(e.id);
      if (prev) {
        if (Math.hypot(e.pos.x - prev[0], e.pos.z - prev[1]) > 2) this.jumps++;
        prev[0] = e.pos.x;
        prev[1] = e.pos.z;
      } else this.lastPos.set(e.id, [e.pos.x, e.pos.z]);
    }
    if (this.lastPos.size > 600) this.lastPos.clear();
  }

  /** One report line: how much of the camp time was spent asleep. */
  sleepInfo(world: World | undefined): string {
    const total = world?.camps.length ?? 0;
    if (total === 0) return 'kamp yok';
    const pct = this.campTicks ? (this.sleepTicks / this.campTicks) * 100 : 0;
    return `${total} kamp · zamanın %${pct.toFixed(0)}'inde uykuda · ${this.transitions} uyku/uyanma geçişi · düşman sıçraması ${this.jumps}`;
  }

}

/** A frame this long during chunk loading counts as a loading hitch (benchmark). */
export const SLOW_FRAME_MS = 50;

export interface MetricsSummary {
  seconds: number;
  frames: number;
  avgFps: number;
  /** Lowest FPS of a 1-second window. */
  minFps: number;
  /** FPS of the 99th percentile frame time. */
  low1Fps: number;
  /** Enemies whose position projects into the view, per frame (5g: are they really drawn). */
  avgEnemiesInView: number;
  maxEnemiesInView: number;
  avgActiveEnemies: number;
  maxActiveEnemies: number;
  /** Corpses drawn per frame (Aşama 14). */
  avgCorpses: number;
  maxCorpses: number;
  avgTriangles: number;
  avgDrawCalls: number;
  maxFrameMs: number;
  medianFrameMs: number;
  hitches: number;
  slowFramesDuringChunkLoad: number;
  avgResolutionScale: number;
  /** A spike is a frame longer than this (ms): 1.5 × the frame interval of the active FPS limit. */
  spikeMs: number;
  /** Frames longer than 33 ms (the earlier fixed spike threshold). */
  spikes33: number;
  /** Sum of resize call times (ms). */
  resizeMsTotal: number;
  /** Frames in which performance.memory.usedJSHeapSize changed (GC detection self-check). */
  heapChangeFrames: number;
  /** A hitch is a frame longer than this (ms): 1000/30 + 1.5, or 1.5 x 33.3 with the 30 FPS cap. */
  hitchMs: number;
  spikeCount: number;
  spikesWithResize: number;
  spikesWithChunk: number;
  spikesWithGc: number;
  /** Spikes with none of the known causes. */
  spikesUnknown: number;
  /** How GC is detected: a drop of the JS heap (Chrome performance.memory) between frames, or not at all. */
  gcDetection: 'heap-drop' | 'unavailable';
  /** Frames shown after a resize had cleared the drawn canvas. */
  clearedFrames: number;
  resizeCount: number;
  /** Largest |canvas aspect - container aspect| / container aspect over all resizes (%). */
  maxAspectErrorPct: number;
}

/** The earlier fixed spike threshold (ms), still counted as `spikes33`. */
export const SPIKE_MS_LEGACY = 33;
/** Spike threshold: 1.5 × the frame interval at `fps` (25 ms at 60 FPS, 50 ms at 30). */
export const spikeMsFor = (fps: number): number => (1000 / fps) * 1.5;
export const SPIKE_RULE = 'frame interval > 1.5 × (1000 / active FPS limit): 25 ms without the cap (60 FPS target), 50 ms with the 30 FPS cap';
const SPIKE_LOG_MAX = 1000;
const RESIZE_LOG_MAX = 200;
const RESIZE_FOLLOW = 5;
/** The JS heap shrinking by more than this between two frames counts as a GC. */
const GC_DROP_BYTES = 512 * 1024;
const round2 = (n: number) => Math.round(n * 100) / 100;
export const aspectError = (w: number, h: number, cw: number, ch: number): number =>
  w > 0 && h > 0 && cw > 0 && ch > 0 ? Math.abs(w / h - cw / ch) / (cw / ch) : 0;

export type SpikeTag = 'resize' | 'chunk' | 'gc' | 'unknown';
export interface Spike {
  /** Seconds into the run. */
  t: number;
  ms: number;
  tags: SpikeTag[];
}
export interface ResizeEvent {
  t: number;
  source: ResizeRecord['source'];
  oldScale: number;
  newScale: number;
  oldCanvas: [number, number];
  newCanvas: [number, number];
  /** Container size in CSS pixels. */
  css: [number, number];
  aspectErrorPct: number;
  /** setPixelRatio + setSize call time on the main thread (ms). */
  callMs: number;
  /** Resized after the frame was drawn: that frame was presented cleared. */
  afterDraw: boolean;
  /** The next RESIZE_FOLLOW frame intervals (ms); the first one includes the resize. */
  nextFrames: number[];
}

export interface StressReport {
  text: string;
  pass: boolean;
}

/** Frame-time statistics, measured with performance.now (real frame intervals). */
export class StressMetrics {
  private frameTimes: number[] = [];
  /**
   * hitchMs: below 30 FPS (+ slack). spikeMs: 1.5 × the frame interval of the active
   * FPS limit (25 ms at 60, 50 ms with the 30 FPS cap).
   */
  constructor(
    readonly hitchMs: number = STRESS.hitchMs,
    readonly spikeMs: number = spikeMsFor(60),
  ) {}
  private last = 0;
  private elapsed = 0;
  private winFrames = 0;
  private winTime = 0;
  /** FPS of each completed 1-second window. */
  private windows: number[] = [];
  private instFrames = 0;
  private instTime = 0;
  instFps = 0;
  hitches = 0;
  /** Hitch frames that coincide with a chunk attach (this or the previous frame). */
  private hitchLoad = 0;
  private prevLoads = 0;
  private loadPrev = false;
  private simSum = 0;
  private animSum = 0;
  private submitSum = 0;
  private resSum = 0;
  private resMin = Infinity;
  private drawSum = 0;
  private triSum = 0;
  private samples = 0;
  /** Frames over SLOW_FRAME_MS while chunks were loading (queued / in a worker / attached this or last frame). */
  slowDuringLoad = 0;
  /** Canvas resizes during the run, each with the next RESIZE_FOLLOW frame times. */
  readonly resizes: ResizeEvent[] = [];
  /** Frames over SPIKE_MS with what happened around them. */
  readonly spikes: Spike[] = [];
  /** Frames presented after the canvas had been cleared by a resize (black frame). */
  clearedFrames = 0;
  private resizedNow = false;
  private resizedPrev = false;
  /** Spike counts over the whole run (the `spikes` list stops at SPIKE_LOG_MAX entries). */
  private spikeN = { all: 0, resize: 0, chunk: 0, gc: 0, unknown: 0 };
  /** Frames longer than the old fixed 33 ms threshold (kept for comparison with earlier JSON). */
  spikes33 = 0;
  /** Sum of all resize call times during the run (ms). */
  resizeMsTotal = 0;
  private heapPrev = 0;
  private viewSum = 0;
  private viewMax = 0;
  private viewN = 0;
  private actSum = 0;
  private actMax = 0;
  private actN = 0;
  private corpseSum = 0;
  private corpseMax = 0;
  private corpseN = 0;
  /** Frames where usedJSHeapSize changed: Chrome rounds / caches it, so a stale value means no GC detection. */
  private heapChanges = 0;
  private heapFrames = 0;
  private readonly heapAvailable = typeof (performance as unknown as { memory?: unknown }).memory === 'object';

  /** Living enemies simulated this frame (Aşama 11: camp streaming keeps it under activation.json maxActive). */
  activeEnemies(n: number): void {
    if (this.last === 0) return;
    this.actSum += n;
    this.actN++;
    if (n > this.actMax) this.actMax = n;
  }

  /** Corpses drawn this frame (Aşama 14: render.json corpse cap). */
  corpses(n: number): void {
    if (this.last === 0) return;
    this.corpseSum += n;
    this.corpseN++;
    if (n > this.corpseMax) this.corpseMax = n;
  }

  /** Enemies in view this frame (call after frame()). */
  enemiesInView(n: number): void {
    if (this.last === 0) return;
    this.viewSum += n;
    this.viewN++;
    if (n > this.viewMax) this.viewMax = n;
  }

  /** The renderer resized the canvas (called before this frame's frame()). */
  resizeEvent(r: ResizeRecord): void {
    if (this.last === 0) return; // not measuring yet (loading)
    this.resizedNow = true;
    this.resizeMsTotal += r.ms;
    if (r.afterDraw) this.clearedFrames++;
    if (this.resizes.length >= RESIZE_LOG_MAX) return;
    this.resizes.push({
      t: round2(this.elapsed / 1000),
      source: r.source,
      oldScale: round2(r.oldRatio),
      newScale: round2(r.newRatio),
      oldCanvas: [r.oldW, r.oldH],
      newCanvas: [r.newW, r.newH],
      css: [r.cssW, r.cssH],
      aspectErrorPct: round2(aspectError(r.newW, r.newH, r.cssW, r.cssH) * 100),
      callMs: round2(r.ms),
      afterDraw: r.afterDraw,
      nextFrames: [],
    });
  }

  get seconds(): number {
    return this.elapsed / 1000;
  }

  /** Forget the previous timestamp (after a pause / tab switch). */
  resetClock(): void {
    this.last = 0;
  }

  /** Per-frame CPU split (ms): simulation ticks, animation / scene update, draw submission. `res` = pixel ratio. */
  frame(drawCalls: number, triangles: number, cpu: { sim: number; anim: number; submit: number; res: number; loads?: number; pending?: number }): void {
    const now = performance.now();
    if (this.last === 0) {
      this.last = now;
      return;
    }
    const ms = now - this.last;
    this.last = now;
    if (ms > 1000) return; // was paused
    this.elapsed += ms;
    this.frameTimes.push(ms);
    const attached = (cpu.loads ?? 0) !== this.prevLoads;
    this.prevLoads = cpu.loads ?? 0;
    if (ms > this.hitchMs) {
      this.hitches++;
      if (attached || this.loadPrev) this.hitchLoad++;
    }
    if (ms > SLOW_FRAME_MS && (attached || this.loadPrev || (cpu.pending ?? 0) > 0)) this.slowDuringLoad++;
    // Spikes: tag what happened this frame or the one before (GPU work can land a frame late).
    let gc = false;
    if (this.heapAvailable) {
      const heap = (performance as unknown as { memory: { usedJSHeapSize: number } }).memory.usedJSHeapSize;
      gc = this.heapPrev > 0 && heap < this.heapPrev - GC_DROP_BYTES;
      if (this.heapPrev > 0 && heap !== this.heapPrev) this.heapChanges++;
      this.heapFrames++;
      this.heapPrev = heap;
    }
    if (ms > SPIKE_MS_LEGACY) this.spikes33++;
    if (ms > this.spikeMs) {
      const n = this.spikeN;
      const rz = this.resizedNow || this.resizedPrev;
      const ch = attached || this.loadPrev;
      n.all++;
      if (rz) n.resize++;
      if (ch) n.chunk++;
      if (gc) n.gc++;
      if (!rz && !ch && !gc) n.unknown++;
      if (this.spikes.length < SPIKE_LOG_MAX) {
        const tags: SpikeTag[] = [];
        if (rz) tags.push('resize');
        if (ch) tags.push('chunk');
        if (gc) tags.push('gc');
        if (!tags.length) tags.push('unknown');
        this.spikes.push({ t: round2(this.elapsed / 1000), ms: round2(ms), tags });
      }
    }
    for (const r of this.resizes) if (r.nextFrames.length < RESIZE_FOLLOW) r.nextFrames.push(round2(ms));
    this.resizedPrev = this.resizedNow;
    this.resizedNow = false;
    this.loadPrev = attached;
    this.winFrames++;
    this.winTime += ms;
    if (this.winTime >= 1000) {
      this.windows.push((this.winFrames * 1000) / this.winTime);
      this.winFrames = 0;
      this.winTime = 0;
    }
    this.instFrames++;
    this.instTime += ms;
    if (this.instTime >= 500) {
      this.instFps = (this.instFrames * 1000) / this.instTime;
      this.instFrames = 0;
      this.instTime = 0;
    }
    this.simSum += cpu.sim;
    this.animSum += cpu.anim;
    this.submitSum += cpu.submit;
    this.resSum += cpu.res;
    this.resMin = Math.min(this.resMin, cpu.res);
    this.drawSum += drawCalls;
    this.triSum += triangles;
    this.samples++;
  }

  get avgFps(): number {
    return this.elapsed > 0 ? (this.frameTimes.length * 1000) / this.elapsed : 0;
  }

  get minFps(): number {
    return this.windows.length ? Math.min(...this.windows) : this.instFps;
  }

  /** Numbers for the benchmark result (JSON). */
  summary(): MetricsSummary {
    const sorted = [...this.frameTimes].sort((a, b) => a - b);
    const pct = (q: number) => sorted[Math.min(sorted.length - 1, Math.floor(sorted.length * q))] ?? 0;
    const n = Math.max(1, this.samples);
    return {
      seconds: this.seconds,
      frames: this.frameTimes.length,
      avgFps: this.avgFps,
      minFps: this.minFps,
      low1Fps: sorted.length ? 1000 / Math.max(1e-3, pct(0.99)) : 0,
      avgTriangles: this.triSum / n,
      avgDrawCalls: this.drawSum / n,
      avgEnemiesInView: this.viewN ? this.viewSum / this.viewN : 0,
      maxEnemiesInView: this.viewMax,
      avgActiveEnemies: this.actN ? this.actSum / this.actN : 0,
      maxActiveEnemies: this.actMax,
      avgCorpses: this.corpseN ? this.corpseSum / this.corpseN : 0,
      maxCorpses: this.corpseMax,
      maxFrameMs: pct(1),
      medianFrameMs: pct(0.5),
      hitches: this.hitches,
      slowFramesDuringChunkLoad: this.slowDuringLoad,
      avgResolutionScale: this.resSum / n,
      spikeMs: this.spikeMs,
      spikes33: this.spikes33,
      resizeMsTotal: this.resizeMsTotal,
      heapChangeFrames: this.heapChanges,
      hitchMs: this.hitchMs,
      spikeCount: this.spikeN.all,
      spikesWithResize: this.spikeN.resize,
      spikesWithChunk: this.spikeN.chunk,
      spikesWithGc: this.spikeN.gc,
      spikesUnknown: this.spikeN.unknown,
      // Working only if the heap value actually moves (Chrome without precise memory info
      // reports a rounded, rarely refreshed number): at least 1 % of frames must see a change.
      gcDetection: this.heapAvailable && this.heapChanges >= Math.max(5, this.heapFrames * 0.01) ? 'heap-drop' : 'unavailable',
      clearedFrames: this.clearedFrames,
      resizeCount: this.resizes.length,
      maxAspectErrorPct: this.resizes.reduce((m, r) => Math.max(m, r.aspectErrorPct), 0),
    };
  }

  report(info: Record<string, string | number>, chunk: ChunkStats | null, cap30 = false): StressReport {
    const sorted = [...this.frameTimes].sort((a, b) => a - b);
    const pct = (q: number) => sorted[Math.min(sorted.length - 1, Math.floor(sorted.length * q))] ?? 0;
    const avg = this.avgFps;
    const min = this.minFps;
    const low1 = 1000 / Math.max(1e-3, pct(0.99));
    const pass = avg >= 45 && min >= 30;
    const f = (n: number, d = 1) => n.toFixed(d);
    const n = Math.max(1, this.samples);
    const sim = this.simSum / n, anim = this.animSum / n, submit = this.submitSum / n;
    const cpu = sim + anim + submit;
    const frameMs = this.elapsed / Math.max(1, this.frameTimes.length);
    // CPU work well below the frame interval: the rest is waiting for the GPU (or the 30 FPS cap).
    const gpu = cpu < frameMs * 0.65;
    const verdict = cap30 ? `${gpu ? 'GPU (olası)' : 'CPU'} – 30 FPS sınırı açık, kontrol için kapatıp tekrar ölç` : gpu ? 'GPU' : 'CPU';
    const lines = [
      'GOLEM ARCHITECT – STRES TESTİ',
      `Sonuç: ${pass ? 'GEÇTİ' : 'KALDI'} (ölçüt: ortalama ≥ 45, en düşük ≥ 30 FPS)`,
      '',
      `Süre: ${f(this.seconds, 0)} sn · Kare: ${this.frameTimes.length}`,
      `Ortalama FPS: ${f(avg)}`,
      `En düşük FPS (1 sn pencere): ${f(min)}`,
      `%1 düşük FPS: ${f(low1)}`,
      `Takılma (kare > ${f(this.hitchMs)} ms): ${this.hitches} (${f((this.hitches / Math.max(1, this.frameTimes.length)) * 100, 2)}%)`,
      `Takılmaların chunk yüklemeyle çakışanı: ${this.hitchLoad}/${this.hitches}`,
      `En uzun kare: ${f(pct(1), 1)} ms · medyan: ${f(pct(0.5), 1)} ms`,
      `Ortalama draw call: ${f(this.drawSum / Math.max(1, this.samples), 0)} · üçgen: ${f(this.triSum / Math.max(1, this.samples) / 1000, 0)}k`,
      `Kare süresi (ort): toplam ${f(frameMs)} ms = simülasyon ${f(sim)} + animasyon ${f(anim)} + render gönderimi ${f(submit)} (CPU ${f(cpu)}) + bekleme/GPU ${f(Math.max(0, frameMs - cpu))}`,
      `Darboğaz tahmini: ${verdict}`,
      `Çözünürlük çarpanı: ort ${f(this.resSum / n, 2)} · en düşük ${f(Number.isFinite(this.resMin) ? this.resMin : 0, 2)}`,
      chunk
        ? `Chunk: ${chunk.loads} yüklendi / ${chunk.unloads} kaldırıldı · worker ort ${f(chunk.workerMsTotal / Math.max(1, chunk.loads))} ms, en uzun ${f(chunk.workerMsMax)} ms (ana thread dışında)`
        : '',
      chunk
        ? `Chunk ana thread: ort ${f(chunk.attachMsTotal / Math.max(1, chunk.loads), 2)} ms, en uzun ${f(chunk.attachMsMax, 2)} ms, bir karede en çok ${f(chunk.frameMsMax, 2)} ms`
        : '',
      '',
      ...Object.entries(info).map(([k, v]) => `${k}: ${v}`),
    ];
    return { text: lines.filter((l, i, a) => l !== '' || a[i - 1] !== '').join('\n'), pass };
  }
}

/** Device / GPU description for the report. */
export function deviceInfo(canvas: HTMLCanvasElement, gl: WebGLRenderingContext | WebGL2RenderingContext): Record<string, string> {
  const dbg = gl.getExtension('WEBGL_debug_renderer_info');
  const gpu = dbg ? String(gl.getParameter(dbg.UNMASKED_RENDERER_WEBGL)) : String(gl.getParameter(gl.RENDERER));
  return {
    Cihaz: navigator.userAgent.replace(/^Mozilla\/5\.0 /, ''),
    GPU: gpu,
    Ekran: `${screen.width}×${screen.height} css · dpr ${window.devicePixelRatio}`,
    'Çizim çözünürlüğü': `${canvas.width}×${canvas.height}`,
    Tarih: new Date().toISOString().replace('T', ' ').slice(0, 16),
  };
}
