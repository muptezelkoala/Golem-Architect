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
