/**
 * Hit flash timer of one golem (pure, testable). Aşama 20 fix: the flash adds a red-pink emissive term;
 * while the run is paused (Muhtar dialog, windows) the renderer draws frames with dt = 0, so a flash that
 * started just before the pause was never decremented and the golem stayed pink. A frame with dt <= 0 now
 * clears the flash (a pause is not a hit), and `clear()` is used on revive/reset.
 */
export const FLASH_SEC = 0.12;
export const FLASH_STRENGTH = 0.6;

export class HitFlash {
  private t = 0;

  trigger(): void {
    this.t = FLASH_SEC;
  }

  clear(): void {
    this.t = 0;
  }

  /** Uniform value to draw this frame (0 = default colors), then advance the timer. */
  step(dt: number): number {
    if (!(dt > 0)) {
      this.t = 0;
      return 0;
    }
    const v = this.t > 0 ? FLASH_STRENGTH : 0;
    this.t = Math.max(0, this.t - dt);
    return v;
  }
}
