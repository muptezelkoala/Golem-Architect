import { DT } from '../sim/constants';

/** Max ticks simulated per frame; avoids a "spiral of death" after a hitch. */
const MAX_STEPS = 5;

/**
 * Fixed-timestep loop: the simulation advances in exact DT steps, rendering
 * happens once per animation frame with an interpolation factor.
 */
export class GameLoop {
  private acc = 0;
  private last = 0;
  private raf = 0;
  private running = false;
  /** Render at most 30 frames per second (simulation still runs at its fixed rate). */
  cap30 = false;
  private nextFrame = 0;

  constructor(
    private readonly tick: () => void,
    private readonly frame: (alpha: number, dt: number) => void,
  ) {}

  get isRunning(): boolean {
    return this.running;
  }

  start(): void {
    if (this.running) return;
    this.running = true;
    this.nextFrame = 0;
    this.acc = 0;
    this.last = performance.now();
    this.raf = requestAnimationFrame(this.loop);
  }

  stop(): void {
    this.running = false;
    cancelAnimationFrame(this.raf);
  }

  private loop = (now: number): void => {
    if (!this.running) return;
    // 30 FPS cap with deadline pacing: frames are scheduled on a fixed 33.3 ms
    // timeline. A refresh is used if it lands within half a 60 Hz frame of the
    // deadline, so timestamp jitter never pushes a frame to the next vsync
    // (which produced 50 ms frames). If we fell far behind, re-anchor.
    if (this.cap30) {
      const period = 1000 / 30;
      if (this.nextFrame === 0 || now - this.nextFrame > period * 2) this.nextFrame = now;
      if (now < this.nextFrame - 8) {
        this.raf = requestAnimationFrame(this.loop);
        return;
      }
      this.nextFrame += period;
    } else {
      this.nextFrame = 0;
    }
    let dt = (now - this.last) / 1000;
    this.last = now;
    if (dt > 0.25) dt = 0.25;
    this.acc += dt;
    let steps = 0;
    while (this.acc >= DT && steps < MAX_STEPS) {
      this.tick();
      this.acc -= DT;
      steps++;
    }
    if (steps === MAX_STEPS) this.acc = 0;
    this.frame(this.acc / DT, dt);
    this.raf = requestAnimationFrame(this.loop);
  };
}
