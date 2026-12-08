/**
 * Village look change behind a black fade (5e, ordered in 5f). Pure timing on
 * real-time stamps (ms), no DOM: the game calls `frame(now)` once per rendered
 * frame and draws the returned black level; when `swap` is true it does the
 * decor switch in that frame.
 *
 * Order: fade out (screen reaches full black) -> one frame fully black in which
 * the swap runs (it may take 100+ ms) -> the fade-in clock starts at the first
 * frame AFTER the swap, so the long swap frame can't eat the fade-in.
 */
export interface FadeFrame {
  /** 0 = clear, 1 = black (eased). */
  black: number;
  /** Do the decor switch now (exactly once, at full black). */
  swap: boolean;
  /** Fade finished: this frame is clear and the fade can be dropped. */
  done: boolean;
}

export interface FadeReport {
  /** Duration of the swap frame's work (ms), as told by `swapped()`. */
  swapMs: number;
  /** Longest frame interval after the swap (fade-in, ms). */
  maxFrameMs: number;
  /** Real time from the first post-swap frame until clear (ms): the visible fade-in. */
  fadeInMs: number;
  /** Real time from start until full black (ms). */
  fadeOutMs: number;
}

const ease = (t: number) => t * t * (3 - 2 * t);

export class VillageFade {
  private start = -1;
  private blackAt = -1;
  private swapDone = false;
  private inStart = -1;
  private last = -1;
  private maxFrame = 0;
  private swapMs = 0;
  report: FadeReport | null = null;

  constructor(
    readonly outMs = 250,
    readonly inMs = 350,
  ) {}

  frame(now: number): FadeFrame {
    if (this.start < 0) this.start = now;
    if (this.swapDone && this.last >= 0) this.maxFrame = Math.max(this.maxFrame, now - this.last);
    this.last = now;
    if (!this.swapDone) {
      const k = Math.min(1, (now - this.start) / this.outMs);
      if (k < 1) return { black: ease(k), swap: false, done: false };
      // full black reached: swap in this frame (the frame is drawn black first)
      this.blackAt = now;
      return { black: 1, swap: true, done: false };
    }
    if (this.inStart < 0) {
      // first frame after the swap: the fade-in starts now, still fully black
      this.inStart = now;
      this.maxFrame = 0; // the swap frame itself is not part of the fade-in
      return { black: 1, swap: false, done: false };
    }
    const k = Math.min(1, (now - this.inStart) / this.inMs);
    const black = 1 - ease(k);
    if (k >= 1) {
      this.report = { swapMs: Math.round(this.swapMs), maxFrameMs: Math.round(this.maxFrame), fadeInMs: Math.round(now - this.inStart), fadeOutMs: Math.round(this.blackAt - this.start) };
      return { black: 0, swap: false, done: true };
    }
    return { black, swap: false, done: false };
  }

  /** The swap ran (took `ms`); the next frame starts the fade-in. */
  swapped(ms: number): void {
    this.swapDone = true;
    this.swapMs = ms;
  }
}
