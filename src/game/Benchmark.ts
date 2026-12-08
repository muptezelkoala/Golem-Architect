import type { ChunkLoadTiming, ChunkStats } from '../render/chunks/ChunkManager';
import type { Quality } from '../settings/Settings';
import { SLOW_FRAME_MS, STRESS, type MetricsSummary, type ResizeEvent, type Spike } from './StressTest';

/**
 * Benchmark (measurement only): the stress-test bot route, world and enemy
 * count, at a chosen quality level, repeated N times. The series is shown as
 * a table (each run + median), kept in localStorage and offered as a JSON download.
 */
export const BENCH = {
  /** `?bench=20` in the URL shortens each run (quick checks). */
  durationSec: Number(new URLSearchParams(location.search).get('bench')) || 60,
  enemies: STRESS.enemies,
  /** localStorage key: the last HISTORY series, newest last. */
  storageKey: 'golem.bench',
  history: 20,
};

export const QUALITY_NAMES: Record<Quality, string> = { low: 'Düşük', medium: 'Orta', high: 'Yüksek' };

/** Benchmark options from Settings: repetitions and the dynamic-resolution override. */
export interface BenchOptions {
  repeats: number;
  /** 'setting' = use Settings > Dinamik çözünürlük. */
  dynRes: 'setting' | 'on' | 'off';
}

export interface BenchmarkRun {
  date: string;
  /** Effective settings of this run (overrides applied). */
  settings: { quality: Quality; fps30: boolean; dynamicResolution: boolean };
  /**
   * css = game area (#app, the visible browser area), canvas = drawing buffer.
   * aspectErrorPct: canvas vs game area (rounding only). screenAspectErrorPct: game area vs
   * the physical screen: non-zero when the browser UI (address bar) is visible, i.e. not fullscreen.
   */
  viewport: { css: [number, number]; canvas: [number, number]; aspectErrorPct: number; screen: [number, number]; screenAspectErrorPct: number; fullscreen: boolean };
  run: { durationSec: number; enemies: number; world: string; route: string };
  fps: { avg: number; min: number; low1: number };
  frameMs: { median: number; max: number };
  avgTriangles: number;
  avgDrawCalls: number;
  /** Frames longer than `thresholds.slowFrameMs` while chunks were loading. */
  slowFramesDuringChunkLoad: number;
  hitches: number;
  avgResolutionScale: number;
  thresholds: { hitchMs: number; hitchDefinition: string; spikeMs: number; spikeDefinition: string; slowFrameMs: number; gcDetection: string };
  spikeSummary: { count: number; withResize: number; withChunk: number; withGc: number; unknown: number };
  /** Frames shown after a resize had cleared the drawn canvas (shows as a black flash). */
  clearedFrames: number;
  resizeSummary: { count: number; maxCallMs: number; maxAspectErrorPct: number };
  resizeEvents: ResizeEvent[];
  spikes: Spike[];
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

/** Median over the runs of the main numbers. */
export interface BenchMedian {
  fpsAvg: number;
  fpsMin: number;
  fpsLow1: number;
  hitches: number;
  spikes: number;
  spikesWithResize: number;
  spikesWithChunk: number;
  spikesUnknown: number;
  maxFrameMs: number;
  avgTriangles: number;
  avgDrawCalls: number;
  slowFramesDuringChunkLoad: number;
  clearedFrames: number;
  resizes: number;
}

export interface BenchmarkSeries {
  kind: 'golem-architect-benchmark';
  version: 2;
  date: string;
  build: string;
  device: {
    userAgent: string;
    screen: { width: number; height: number };
    devicePixelRatio: number;
    gpu: string;
    cpuThreads: number;
  };
  quality: Quality;
  repeats: number;
  dynamicResolutionOverride: BenchOptions['dynRes'];
  median: BenchMedian;
  runs: BenchmarkRun[];
}

const r1 = (n: number) => Math.round(n * 10) / 10;
const r2 = (n: number) => Math.round(n * 100) / 100;

export function buildRun(a: {
  quality: Quality;
  fps30: boolean;
  dynRes: boolean;
  metrics: MetricsSummary;
  resizes: ResizeEvent[];
  spikes: Spike[];
  chunks: ChunkStats | null;
  /** performance.now() at the start of the measured run (chunk log entries before it are dropped). */
  startedAt: number;
  canvas: HTMLCanvasElement;
  css: [number, number];
  fullscreen: boolean;
}): BenchmarkRun {
  const m = a.metrics;
  const c = a.chunks;
  const loads = Math.max(1, c?.loads ?? 0);
  const perChunk = (c?.log ?? [])
    .filter((e: ChunkLoadTiming) => e.at >= a.startedAt)
    .map((e) => ({ key: e.key, t: r2((e.at - a.startedAt) / 1000), workerMs: r2(e.workerMs), attachMs: r2(e.attachMs), totalMs: r2(e.totalMs) }));
  const cw = a.canvas.width, ch = a.canvas.height;
  const err = (w: number, h: number, rw: number, rh: number) => (w > 0 && h > 0 && rw > 0 && rh > 0 ? Math.abs(w / h - rw / rh) / (rw / rh) : 0);
  // screen.width/height follow the orientation in current browsers; take the landscape pair to be safe.
  const sw = Math.max(screen.width, screen.height), sh = Math.min(screen.width, screen.height);
  return {
    date: new Date().toISOString(),
    settings: { quality: a.quality, fps30: a.fps30, dynamicResolution: a.dynRes },
    viewport: {
      css: a.css,
      canvas: [cw, ch],
      aspectErrorPct: r2(err(cw, ch, a.css[0], a.css[1]) * 100),
      screen: [sw, sh],
      screenAspectErrorPct: r2(err(a.css[0], a.css[1], sw, sh) * 100),
      fullscreen: a.fullscreen,
    },
    run: { durationSec: r1(m.seconds), enemies: BENCH.enemies, world: 'meadow_stress', route: 'STRESS_ROUTE' },
    fps: { avg: r1(m.avgFps), min: r1(m.minFps), low1: r1(m.low1Fps) },
    frameMs: { median: r2(m.medianFrameMs), max: r1(m.maxFrameMs) },
    avgTriangles: Math.round(m.avgTriangles),
    avgDrawCalls: r1(m.avgDrawCalls),
    slowFramesDuringChunkLoad: m.slowFramesDuringChunkLoad,
    hitches: m.hitches,
    avgResolutionScale: r2(m.avgResolutionScale),
    thresholds: {
      hitchMs: r2(m.hitchMs),
      hitchDefinition: `frame interval > ${r2(m.hitchMs)} ms (below 30 FPS + 1.5 ms slack; with the 30 FPS cap 1.5 × 33.3 ms)`,
      spikeMs: m.spikeMs,
      spikeDefinition: `frame interval > ${m.spikeMs} ms; tags: resize = canvas resized this or the previous frame, chunk = chunk attached this or the previous frame, gc = JS heap dropped > 512 KB since the previous frame, unknown = none of these`,
      slowFrameMs: SLOW_FRAME_MS,
      gcDetection: m.gcDetection,
    },
    spikeSummary: { count: m.spikeCount, withResize: m.spikesWithResize, withChunk: m.spikesWithChunk, withGc: m.spikesWithGc, unknown: m.spikesUnknown },
    clearedFrames: m.clearedFrames,
    resizeSummary: { count: m.resizeCount, maxCallMs: r2(a.resizes.reduce((x, e) => Math.max(x, e.callMs), 0)), maxAspectErrorPct: m.maxAspectErrorPct },
    resizeEvents: a.resizes,
    spikes: a.spikes,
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

const median = (xs: number[]): number => {
  if (!xs.length) return 0;
  const s = [...xs].sort((a, b) => a - b);
  const m = s.length >> 1;
  return s.length % 2 ? s[m] : (s[m - 1] + s[m]) / 2;
};

export function buildSeries(a: {
  quality: Quality;
  opts: BenchOptions;
  runs: BenchmarkRun[];
  gl: WebGLRenderingContext | WebGL2RenderingContext;
  build: string;
}): BenchmarkSeries {
  const dbg = a.gl.getExtension('WEBGL_debug_renderer_info');
  const gpu = dbg ? String(a.gl.getParameter(dbg.UNMASKED_RENDERER_WEBGL)) : String(a.gl.getParameter(a.gl.RENDERER));
  const med = (f: (r: BenchmarkRun) => number) => r1(median(a.runs.map(f)));
  return {
    kind: 'golem-architect-benchmark',
    version: 2,
    date: new Date().toISOString(),
    build: a.build,
    device: {
      userAgent: navigator.userAgent,
      screen: { width: screen.width, height: screen.height },
      devicePixelRatio: window.devicePixelRatio,
      gpu,
      cpuThreads: navigator.hardwareConcurrency || 0,
    },
    quality: a.quality,
    repeats: a.runs.length,
    dynamicResolutionOverride: a.opts.dynRes,
    median: {
      fpsAvg: med((r) => r.fps.avg),
      fpsMin: med((r) => r.fps.min),
      fpsLow1: med((r) => r.fps.low1),
      hitches: med((r) => r.hitches),
      spikes: med((r) => r.spikeSummary.count),
      spikesWithResize: med((r) => r.spikeSummary.withResize),
      spikesWithChunk: med((r) => r.spikeSummary.withChunk),
      spikesUnknown: med((r) => r.spikeSummary.unknown),
      maxFrameMs: med((r) => r.frameMs.max),
      avgTriangles: Math.round(median(a.runs.map((r) => r.avgTriangles))),
      avgDrawCalls: med((r) => r.avgDrawCalls),
      slowFramesDuringChunkLoad: med((r) => r.slowFramesDuringChunkLoad),
      clearedFrames: med((r) => r.clearedFrames),
      resizes: med((r) => r.resizeSummary.count),
    },
    runs: a.runs,
  };
}

/** Summary table (monospace text): one column per run + the median. */
export function resultTable(s: BenchmarkSeries): string {
  const runs = s.runs;
  const dyn = runs[0]?.settings.dynamicResolution;
  const head = [
    `Kalite: ${QUALITY_NAMES[s.quality]} · dinamik çözünürlük ${dyn ? 'açık' : 'kapalı'}${s.dynamicResolutionOverride === 'setting' ? ' (ayar)' : ' (geçersiz kılındı)'}${runs[0]?.settings.fps30 ? ' · 30 FPS sınırı' : ''}`,
    `${runs.length} koşu × ${runs[0]?.run.durationSec ?? 0} sn · ${BENCH.enemies} düşman · hitch > ${runs[0]?.thresholds.hitchMs} ms · spike > ${runs[0]?.thresholds.spikeMs} ms · GC tespiti: ${runs[0]?.thresholds.gcDetection === 'heap-drop' ? 'heap düşüşü' : 'yok'}`,
    '',
  ];
  const rows: [string, (r: BenchmarkRun) => string, string][] = [
    ['Ortalama FPS', (r) => String(r.fps.avg), String(s.median.fpsAvg)],
    ['En düşük FPS (1 sn)', (r) => String(r.fps.min), String(s.median.fpsMin)],
    ['%1 düşük FPS', (r) => String(r.fps.low1), String(s.median.fpsLow1)],
    ['Hitch', (r) => String(r.hitches), String(s.median.hitches)],
    ['Spike', (r) => String(r.spikeSummary.count), String(s.median.spikes)],
    ['  resize ile', (r) => String(r.spikeSummary.withResize), String(s.median.spikesWithResize)],
    ['  chunk ile', (r) => String(r.spikeSummary.withChunk), String(s.median.spikesWithChunk)],
    ['  bilinmeyen', (r) => String(r.spikeSummary.unknown), String(s.median.spikesUnknown)],
    ['En uzun kare (ms)', (r) => String(r.frameMs.max), String(s.median.maxFrameMs)],
    ['Resize sayısı', (r) => String(r.resizeSummary.count), String(s.median.resizes)],
    ['Temizlenmiş kare', (r) => String(r.clearedFrames), String(s.median.clearedFrames)],
    ['Chunk yüklerken > 50 ms', (r) => String(r.slowFramesDuringChunkLoad), String(s.median.slowFramesDuringChunkLoad)],
    ['Ort. üçgen (k)', (r) => (r.avgTriangles / 1000).toFixed(0), (s.median.avgTriangles / 1000).toFixed(0)],
    ['Ort. draw call', (r) => String(r.avgDrawCalls), String(s.median.avgDrawCalls)],
    ['Ort. ölçek', (r) => String(r.avgResolutionScale), ''],
    ['Canvas', (r) => `${r.viewport.canvas[0]}×${r.viewport.canvas[1]}`, ''],
    ['Tam ekran', (r) => (r.viewport.fullscreen ? 'evet' : 'HAYIR'), ''],
  ];
  const cols = [...runs.map((_, i) => `#${i + 1}`), 'Medyan'];
  const w0 = Math.max(...rows.map(([k]) => k.length));
  const cells = rows.map(([, f, m]) => [...runs.map(f), m]);
  const cw = cols.map((c, j) => Math.max(c.length, ...cells.map((row) => row[j].length)));
  const line = (k: string, vals: string[]) => `${k.padEnd(w0)} │ ${vals.map((v, j) => v.padStart(cw[j])).join('  ')}`;
  const v = runs[0]?.viewport;
  return [
    ...head,
    line('', cols),
    ...rows.map(([k], i) => line(k, cells[i])),
    '',
    `Ekran ${s.device.screen.width}×${s.device.screen.height} · dpr ${s.device.devicePixelRatio} · oyun alanı ${v?.css[0]}×${v?.css[1]} css · canvas/alan oran farkı %${v?.aspectErrorPct} · alan/ekran oran farkı %${v?.screenAspectErrorPct}`,
    ...(runs.some((r) => !r.viewport.fullscreen && r.viewport.screenAspectErrorPct > 1)
      ? ['UYARI: bazı koşular tam ekran değildi (tarayıcı çubuğu görünür): oyun alanı ekrandan küçük, sonuçlar tam ekran koşularla karşılaştırılamaz.']
      : []),
    `GPU ${s.device.gpu}`,
    `Cihaz ${s.device.userAgent}`,
    `Sürüm ${s.build}`,
  ].join('\n');
}

/** Append to the localStorage history (newest last, at most BENCH.history). */
export function storeResult(r: BenchmarkSeries): void {
  try {
    const prev = loadResults();
    prev.push(r);
    // Large series (spike / chunk lists): drop the oldest until it fits.
    for (let keep = BENCH.history; keep > 0; keep--) {
      try {
        localStorage.setItem(BENCH.storageKey, JSON.stringify(prev.slice(-keep)));
        return;
      } catch {
        /* quota: keep fewer */
      }
    }
  } catch {
    /* storage unavailable: the download and the copy still work */
  }
}

export function loadResults(): BenchmarkSeries[] {
  try {
    const v = JSON.parse(localStorage.getItem(BENCH.storageKey) ?? '[]');
    return Array.isArray(v) ? v : [];
  } catch {
    return [];
  }
}

export const resultFileName = (r: BenchmarkSeries): string =>
  `golem-benchmark-${r.quality}-${r.runs[0]?.settings.dynamicResolution ? 'dyn' : 'fixed'}-x${r.repeats}-${r.date.slice(0, 19).replace(/[-:]/g, '').replace('T', '-')}.json`;

/** Offer the result as a .json file (browser download). */
export function downloadResult(r: BenchmarkSeries): void {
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
