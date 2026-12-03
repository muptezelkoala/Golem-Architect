/**
 * Dynamic resolution: the canvas pixel ratio follows the frame rate.
 *  - Frame times are averaged over 0.5 s windows.
 *  - Two bad windows in a row (< 92 % of the target FPS) -> ratio -0.05 (at most every 1.5 s).
 *  - A long run of good windows (>= 98 %) -> ratio +0.05. The wait grows each time
 *    a raise had to be undone soon after (4 s -> 8 -> 16 -> 30 s), so it does not flicker
 *    around the limit; it relaxes again after a calm stretch.
 * Bounds: MIN_RATIO .. max (the quality profile's pixel ratio, capped by the device).
 */
export const MIN_RATIO = 0.6; // Realme 8: ratio 0.51 vs 0.70 gave the same FPS, so going lower only blurs
const STEP = 0.05;
const WINDOW = 0.5;
const DOWN_BELOW = 0.92;
const UP_ABOVE = 0.98;
const WARMUP_SEC = 3;

export class DynamicResolution {
  enabled = true;
  /** Current pixel ratio (the multiplier shown in the report). */
  ratio = 1;
  private max = 1;
  private winTime = 0;
  private winFrames = 0;
  private bad = 0;
  private good = 0;
  private sinceChange = 0;
  private upWait = 4;
  private raisedAt = -1;
  private clock = 0;
  private warm = 0;

  /** Quality / device limit changed: start again from the top. */
  setMax(max: number): void {
    this.max = Math.max(MIN_RATIO, max);
    this.ratio = this.max;
    this.reset();
  }

  setEnabled(on: boolean): void {
    this.enabled = on;
    this.ratio = this.max;
    this.reset();
  }

  /** New run / resume: forget the running windows (not the learned wait). */
  reset(): void {
    this.winTime = this.winFrames = this.bad = this.good = 0;
    this.sinceChange = 0;
    this.warm = 0;
  }

  /** Returns the new ratio when it changed, else null. */
  update(dt: number, targetFps: number): number | null {
    if (!this.enabled) return null;
    this.clock += dt;
    this.sinceChange += dt;
    this.warm += dt;
    this.winTime += dt;
    this.winFrames++;
    if (this.winTime < WINDOW) return null;
    const fps = this.winFrames / this.winTime;
    this.winTime = this.winFrames = 0;
    if (this.warm < WARMUP_SEC) return null; // shader / chunk start-up hitches say nothing
    if (fps < targetFps * DOWN_BELOW) {
      this.bad++;
      this.good = 0;
    } else if (fps >= targetFps * UP_ABOVE) {
      this.good++;
      this.bad = 0;
    } else {
      this.bad = this.good = 0;
    }
    let next = this.ratio;
    if (this.bad >= 2 && this.sinceChange >= 1.5 && this.ratio > MIN_RATIO + 1e-6) {
      next = Math.max(MIN_RATIO, this.ratio - STEP);
      // Dropping soon after a raise: that raise was too optimistic, wait longer next time.
      if (this.raisedAt >= 0 && this.clock - this.raisedAt < 10) this.upWait = Math.min(30, this.upWait * 2);
      this.bad = 0;
    } else if (this.good * WINDOW >= this.upWait && this.sinceChange >= this.upWait && this.ratio < this.max - 1e-6) {
      next = Math.min(this.max, this.ratio + STEP);
      this.raisedAt = this.clock;
      this.good = 0;
    } else if (this.good * WINDOW >= 20) {
      this.upWait = Math.max(4, this.upWait / 2); // calm stretch: relax the wait
      this.good = 0;
    }
    next = Math.round(next * 100) / 100;
    if (next === this.ratio) return null;
    this.ratio = next;
    this.sinceChange = 0;
    return next;
  }
}
