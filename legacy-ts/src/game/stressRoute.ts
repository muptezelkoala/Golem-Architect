// Pure data (no DOM): the stress-test bot's patrol over the terrain.

/** Stress world half size (sim clamp and baked layout `meadow_stress`). */
export const STRESS_HALF = 100;

/**
 * Patrol loop over the 2b terrain (all inside |x|,|z| <= 100, all on dry
 * ground): village -> north road -> wooden bridge over the brook -> back ->
 * east road -> cross-country over the hills -> south road -> west road ->
 * home. Hills, roads, the bank and the bridge are all in view, and the golem
 * keeps crossing into unloaded chunks.
 */
export const STRESS_ROUTE: [number, number][] = [
  // north road, on the road centre line (so the bridge is entered along its axis, never through a rail)
  [17, -17], [13, -24], [12, -28], [13.9, -35.8], [17, -44], [20.9, -52.4], [22, -56.5], [21.2, -60.5], [18.8, -64.2], [16, -68.1],
  [14.1, -72.5], [14.3, -76.5], [18, -84.6], [21.7, -93.2],
  [18, -84.6], [14.3, -76.5], [14.1, -72.5], [16, -68.1], [18.8, -64.2], [21.2, -60.5], [22, -56.5], [20.9, -52.4], [17, -44],
  [13.9, -35.8], [12, -28], [13, -24], [17, -17],
  [28, -17.3], [40, -20], [56, -11], [74, -18], [92, -8], [81.3, 18.7], [56, 46], [32, 56], [7.9, 52.1], [-8, 32], [-10, 12], [0, 0],
  [-14, -3], [-30, 6], [-52, -4], [-74, 8], [-60, 34], [-34, 41], [-12, 22], [0, 0],
];

/**
 * Waypoint follower with stuck handling (pure; used by the stress bot and its
 * test). Not advancing for ~0.33 s -> steer around (detour, alternating sides);
 * still stuck -> head for an intermediate target on the line between the
 * previous and the next waypoint (back onto the route); after a few failures
 * give the waypoint up.
 */
export class RouteFollower {
  wp = 0;
  /** Waypoints skipped because they could not be reached. */
  skipped = 0;
  private detour = 0;
  private sign = 1;
  private t = 0;
  private lx = 0;
  private lz = 0;
  private stuckFor = 0;
  private mid: [number, number] | null = null;
  private midTicks = 0;
  /** Progress watchdog: wobbling in a tree cluster resets the stall check, so also watch the distance to the waypoint. */
  private best = Infinity;
  private noProgress = 0;

  constructor(private readonly route: [number, number][], private readonly speed: number, private readonly tickRate: number) {}

  private next(): void {
    this.wp = (this.wp + 1) % this.route.length;
    this.mid = null;
    this.stuckFor = 0;
    this.best = Infinity;
    this.noProgress = 0;
  }

  /** Unit move direction for a player at (px, pz). */
  step(px: number, pz: number, out: [number, number]): void {
    const r = this.route;
    let [tx, tz] = r[this.wp];
    const dist = Math.hypot(tx - px, tz - pz);
    if (dist < 2.5) {
      this.next();
      [tx, tz] = r[this.wp];
    } else if (dist < this.best - 0.5) {
      this.best = dist;
      this.noProgress = 0;
    } else if (++this.noProgress >= this.tickRate * 6) {
      // 6 s without getting 0.5 u closer: give the waypoint up.
      this.skipped++;
      this.next();
      [tx, tz] = r[this.wp];
    }
    if (this.mid) {
      if (--this.midTicks <= 0 || Math.hypot(this.mid[0] - px, this.mid[1] - pz) < 1.5) this.mid = null;
      else [tx, tz] = this.mid;
    }
    const dx = tx - px, dz = tz - pz, d = Math.hypot(dx, dz) || 1;
    let mx = dx / d, mz = dz / d;
    if (this.detour > 0) {
      this.detour--;
      const a = this.sign * 1.2;
      [mx, mz] = [mx * Math.cos(a) - mz * Math.sin(a), mx * Math.sin(a) + mz * Math.cos(a)];
      this.lx = px;
      this.lz = pz;
      this.t = 0;
    } else if (++this.t >= 10) {
      const stuck = Math.hypot(px - this.lx, pz - this.lz) < this.speed * (10 / this.tickRate) * 0.3;
      if (stuck) {
        this.stuckFor++;
        if (this.stuckFor === 2) {
          // Intermediate target: the point 4 u ahead on the previous -> next waypoint line.
          const prev = r[(this.wp + r.length - 1) % r.length], next = r[this.wp];
          const sx = next[0] - prev[0], sz = next[1] - prev[1], sl2 = sx * sx + sz * sz || 1;
          const u = Math.min(1, Math.max(0, ((px - prev[0]) * sx + (pz - prev[1]) * sz) / sl2 + 4 / Math.sqrt(sl2)));
          this.mid = [prev[0] + sx * u, prev[1] + sz * u];
          this.midTicks = this.tickRate * 3;
        } else {
          this.detour = 36;
          this.sign = -this.sign;
        }
        // Unreachable waypoint (inside a tree / water): give up on it after a few tries.
        if (this.stuckFor >= 5) {
          this.skipped++;
          this.next();
        }
      } else this.stuckFor = 0;
      this.lx = px;
      this.lz = pz;
      this.t = 0;
    }
    out[0] = mx;
    out[1] = mz;
  }
}
