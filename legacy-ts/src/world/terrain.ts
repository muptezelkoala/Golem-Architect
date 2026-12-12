// Pure terrain model (no three.js / DOM). One source of truth for the ground
// height: the simulation (entity y), the bake (decor y), the chunk workers
// (terrain meshes) and the renderer (water, bridge) all read it, so what you
// see is exactly what the golem walks on.
//
// Shape: low soft hills and hollows (value noise), flattened around the
// village / spawn / pond, winding dirt roads, a river that runs down to the
// pond, and a wooden bridge where a road crosses the river.
import { noise2, smoothstep } from './noise';

export interface PondDef {
  x: number;
  z: number;
  radius: number;
  seed?: number;
  /** Water surface height. */
  level?: number;
}

export type GateKind = 'tree' | 'rocks' | 'logs';

export interface RoadDef {
  id: string;
  /** Full width of the dirt strip. */
  width: number;
  /** Control points (Catmull-Rom through them). */
  points: [number, number][];
  /** Closed-region marker at the far end (blocked road). */
  gate?: GateKind;
}

export interface RiverDef {
  id: string;
  /** Full width of the water. */
  width: number;
  points: [number, number][];
  /** Water surface height at the source / at the mouth. */
  levelStart: number;
  levelEnd: number;
}

export interface TerrainDef {
  seed: number;
  /** Noise octaves: amplitude and wavelength (world units). */
  hills: { amp: number; wavelength: number }[];
  /** Areas hills are flattened around (village, spawn). */
  flats: { x: number; z: number; r: number }[];
  ponds: PondDef[];
  roads: RoadDef[];
  rivers: RiverDef[];
  /** Bridges are found where a road crosses a river. */
  bridges: { road: string; river: string }[];
}

/** Irregular, organic pond outline: radius as a function of angle. */
export function pondRadius(p: PondDef, a: number): number {
  const s = p.seed ?? 1;
  return p.radius * (1 + 0.14 * Math.sin(3 * a + s) + 0.08 * Math.sin(5 * a + s * 2.3) + 0.05 * Math.sin(7 * a + s * 0.7));
}
export const pondLevel = (p: PondDef): number => p.level ?? -0.2;

export interface Sample {
  /** Ground height. */
  h: number;
  /** Dirt road amount 0..1. */
  path: number;
  /** Muddy bank / shore amount 0..1. */
  wet: number;
}

export interface Bridge {
  x: number;
  z: number;
  /** Unit direction along the road. */
  dx: number;
  dz: number;
  halfLen: number;
  halfWid: number;
  deckY: number;
  roadId: string;
}

/** Sampled centre line: points every ~1.5 u plus the arc length at each. */
export interface Polyline {
  id: string;
  /** Half of the full width. */
  halfW: number;
  xs: Float32Array;
  zs: Float32Array;
  /** Arc length at each point. */
  s: Float32Array;
  length: number;
  def: RoadDef | RiverDef;
}

const SPACING = 1.5;
const CELL = 16;
const REACH = 14; // largest influence distance of any feature
const BANK_BLEND = 9;

function catmull(points: [number, number][]): { xs: number[]; zs: number[] } {
  const xs: number[] = [];
  const zs: number[] = [];
  const P = (i: number) => points[Math.max(0, Math.min(points.length - 1, i))];
  for (let i = 0; i < points.length - 1; i++) {
    const p0 = P(i - 1), p1 = P(i), p2 = P(i + 1), p3 = P(i + 2);
    const chord = Math.sqrt((p2[0] - p1[0]) ** 2 + (p2[1] - p1[1]) ** 2);
    const n = Math.max(2, Math.ceil(chord / SPACING));
    for (let k = 0; k < n; k++) {
      const t = k / n;
      const t2 = t * t, t3 = t2 * t;
      const f = (a: number, b: number, c: number, d: number) => 0.5 * (2 * b + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (-a + 3 * b - 3 * c + d) * t3);
      xs.push(f(p0[0], p1[0], p2[0], p3[0]));
      zs.push(f(p0[1], p1[1], p2[1], p3[1]));
    }
  }
  const last = points[points.length - 1];
  xs.push(last[0]);
  zs.push(last[1]);
  return { xs, zs };
}

function makePolyline(def: RoadDef | RiverDef): Polyline {
  const { xs, zs } = catmull(def.points);
  const s = new Float32Array(xs.length);
  for (let i = 1; i < xs.length; i++) s[i] = s[i - 1] + Math.sqrt((xs[i] - xs[i - 1]) ** 2 + (zs[i] - zs[i - 1]) ** 2);
  return { id: def.id, halfW: def.width / 2, xs: Float32Array.from(xs), zs: Float32Array.from(zs), s, length: s[s.length - 1], def };
}

interface Nearest {
  /** Index into the polyline list, -1 = none within reach. */
  poly: number;
  d: number;
  /** Arc length of the nearest point. */
  s: number;
}

/** Spatial index over the segments of several polylines. */
class SegmentIndex {
  private readonly cells = new Map<number, number[]>();
  private readonly seg: { poly: number; i: number }[] = [];

  constructor(private readonly lines: Polyline[]) {
    lines.forEach((pl, poly) => {
      for (let i = 0; i < pl.xs.length - 1; i++) {
        const id = this.seg.length;
        this.seg.push({ poly, i });
        const x0 = Math.min(pl.xs[i], pl.xs[i + 1]) - REACH, x1 = Math.max(pl.xs[i], pl.xs[i + 1]) + REACH;
        const z0 = Math.min(pl.zs[i], pl.zs[i + 1]) - REACH, z1 = Math.max(pl.zs[i], pl.zs[i + 1]) + REACH;
        for (let cx = Math.floor(x0 / CELL); cx <= Math.floor(x1 / CELL); cx++)
          for (let cz = Math.floor(z0 / CELL); cz <= Math.floor(z1 / CELL); cz++) {
            const k = cx * 4096 + cz;
            let l = this.cells.get(k);
            if (!l) this.cells.set(k, (l = []));
            l.push(id);
          }
      }
    });
  }

  nearest(x: number, z: number, out: Nearest): Nearest {
    out.poly = -1;
    out.d = Infinity;
    out.s = 0;
    const list = this.cells.get(Math.floor(x / CELL) * 4096 + Math.floor(z / CELL));
    if (!list) return out;
    let best = Infinity;
    for (const id of list) {
      const { poly, i } = this.seg[id];
      const pl = this.lines[poly];
      const ax = pl.xs[i], az = pl.zs[i];
      const bx = pl.xs[i + 1] - ax, bz = pl.zs[i + 1] - az;
      const l2 = bx * bx + bz * bz;
      let t = l2 > 0 ? ((x - ax) * bx + (z - az) * bz) / l2 : 0;
      t = t < 0 ? 0 : t > 1 ? 1 : t;
      const px = ax + bx * t - x, pz = az + bz * t - z;
      const d2 = px * px + pz * pz;
      if (d2 < best) {
        best = d2;
        out.poly = poly;
        out.s = pl.s[i] + (pl.s[i + 1] - pl.s[i]) * t;
      }
    }
    out.d = Math.sqrt(best);
    return out;
  }
}

export class Terrain {
  readonly roads: Polyline[];
  readonly rivers: Polyline[];
  readonly bridges: Bridge[] = [];
  private readonly roadIdx: SegmentIndex;
  private readonly riverIdx: SegmentIndex;
  private readonly nr: Nearest = { poly: -1, d: 0, s: 0 };
  private readonly nv: Nearest = { poly: -1, d: 0, s: 0 };
  private readonly scratch: Sample = { h: 0, path: 0, wet: 0 };

  constructor(readonly def: TerrainDef) {
    this.roads = def.roads.map(makePolyline);
    this.rivers = def.rivers.map(makePolyline);
    this.roadIdx = new SegmentIndex(this.roads);
    this.riverIdx = new SegmentIndex(this.rivers);
    for (const b of def.bridges) this.findBridge(b.road, b.river);
  }

  /** Water surface height of a river at an arc length. */
  riverLevel(river: Polyline, s: number): number {
    const d = river.def as RiverDef;
    return d.levelStart + (d.levelEnd - d.levelStart) * (s / river.length);
  }

  private findBridge(roadId: string, riverId: string): void {
    const road = this.roads.find((r) => r.id === roadId);
    const river = this.rivers.find((r) => r.id === riverId);
    if (!road || !river) return;
    for (let i = 0; i < road.xs.length - 1; i++)
      for (let j = 0; j < river.xs.length - 1; j++) {
        const ax = road.xs[i], az = road.zs[i], bx = road.xs[i + 1] - ax, bz = road.zs[i + 1] - az;
        const cx = river.xs[j], cz = river.zs[j], dx = river.xs[j + 1] - cx, dz = river.zs[j + 1] - cz;
        const den = bx * dz - bz * dx;
        if (Math.abs(den) < 1e-9) continue;
        const t = ((cx - ax) * dz - (cz - az) * dx) / den;
        const u = ((cx - ax) * bz - (cz - az) * bx) / den;
        if (t < 0 || t >= 1 || u < 0 || u >= 1) continue;
        const len = Math.sqrt(bx * bx + bz * bz);
        const s = river.s[j] + (river.s[j + 1] - river.s[j]) * u;
        this.bridges.push({
          x: ax + bx * t,
          z: az + bz * t,
          dx: bx / len,
          dz: bz / len,
          halfLen: river.halfW * 1.25 + 1.8,
          halfWid: road.halfW + 0.15,
          deckY: this.riverLevel(river, s) + 0.34,
          roadId,
        });
        return;
      }
  }

  private hill(x: number, z: number): number {
    let h = 0;
    const hills = this.def.hills;
    for (let i = 0; i < hills.length; i++) {
      const k = 1 / hills[i].wavelength;
      h += hills[i].amp * (noise2(x * k + i * 17.3, z * k - i * 9.1, this.def.seed + i) * 2 - 1);
    }
    return h;
  }

  /** Height + surface type at a point. `out` is overwritten and returned. */
  sample(x: number, z: number, out: Sample = this.scratch): Sample {
    const def = this.def;
    // --- hills, calmed down around the village, spawn, pond and roads
    let calm = 1;
    for (const f of def.flats) {
      const d = Math.sqrt((x - f.x) ** 2 + (z - f.z) ** 2);
      calm *= 1 - 0.9 * (1 - smoothstep(f.r * 0.35, f.r * 1.6, d));
    }
    const pondT: number[] = [];
    for (const p of def.ponds) {
      const dx = x - p.x, dz = z - p.z;
      const d = Math.sqrt(dx * dx + dz * dz);
      const t = d / pondRadius(p, Math.atan2(dz, dx));
      pondT.push(t);
      calm *= 1 - 0.97 * (1 - smoothstep(1.2, 2.7, t));
    }
    const nr = this.roadIdx.nearest(x, z, this.nr);
    const road = nr.poly >= 0 ? this.roads[nr.poly] : null;
    if (road) calm *= 1 - 0.5 * (1 - smoothstep(road.halfW, road.halfW + 5, nr.d));
    let h = this.hill(x, z) * calm;
    let path = 0;
    let wet = 0;

    // --- river valley: banks ease toward the water level, channel is carved
    const nv = this.riverIdx.nearest(x, z, this.nv);
    let riverD = Infinity;
    let riverHalf = 0;
    if (nv.poly >= 0) {
      const river = this.rivers[nv.poly];
      const w = river.halfW;
      riverD = nv.d;
      riverHalf = w;
      const wl = this.riverLevel(river, nv.s);
      const rb = 1 - smoothstep(w * 1.2, w * 1.2 + BANK_BLEND, nv.d);
      h += (wl + 0.18 - h) * rb;
      h -= 0.62 * (1 - smoothstep(w * 0.5, w * 1.25, nv.d));
      wet = 1 - smoothstep(w * 1.0, w * 2.0, nv.d);
    }

    // --- ponds: carved basin + muddy rim
    for (let i = 0; i < def.ponds.length; i++) {
      const t = pondT[i];
      h -= 0.95 * (1 - smoothstep(0.5, 1.12, t));
      wet = Math.max(wet, 1 - smoothstep(0.95, 1.5, t));
    }

    // --- dirt road (not under the water)
    if (road) {
      path = 1 - smoothstep(road.halfW * 0.72, road.halfW * 1.2, nr.d);
      if (riverD < Infinity) path *= smoothstep(riverHalf * 1.3, riverHalf * 1.9, riverD);
    }

    // --- bridge deck
    for (const b of this.bridges) {
      const rx = x - b.x, rz = z - b.z;
      const u = Math.abs(rx * b.dx + rz * b.dz);
      const v = Math.abs(-rx * b.dz + rz * b.dx);
      if (u > b.halfLen + 1.6 || v > b.halfWid + 0.5) continue;
      const k = (1 - smoothstep(b.halfLen, b.halfLen + 1.6, u)) * (1 - smoothstep(b.halfWid, b.halfWid + 0.5, v));
      if (k > 0) h += (b.deckY - h) * k;
    }

    out.h = h;
    out.path = path;
    out.wet = wet;
    return out;
  }

  heightAt(x: number, z: number): number {
    return this.sample(x, z, this.scratch).h;
  }

  /**
   * Render only: how far the ground mesh is sunk under a bridge deck. The sim
   * walks on the deck height, but a ground surface at exactly plank level
   * z-fights with the planks (green patches) and hides the water below.
   */
  deckDip(x: number, z: number): number {
    let dip = 0;
    for (const b of this.bridges) {
      const rx = x - b.x, rz = z - b.z;
      const u = Math.abs(rx * b.dx + rz * b.dz);
      const v = Math.abs(-rx * b.dz + rz * b.dx);
      if (u > b.halfLen + 1.6 || v > b.halfWid + 0.5) continue;
      const k = (1 - smoothstep(b.halfLen - 0.4, b.halfLen + 1.0, u)) * (1 - smoothstep(b.halfWid - 0.2, b.halfWid + 0.5, v));
      if (k > dip) dip = k;
    }
    return dip * 0.55;
  }

  /** Distance to the nearest road centre line (Infinity when far) and that road's half width. */
  roadDistance(x: number, z: number): { d: number; halfW: number } {
    const nr = this.roadIdx.nearest(x, z, this.nr);
    return nr.poly < 0 ? { d: Infinity, halfW: 0 } : { d: nr.d, halfW: this.roads[nr.poly].halfW };
  }

  /** Water surface height at a point, or -Infinity when it is dry land. */
  waterSurfaceAt(x: number, z: number): number {
    for (const p of this.def.ponds) {
      const dx = x - p.x, dz = z - p.z;
      if (Math.sqrt(dx * dx + dz * dz) < pondRadius(p, Math.atan2(dz, dx)) * 1.02) return pondLevel(p);
    }
    const nv = this.riverIdx.nearest(x, z, this.nv);
    if (nv.poly >= 0 && nv.d < this.rivers[nv.poly].halfW * 1.0) return this.riverLevel(this.rivers[nv.poly], nv.s) - 0.04;
    return -Infinity;
  }

  /** True where the water is deeper than `depth` (wading / swimming). */
  isWater(x: number, z: number, depth = 0.05): boolean {
    const w = this.waterSurfaceAt(x, z);
    if (w === -Infinity) return false;
    // Standing on a bridge is not "in the water".
    const h = this.heightAt(x, z);
    return w - h > depth;
  }

  /** Distance to open water edge (<=0 inside); used to keep scatter off the water. */
  nearWater(x: number, z: number, margin: number): boolean {
    for (const p of this.def.ponds) {
      const dx = x - p.x, dz = z - p.z;
      if (Math.sqrt(dx * dx + dz * dz) < pondRadius(p, Math.atan2(dz, dx)) * 1.12 + margin) return true;
    }
    const nv = this.riverIdx.nearest(x, z, this.nv);
    return nv.poly >= 0 && nv.d < this.rivers[nv.poly].halfW * 1.15 + margin;
  }
}
