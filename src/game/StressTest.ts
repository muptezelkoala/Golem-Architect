import type { Command } from '../sim/commands';
import { TICK_RATE } from '../sim/constants';
import type { EntityId } from '../sim/entity';
import type { World } from '../sim/World';
import { STRESS_HALF, STRESS_ROUTE } from './stressRoute';
import type { ChunkStats } from '../render/chunks/ChunkManager';

/** Temporary (2a decision gate): worst-case scene driver + frame metrics. */
export const STRESS = {
  /** 2 minutes; `?stress=20` in the URL shortens it (for quick checks). */
  durationSec: Number(new URLSearchParams(location.search).get('stress')) || 120,
  enemies: 32,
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
  private wp = 0;
  /** Obstacle detour (trees on cross-country legs): same idea as enemy steering. */
  private nav = { x: 0, z: 0, t: 0, detour: 0, sign: 1, stuckFor: 0 };

  constructor(private readonly playerId: EntityId) {}

  tick(world: World, emit: (c: Command) => void): void {
    this.t += 1 / TICK_RATE;
    const p = world.get(this.playerId);
    if (!p) return;
    p.hp = p.maxHp;
    p.deadTicks = 0;
    p.moveSpeed = STRESS.runSpeed;

    // Path: waypoint loop over the terrain.
    let [tx, tz] = STRESS_ROUTE[this.wp];
    if (Math.hypot(tx - p.pos.x, tz - p.pos.z) < 2.5) {
      this.wp = (this.wp + 1) % STRESS_ROUTE.length;
      [tx, tz] = STRESS_ROUTE[this.wp];
    }
    const dx = tx - p.pos.x;
    const dz = tz - p.pos.z;
    const d = Math.hypot(dx, dz) || 1;
    let mx = dx / d, mz = dz / d;
    const nv = this.nav;
    if (nv.detour > 0) {
      nv.detour--;
      const a = nv.sign * 1.2;
      [mx, mz] = [mx * Math.cos(a) - mz * Math.sin(a), mx * Math.sin(a) + mz * Math.cos(a)];
      nv.x = p.pos.x;
      nv.z = p.pos.z;
      nv.t = 0;
    } else if (++nv.t >= 10) {
      const stuck = Math.hypot(p.pos.x - nv.x, p.pos.z - nv.z) < STRESS.runSpeed * (10 / TICK_RATE) * 0.3;
      if (stuck) {
        nv.detour = 36;
        nv.sign = -nv.sign;
        // Unreachable waypoint (inside a tree / water): give up on it after a few tries.
        if (++nv.stuckFor >= 4) {
          nv.stuckFor = 0;
          this.wp = (this.wp + 1) % STRESS_ROUTE.length;
        }
      } else nv.stuckFor = 0;
      nv.x = p.pos.x;
      nv.z = p.pos.z;
      nv.t = 0;
    }
    emit({ type: 'MoveDir', entityId: p.id, x: mx, z: mz });
    emit({ type: 'Attack', entityId: p.id, targetId: 0 });
    if (p.skills[0]?.cooldownTicks === 0) emit({ type: 'UseSkill', entityId: p.id, slot: 0 });

    // Keep the pack around the golem.
    let alive = 0;
    for (const e of world.entities.values()) {
      if (e.kind !== 'enemy' || e.deadTicks > 0) continue;
      const far = Math.hypot(e.pos.x - p.pos.x, e.pos.z - p.pos.z);
      if (far > 17) {
        world.despawn(e.id);
        continue;
      }
      alive++;
    }
    const lim = world.halfSize - 2;
    const heading = Math.atan2(dz, dx);
    for (let i = alive; i < STRESS.enemies; i++) {
      // Mostly ahead of the golem, at the edge of the view.
      const a = heading + (world.rng.next() - 0.5) * Math.PI * 1.6;
      const r = 6 + world.rng.next() * 6;
      const x = Math.max(-lim, Math.min(lim, p.pos.x + Math.cos(a) * r));
      const z = Math.max(-lim, Math.min(lim, p.pos.z + Math.sin(a) * r));
      const e = world.spawnEnemy(ENEMY_MIX[this.spawnIdx++ % ENEMY_MIX.length], x, z);
      e.spawnTicks = Math.min(e.spawnTicks, 12);
    }
  }
}

export interface StressReport {
  text: string;
  pass: boolean;
}

/** Frame-time statistics, measured with performance.now (real frame intervals). */
export class StressMetrics {
  private frameTimes: number[] = [];
  constructor(private readonly hitchMs: number = STRESS.hitchMs) {}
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

  get seconds(): number {
    return this.elapsed / 1000;
  }

  /** Forget the previous timestamp (after a pause / tab switch). */
  resetClock(): void {
    this.last = 0;
  }

  /** Per-frame CPU split (ms): simulation ticks, animation / scene update, draw submission. `res` = pixel ratio. */
  frame(drawCalls: number, triangles: number, cpu: { sim: number; anim: number; submit: number; res: number; loads?: number }): void {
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
