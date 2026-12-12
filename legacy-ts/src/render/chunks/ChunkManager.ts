import * as THREE from 'three';
import { models } from '../../assets/ModelLibrary';
import type { WorldLayout } from '../../world/layout';
import type { Terrain, TerrainDef } from '../../world/terrain';
import { terrainIndex } from '../../world/terrainMesh';
import type { BuiltChunk, WorkerIn } from './chunk.worker';

/**
 * Runtime chunk streaming (GDD "Teknik kararlar / Chunk ve performans"):
 *  - layouts are pre-baked at build time (tools/world/bake.ts),
 *  - geometry for a chunk is merged in a pool of 2-4 Web Workers and comes
 *    back as transferable ArrayBuffers,
 *  - finished chunks are attached on the main thread with a per-frame time
 *    budget (GPU upload happens on their first draw, so one frame never
 *    receives a burst of new meshes),
 *  - chunks that fall out of range are removed and their geometry disposed.
 */

// ------------------------------------------------------------------ worker pool

class WorkerPool {
  readonly size: number;
  private workers: Worker[] = [];
  private busy: boolean[] = [];
  private ready = false;
  private handlers = new Set<(r: BuiltChunk) => void>();

  constructor() {
    const hc = navigator.hardwareConcurrency || 4;
    this.size = Math.max(2, Math.min(4, hc - 1));
  }

  /** Lazily start the workers and give them the decor model geometry once. */
  init(terrain: TerrainDef): void {
    if (this.ready) return;
    this.ready = true;
    const payload = models.decorArrays();
    const disc = new THREE.CircleGeometry(1, 12).rotateX(-Math.PI / 2).toNonIndexed();
    const msg: WorkerIn = {
      type: 'init',
      models: payload,
      disc: {
        position: (disc.getAttribute('position').array as Float32Array).slice(),
        uv: (disc.getAttribute('uv').array as Float32Array).slice(),
      },
      terrain,
    };
    disc.dispose();
    for (let i = 0; i < this.size; i++) {
      const w = new Worker(new URL('./chunk.worker.ts', import.meta.url), { type: 'module' });
      w.onmessage = (ev: MessageEvent<BuiltChunk>) => {
        this.busy[i] = false;
        for (const h of this.handlers) h(ev.data);
      };
      w.postMessage(msg); // structured clone: each worker keeps its own copy
      this.workers.push(w);
      this.busy.push(false);
    }
  }

  onResult(h: (r: BuiltChunk) => void): () => void {
    this.handlers.add(h);
    return () => this.handlers.delete(h);
  }

  /** Index of an idle worker, or -1. */
  idle(): number {
    return this.busy.indexOf(false);
  }

  run(i: number, msg: WorkerIn, transfer: Transferable[]): void {
    this.busy[i] = true;
    this.workers[i].postMessage(msg, transfer);
  }
}

let pool: WorkerPool | null = null;
let jobSeq = 0;
function getPool(terrain: TerrainDef): WorkerPool {
  if (!pool) pool = new WorkerPool();
  pool.init(terrain);
  return pool;
}

// ------------------------------------------------------------------ layouts

const layoutCache = new Map<string, Promise<WorldLayout>>();
/** Fetch (once) a pre-baked world layout from public/world/. */
export function loadLayout(name: string, base = './world/'): Promise<WorldLayout> {
  let p = layoutCache.get(name);
  if (!p) {
    p = fetch(`${base}${name}.json`).then((r) => {
      if (!r.ok) throw new Error(`world layout ${name}: HTTP ${r.status}`);
      return r.json() as Promise<WorldLayout>;
    });
    layoutCache.set(name, p);
  }
  return p;
}

const sphere = (s: [number, number, number, number]) => new THREE.Sphere(new THREE.Vector3(s[0], s[1], s[2]), s[3]);

// ------------------------------------------------------------------ manager

export interface ChunkStats {
  loads: number;
  unloads: number;
  /** Worker time per chunk (off the main thread). */
  workerMsTotal: number;
  workerMsMax: number;
  /** Main-thread time to attach a chunk (geometry objects + scene). */
  attachMsTotal: number;
  attachMsMax: number;
  /** Largest main-thread chunk time spent in a single frame. */
  frameMsMax: number;
  pending: number;
  loaded: number;
  /** Per-chunk load timings, oldest first (at most CHUNK_LOG_MAX; measurement only). */
  log: ChunkLoadTiming[];
}

/** One chunk load: worker build, waiting, main-thread attach, and request -> attached in total (ms). */
export interface ChunkLoadTiming {
  key: string;
  /** performance.now() when the chunk was attached. */
  at: number;
  workerMs: number;
  attachMs: number;
  totalMs: number;
}

export const CHUNK_LOG_MAX = 400;

interface Loaded {
  meshes: THREE.Mesh[];
}

/** Terrain extends this far past the walkable half size (scenery margin). */
const GROUND_MARGIN = 32;

export class ChunkManager {
  readonly group = new THREE.Group();
  readonly stats: ChunkStats = { loads: 0, unloads: 0, workerMsTotal: 0, workerMsMax: 0, attachMsTotal: 0, attachMsMax: 0, frameMsMax: 0, pending: 0, loaded: 0, log: [] };
  /** Also print every chunk load to the console (benchmark / performance overlay). */
  static logToConsole = false;
  /** Measurement only: when each chunk was requested, and its worker time. */
  private readonly requestedAt = new Map<string, number>();
  private readonly workerMs = new Map<string, number>();
  /** Main-thread time budget per frame for attaching finished chunks (ms). */
  budgetMs = 2;
  private readonly pool: WorkerPool;
  private readonly indexArray: Uint16Array;
  /** Chunk index range that has terrain. */
  private readonly cMin: number;
  private readonly cMax: number;
  private readonly loaded = new Map<string, Loaded>();
  /** Keys queued or in a worker; value = job id. */
  private readonly inflight = new Map<string, number>();
  private queue: string[] = [];
  private ready: BuiltChunk[] = [];
  private wanted = new Set<string>();
  private readonly off: () => void;
  private lastCx = NaN;
  private lastCz = NaN;
  private disposed = false;

  constructor(
    private layout: WorldLayout,
    private readonly radius: number,
    private readonly density: number,
    terrain: Terrain,
    private readonly seed: number,
    private readonly segs: number,
    private readonly groundMaterial: THREE.Material,
    private readonly decorMaterial: THREE.Material,
    private readonly shadowMaterial: THREE.Material,
  ) {
    this.pool = getPool(terrain.def);
    this.indexArray = terrainIndex(segs);
    const ext = layout.halfSize + GROUND_MARGIN;
    this.cMin = Math.floor(-ext / layout.chunkSize);
    this.cMax = Math.floor(ext / layout.chunkSize);
    this.off = this.pool.onResult((r) => {
      if (this.disposed || this.inflight.get(r.key) !== r.job) return; // stale / other manager
      this.inflight.delete(r.key);
      this.stats.workerMsTotal += r.ms;
      this.stats.workerMsMax = Math.max(this.stats.workerMsMax, r.ms);
      this.workerMs.set(r.key, r.ms);
      if (this.wanted.has(r.key)) this.ready.push(r);
      this.pump();
    });
  }

  /** Finished chunks waiting for their main-thread attach (the next update() attaches some). */
  get readyCount(): number {
    return this.ready.length;
  }

  /** Call every frame with the player position. */
  update(px: number, pz: number): void {
    const cs = this.layout.chunkSize;
    const cx = Math.floor(px / cs);
    const cz = Math.floor(pz / cs);
    if (cx !== this.lastCx || cz !== this.lastCz) {
      this.lastCx = cx;
      this.lastCz = cz;
      this.retarget(cx, cz);
    }
    this.pump();
    this.attach(this.budgetMs);
    this.stats.pending = this.inflight.size + this.ready.length;
    this.stats.loaded = this.loaded.size;
  }

  /**
   * Village look change (Aşama 15, staged repair): new layout data for `keys`
   * only. Those chunks are rebuilt in the workers; a loaded one keeps its old
   * meshes until the new ones are attached (swap in one attach, no gap), at most
   * budgetMs of attach work per frame as for streaming. Jobs already running
   * with the old data are dropped (job id). Returns how many chunks rebuild.
   */
  refresh(layout: WorldLayout, keys: readonly string[]): number {
    this.layout = layout;
    let n = 0;
    for (const key of keys) {
      if (!this.wanted.has(key)) continue; // not in range: built from the new data when it streams in
      if (this.inflight.get(key) === -1) continue; // still queued: reads the new data
      this.ready = this.ready.filter((r) => r.key !== key);
      this.queue = this.queue.filter((k) => k !== key);
      this.queue.unshift(key);
      this.inflight.set(key, -1);
      n++;
    }
    this.pump();
    return n;
  }

  /** Load everything around a point right away (loading screen). */
  async prime(px: number, pz: number): Promise<void> {
    this.update(px, pz);
    while (this.inflight.size > 0 || this.ready.length > 0) {
      await new Promise((r) => setTimeout(r, 8));
      this.pump();
      this.attach(Infinity);
    }
    // Stats should describe streaming during play, not the loading screen.
    const s = this.stats;
    s.loads = s.unloads = 0;
    s.log.length = 0;
    s.workerMsTotal = s.workerMsMax = s.attachMsTotal = s.attachMsMax = s.frameMsMax = 0;
  }

  private retarget(cx: number, cz: number): void {
    const R = this.radius;
    const want = new Set<string>();
    const order: [string, number][] = [];
    for (let dz = -R; dz <= R; dz++)
      for (let dx = -R; dx <= R; dx++) {
        const kx = cx + dx, kz = cz + dz;
        if (kx < this.cMin || kx > this.cMax || kz < this.cMin || kz > this.cMax) continue; // outside the ground
        const key = `${kx},${kz}`;
        want.add(key);
        if (!this.loaded.has(key) && !this.inflight.has(key)) order.push([key, dx * dx + dz * dz]);
      }
    this.wanted = want;
    // Nearest first.
    order.sort((a, b) => a[1] - b[1]);
    this.queue = this.queue.filter((k) => want.has(k));
    for (const [k] of order) {
      this.queue.push(k);
      this.inflight.set(k, -1);
    }
    for (const k of [...this.inflight.keys()]) if (!want.has(k) && this.inflight.get(k) === -1) this.inflight.delete(k);
    this.ready = this.ready.filter((r) => want.has(r.key));
    // Unload with one chunk of hysteresis so walking along a border doesn't thrash.
    for (const [key, l] of this.loaded) {
      const [kx, kz] = key.split(',').map(Number);
      if (Math.max(Math.abs(kx - cx), Math.abs(kz - cz)) <= R + 1) continue;
      this.unload(key, l);
    }
  }

  /** Hand queued chunks to idle workers. */
  private pump(): void {
    while (this.queue.length) {
      const w = this.pool.idle();
      if (w < 0) return;
      const key = this.queue.shift()!;
      if (!this.wanted.has(key)) {
        this.inflight.delete(key);
        continue;
      }
      const job = ++jobSeq; // global: results of other managers never match
      this.inflight.set(key, job);
      this.requestedAt.set(key, performance.now());
      const list = this.layout.chunks[key];
      const instances = list ? new Float32Array(list) : null; // chunks without decor still get ground
      const [cx, cz] = key.split(',').map(Number);
      this.pool.run(
        w,
        { type: 'build', job, key, cx, cz, chunkSize: this.layout.chunkSize, segs: this.segs, seed: this.seed, models: this.layout.models, instances, density: this.density },
        instances ? [instances.buffer] : [],
      );
    }
  }

  /** Turn finished worker results into meshes, within a time budget. */
  private attach(budgetMs: number): void {
    const t0 = performance.now();
    let spent = 0;
    while (this.ready.length && (spent === 0 || performance.now() - t0 < budgetMs)) {
      const r = this.ready.shift()!;
      const ta = performance.now();
      const meshes: THREE.Mesh[] = [];
      {
        const gr = r.ground;
        const g = new THREE.BufferGeometry();
        g.setAttribute('position', new THREE.BufferAttribute(gr.position, 3));
        g.setAttribute('normal', new THREE.BufferAttribute(gr.normal, 3));
        g.setAttribute('color', new THREE.BufferAttribute(gr.color, 3));
        g.setAttribute('uv', new THREE.BufferAttribute(gr.uv, 2));
        g.setAttribute('aSurf', new THREE.BufferAttribute(gr.surf, 2));
        g.setIndex(new THREE.BufferAttribute(this.indexArray, 1)); // same data, own GL buffer (dispose-safe)
        g.boundingSphere = sphere(gr.sphere);
        const m = new THREE.Mesh(g, this.groundMaterial);
        m.receiveShadow = true;
        meshes.push(m);
      }
      if (r.decor) {
        const g = new THREE.BufferGeometry();
        g.setAttribute('position', new THREE.BufferAttribute(r.decor.position, 3));
        g.setAttribute('normal', new THREE.BufferAttribute(r.decor.normal, 3));
        g.setAttribute('color', new THREE.BufferAttribute(r.decor.color, 3));
        g.setAttribute('aWind', new THREE.BufferAttribute(r.decor.wind, 1));
        g.boundingSphere = sphere(r.decor.sphere);
        const m = new THREE.Mesh(g, this.decorMaterial);
        m.castShadow = true;
        m.receiveShadow = true;
        meshes.push(m);
      }
      if (r.shadow) {
        const g = new THREE.BufferGeometry();
        g.setAttribute('position', new THREE.BufferAttribute(r.shadow.position, 3));
        g.setAttribute('uv', new THREE.BufferAttribute(r.shadow.uv, 2));
        g.boundingSphere = sphere(r.shadow.sphere);
        const m = new THREE.Mesh(g, this.shadowMaterial);
        m.renderOrder = 1;
        meshes.push(m);
      }
      const old = this.loaded.get(r.key); // a refreshed chunk (village look): swap in the same frame
      if (old)
        for (const m of old.meshes) {
          this.group.remove(m);
          m.geometry.dispose();
        }
      for (const m of meshes) {
        m.name = 'chunk';
        m.matrixAutoUpdate = false; // geometry is already in world space
        this.group.add(m);
      }
      this.loaded.set(r.key, { meshes });
      const ms = performance.now() - ta;
      this.stats.loads++;
      this.stats.attachMsTotal += ms;
      this.stats.attachMsMax = Math.max(this.stats.attachMsMax, ms);
      spent += ms;
      this.logLoad(r.key, ms);
    }
    this.stats.frameMsMax = Math.max(this.stats.frameMsMax, spent);
  }

  /** Measurement only: record (and optionally print) one chunk's load timings. */
  private logLoad(key: string, attachMs: number): void {
    const now = performance.now();
    const t0 = this.requestedAt.get(key);
    const e: ChunkLoadTiming = { key, at: now, workerMs: this.workerMs.get(key) ?? 0, attachMs, totalMs: t0 === undefined ? attachMs : now - t0 };
    this.requestedAt.delete(key);
    this.workerMs.delete(key);
    const log = this.stats.log;
    log.push(e);
    if (log.length > CHUNK_LOG_MAX) log.splice(0, log.length - CHUNK_LOG_MAX);
    if (ChunkManager.logToConsole)
      console.info(`[chunk] ${key} worker ${e.workerMs.toFixed(1)} ms · attach ${attachMs.toFixed(2)} ms · toplam ${e.totalMs.toFixed(1)} ms`);
  }

  private unload(key: string, l: Loaded): void {
    for (const m of l.meshes) {
      this.group.remove(m);
      m.geometry.dispose(); // frees the GPU buffers too
    }
    this.loaded.delete(key);
    this.stats.unloads++;
  }

  dispose(): void {
    this.disposed = true;
    this.off();
    for (const [k, l] of this.loaded) this.unload(k, l);
    this.queue = [];
    this.ready = [];
    this.inflight.clear();
  }
}
