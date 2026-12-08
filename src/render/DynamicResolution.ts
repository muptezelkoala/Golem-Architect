/**
 * Dynamic resolution: the canvas pixel ratio follows the frame rate, in a few
 * discrete steps (each change reallocates the drawing buffer: 13–30 ms on the
 * main thread on Tab S10 FE, so changes must be rare).
 *  - Steps: LEVELS × max (the quality profile's pixel ratio, capped by the device),
 *    never below MIN_RATIO; duplicates removed. One step at a time.
 *  - Frame times are averaged over 0.5 s windows.
 *  - Two bad windows in a row (< 92 % of the target FPS) -> one step down.
 *  - A long run of good windows (>= 98 %) -> one step up. The wait grows each time
 *    a raise had to be undone soon after (4 s -> 8 -> 16 -> 30 s), so it does not flicker
 *    around the limit; it relaxes again after a calm stretch. The 92 / 98 % gap is the hysteresis.
 *  - At least COOLDOWN_SEC between any two changes.
 * The renderer applies a change at the start of a frame, before drawing, and not on a
 * frame that attaches streamed chunks (see GameRenderer.render).
 */
export const MIN_RATIO = 0.6; // Realme 8: ratio 0.51 vs 0.70 gave the same FPS, so going lower only blurs
export const LEVELS = [1, 0.85, 0.7, 0.55] as const;
export const COOLDOWN_SEC = 2.5;
const WINDOW = 0.5;
const DOWN_BELOW = 0.92;
const UP_ABOVE = 0.98;
const WARMUP_SEC = 3;

export class DynamicResolution {
  enabled = true;
  /** Dev test hook (`?drtest=N`): change the ratio every N s whatever the FPS (measures resize cost / black frames). */
  forceEverySec = import.meta.env?.DEV ? Number(new URLSearchParams(globalThis.location?.search ?? '').get('drtest')) || 0 : 0;
  private forceT = 0;
  /** Current pixel ratio (the multiplier shown in the report). */
  ratio = 1;
  /** Allowed ratios, highest first. */
  levels: number[] = [1];
  private lvl = 0;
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
    const lv: number[] = [];
    for (const f of LEVELS) {
      const r = Math.max(MIN_RATIO, Math.round(this.max * f * 100) / 100);
      if (!lv.includes(r)) lv.push(r);
    }
    this.levels = lv;
    this.top();
    this.reset();
  }

  setEnabled(on: boolean): void {
    this.enabled = on;
    this.top();
    this.reset();
  }

  /** Index into `levels` (0 = full). */
  level(): number {
    return this.lvl;
  }

  private top(): void {
    this.lvl = 0;
    this.ratio = this.levels[0];
  }

  /** New run / resume: forget the running windows (not the learned wait). */
  reset(): void {
    this.winTime = this.winFrames = this.bad = this.good = 0;
    this.sinceChange = 0;
    this.warm = 0;
  }

  private forced(dt: number): number | null {
    this.forceT += dt;
    if (this.forceT < this.forceEverySec) return null;
    this.forceT = 0;
    this.lvl = this.lvl > 0 ? 0 : Math.min(1, this.levels.length - 1);
    this.ratio = this.levels[this.lvl];
    return this.ratio;
  }

  /** Returns the new ratio when it changed, else null. */
  update(dt: number, targetFps: number): number | null {
    if (!this.enabled) return null;
    if (this.forceEverySec > 0) return this.forced(dt);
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
    if (this.sinceChange < COOLDOWN_SEC) return null;
    let next = this.lvl;
    if (this.bad >= 2 && this.lvl < this.levels.length - 1) {
      next = this.lvl + 1;
      // Dropping soon after a raise: that raise was too optimistic, wait longer next time.
      if (this.raisedAt >= 0 && this.clock - this.raisedAt < 10) this.upWait = Math.min(30, this.upWait * 2);
      this.bad = 0;
    } else if (this.good * WINDOW >= this.upWait && this.sinceChange >= this.upWait && this.lvl > 0) {
      next = this.lvl - 1;
      this.raisedAt = this.clock;
      this.good = 0;
    } else if (this.good * WINDOW >= 20) {
      this.upWait = Math.max(4, this.upWait / 2); // calm stretch: relax the wait
      this.good = 0;
    }
    if (next === this.lvl) return null;
    this.lvl = next;
    this.ratio = this.levels[next];
    this.sinceChange = 0;
    return this.ratio;
  }
}
