/**
 * Rolling frame-time statistics for the performance overlay (Settings > FPS göstergesi).
 * Measurement only: fixed-size buffers, no per-frame allocation.
 */
export class PerfMonitor {
  /** Last `size` frame intervals (ms). */
  private readonly ring: Float32Array;
  private readonly sorted: Float32Array;
  private count = 0;
  private head = 0;
  private last = 0;

  constructor(readonly size = 600) {
    this.ring = new Float32Array(size);
    this.sorted = new Float32Array(size);
  }

  /** Forget the previous timestamp (pause, tab switch): the gap is not a frame. */
  resetClock(): void {
    this.last = 0;
  }

  /** Call once per rendered frame. */
  frame(now = performance.now()): void {
    if (this.last === 0) {
      this.last = now;
      return;
    }
    const ms = now - this.last;
    this.last = now;
    if (ms > 1000) return; // was paused / in the background
    this.ring[this.head] = ms;
    this.head = (this.head + 1) % this.size;
    if (this.count < this.size) this.count++;
  }

  /**
   * Window statistics: average FPS (frames / time), 1% low FPS (FPS of the
   * 99th percentile frame time), average and longest frame (ms).
   */
  stats(out: PerfWindow = { avgFps: 0, low1Fps: 0, avgMs: 0, maxMs: 0, frames: 0 }): PerfWindow {
    const n = this.count;
    out.frames = n;
    if (n === 0) {
      out.avgFps = out.low1Fps = out.avgMs = out.maxMs = 0;
      return out;
    }
    let sum = 0;
    let max = 0;
    for (let i = 0; i < n; i++) {
      const v = this.ring[i];
      sum += v;
      if (v > max) max = v;
      this.sorted[i] = v;
    }
    const s = this.sorted.subarray(0, n);
    s.sort();
    const p99 = s[Math.min(n - 1, Math.floor(n * 0.99))];
    out.avgMs = sum / n;
    out.avgFps = (n * 1000) / sum;
    out.low1Fps = 1000 / Math.max(1e-3, p99);
    out.maxMs = max;
    return out;
  }
}

export interface PerfWindow {
  avgFps: number;
  low1Fps: number;
  avgMs: number;
  maxMs: number;
  frames: number;
}
