import type { ChunkLoadTiming, ChunkStats } from '../render/chunks/ChunkManager';
import type { Quality } from '../settings/Settings';
import { SLOW_FRAME_MS, STRESS, type MetricsSummary } from './StressTest';

/**
 * 60-second benchmark (measurement only): the stress-test bot route, world and
 * enemy count, at a chosen quality level. The result is shown as a table,
 * kept in localStorage and offered as a JSON download.
 */
export const BENCH = {
  /** `?bench=20` in the URL shortens it (quick checks). */
  durationSec: Number(new URLSearchParams(location.search).get('bench')) || 60,
  enemies: STRESS.enemies,
  /** localStorage key: the last HISTORY results, newest last. */
  storageKey: 'golem.bench',
  history: 20,
};

export const QUALITY_NAMES: Record<Quality, string> = { low: 'Düşük', medium: 'Orta', high: 'Yüksek' };

export interface BenchmarkResult {
  kind: 'golem-architect-benchmark';
  version: 1;
  date: string;
  build: string;
  device: {
    userAgent: string;
    screen: { width: number; height: number };
    devicePixelRatio: number;
    canvas: { width: number; height: number };
    gpu: string;
    cpuThreads: number;
  };
  settings: { quality: Quality; fps30: boolean; dynamicResolution: boolean };
  run: { durationSec: number; enemies: number; world: string; route: string };
  fps: { avg: number; min: number; low1: number };
  frameMs: { median: number; max: number };
  avgTriangles: number;
  avgDrawCalls: number;
  /** Frames longer than `slowFrameMs` while chunks were loading. */
  slowFramesDuringChunkLoad: number;
  slowFrameMs: number;
  hitches: number;
  avgResolutionScale: number;
  chunks: {
    loads: number;
    unloads: number;
    workerMsAvg: number;
    workerMsMax: number;
    attachMsAvg: number;
    attachMsMax: number;
    /** Every chunk loaded during the run: worker / attach / request -> attached (ms), `t` = seconds into the run. */
    perChunk: { key: string; t: number; workerMs: number; attachMs: number; totalMs: number }[];
  };
}

const r1 = (n: number) => Math.round(n * 10) / 10;
const r2 = (n: number) => Math.round(n * 100) / 100;

export function buildResult(a: {
  quality: Quality;
  fps30: boolean;
  dynRes: boolean;
  metrics: MetricsSummary;
  chunks: ChunkStats | null;
  /** performance.now() at the start of the measured run (chunk log entries before it are dropped). */
  startedAt: number;
  canvas: HTMLCanvasElement;
  gl: WebGLRenderingContext | WebGL2RenderingContext;
  build: string;
}): BenchmarkResult {
  const m = a.metrics;
  const c = a.chunks;
  const dbg = a.gl.getExtension('WEBGL_debug_renderer_info');
  const gpu = dbg ? String(a.gl.getParameter(dbg.UNMASKED_RENDERER_WEBGL)) : String(a.gl.getParameter(a.gl.RENDERER));
  const loads = Math.max(1, c?.loads ?? 0);
  const perChunk = (c?.log ?? [])
    .filter((e: ChunkLoadTiming) => e.at >= a.startedAt)
    .map((e) => ({ key: e.key, t: r2((e.at - a.startedAt) / 1000), workerMs: r2(e.workerMs), attachMs: r2(e.attachMs), totalMs: r2(e.totalMs) }));
  return {
    kind: 'golem-architect-benchmark',
    version: 1,
    date: new Date().toISOString(),
    build: a.build,
    device: {
      userAgent: navigator.userAgent,
      screen: { width: screen.width, height: screen.height },
      devicePixelRatio: window.devicePixelRatio,
      canvas: { width: a.canvas.width, height: a.canvas.height },
      gpu,
      cpuThreads: navigator.hardwareConcurrency || 0,
    },
    settings: { quality: a.quality, fps30: a.fps30, dynamicResolution: a.dynRes },
    run: { durationSec: r1(m.seconds), enemies: BENCH.enemies, world: 'meadow_stress', route: 'STRESS_ROUTE' },
    fps: { avg: r1(m.avgFps), min: r1(m.minFps), low1: r1(m.low1Fps) },
    frameMs: { median: r2(m.medianFrameMs), max: r1(m.maxFrameMs) },
    avgTriangles: Math.round(m.avgTriangles),
    avgDrawCalls: r1(m.avgDrawCalls),
    slowFramesDuringChunkLoad: m.slowFramesDuringChunkLoad,
    slowFrameMs: SLOW_FRAME_MS,
    hitches: m.hitches,
    avgResolutionScale: r2(m.avgResolutionScale),
    chunks: {
      loads: c?.loads ?? 0,
      unloads: c?.unloads ?? 0,
      workerMsAvg: r2((c?.workerMsTotal ?? 0) / loads),
      workerMsMax: r2(c?.workerMsMax ?? 0),
      attachMsAvg: r2((c?.attachMsTotal ?? 0) / loads),
      attachMsMax: r2(c?.attachMsMax ?? 0),
      perChunk,
    },
  };
}

/** Summary table (monospace text) shown on the result screen. */
export function resultTable(r: BenchmarkResult): string {
  const rows: [string, string][] = [
    ['Kalite', QUALITY_NAMES[r.settings.quality] + (r.settings.fps30 ? ' · 30 FPS sınırı' : '') + (r.settings.dynamicResolution ? ' · dinamik çöz.' : '')],
    ['Süre / düşman', `${r.run.durationSec} sn · ${r.run.enemies} düşman`],
    ['Ortalama FPS', String(r.fps.avg)],
    ['En düşük FPS (1 sn)', String(r.fps.min)],
    ['%1 düşük FPS', String(r.fps.low1)],
    ['Ortalama üçgen', `${(r.avgTriangles / 1000).toFixed(1)}k`],
    ['Ortalama draw call', String(r.avgDrawCalls)],
    ['En uzun kare', `${r.frameMs.max} ms (medyan ${r.frameMs.median} ms)`],
    [`Chunk yüklenirken > ${r.slowFrameMs} ms kare`, String(r.slowFramesDuringChunkLoad)],
    ['Chunk yükleme', `${r.chunks.loads} adet · worker ort ${r.chunks.workerMsAvg} / en çok ${r.chunks.workerMsMax} ms · ana thread ort ${r.chunks.attachMsAvg} / en çok ${r.chunks.attachMsMax} ms`],
    ['Ekran', `${r.device.screen.width}×${r.device.screen.height} · dpr ${r.device.devicePixelRatio} · çizim ${r.device.canvas.width}×${r.device.canvas.height}`],
    ['GPU', r.device.gpu],
    ['Cihaz', r.device.userAgent],
    ['Sürüm', r.build],
  ];
  const w = Math.max(...rows.map(([k]) => k.length));
  return rows.map(([k, v]) => `${k.padEnd(w)} │ ${v}`).join('\n');
}

/** Append to the localStorage history (newest last, at most BENCH.history). */
export function storeResult(r: BenchmarkResult): void {
  try {
    const prev = loadResults();
    prev.push(r);
    localStorage.setItem(BENCH.storageKey, JSON.stringify(prev.slice(-BENCH.history)));
  } catch {
    /* storage full / unavailable: the download and the copy still work */
  }
}

export function loadResults(): BenchmarkResult[] {
  try {
    const v = JSON.parse(localStorage.getItem(BENCH.storageKey) ?? '[]');
    return Array.isArray(v) ? v : [];
  } catch {
    return [];
  }
}

export const resultFileName = (r: BenchmarkResult): string =>
  `golem-benchmark-${r.settings.quality}-${r.date.slice(0, 19).replace(/[-:]/g, '').replace('T', '-')}.json`;

/** Offer the result as a .json file (browser download). */
export function downloadResult(r: BenchmarkResult): void {
  const blob = new Blob([JSON.stringify(r, null, 2)], { type: 'application/json' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = resultFileName(r);
  document.body.appendChild(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 2000);
}
