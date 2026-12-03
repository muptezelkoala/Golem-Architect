// Pure (no three.js / DOM) world layout generation. Runs at build time
// (tools/world/bake.ts) and writes per-chunk instance lists that the runtime
// chunk system turns into geometry inside Web Workers.
import { Rng } from '../sim/rng';

export const ZONES = { any: [5, 37], mid: [7, 26], outer: [16, 36], edge: [33, 39], outside: [41, 58] } as const;

export interface PondDef {
  x: number;
  z: number;
  radius: number;
  seed?: number;
}

export interface DecorDef {
  id: string;
  count: number;
  zone: keyof typeof ZONES;
  scale: [number, number];
  glow?: { color: string; size: number; y: number };
  /** Radius of the soft contact shadow under the object (0/absent = none). */
  shadow?: number;
  /** Place in groups (groves, flower patches) instead of evenly. */
  cluster?: { size: [number, number]; radius: number };
  /** Allowed inside clearings (grass, flowers in the village). */
  inClearings?: boolean;
}

export interface PlacementDef {
  id: string;
  x: number;
  z: number;
  rot?: number;
  scale?: number;
  shadow?: number;
  glow?: { color: string; size: number; y: number };
}

export interface LayoutTheme {
  decor: DecorDef[];
  placements?: PlacementDef[];
  water?: PondDef[];
  clearings?: { x: number; z: number; r: number }[];
}

/** Irregular, organic pond outline: radius as a function of angle. */
export function pondRadius(p: PondDef, a: number): number {
  const s = p.seed ?? 1;
  return p.radius * (1 + 0.14 * Math.sin(3 * a + s) + 0.08 * Math.sin(5 * a + s * 2.3) + 0.05 * Math.sin(7 * a + s * 0.7));
}

/** One placed object. Everything random is decided here, at bake time. */
export interface Instance {
  model: string;
  x: number;
  z: number;
  y: number;
  rotY: number;
  tiltX: number;
  tiltZ: number;
  scale: number;
  /** Per-instance tint: brightness and warm/cool shift. */
  bright: number;
  warm: number;
  /** Contact shadow radius (world units, 0 = none). */
  shadow: number;
  /** 0..1 importance: lower quality keeps only instances with rank < density. */
  rank: number;
}

export interface Glow {
  x: number;
  y: number;
  z: number;
  color: string;
  size: number;
}

/** Fields per instance in the packed chunk arrays (see packChunks). */
export const INSTANCE_STRIDE = 12;

export interface WorldLayout {
  version: 1;
  chunkSize: number;
  /** Walkable half size; the ground covers it plus a margin. */
  halfSize: number;
  models: string[];
  /** "cx,cz" -> packed instances (INSTANCE_STRIDE numbers each, model = index). */
  chunks: Record<string, number[]>;
  glows: Glow[];
  water: PondDef[];
  stats: { instances: number; chunks: number };
}

/**
 * Same placement rules the meadow used before chunking (zones, clustered
 * groves / flower patches, clearings, no scatter in water, pond dressing,
 * hand placements). `mul` multiplies scatter counts (stress test).
 */
export function generateLayout(theme: LayoutTheme, seed = 1337, mul = 1, uniformHalf = 0): { instances: Instance[]; glows: Glow[] } {
  const uniform = uniformHalf > 0;
  const rng = new Rng(seed);
  const out: Instance[] = [];
  const glows: Glow[] = [];
  const add = (model: string, t: { x: number; z: number; rot: number; scale: number; y?: number }, shadow?: number, rank?: number) => {
    out.push({
      model,
      x: t.x,
      z: t.z,
      y: t.y ?? 0,
      rotY: t.rot,
      tiltX: rng.range(-0.05, 0.05),
      tiltZ: rng.range(-0.05, 0.05),
      scale: t.scale,
      bright: rng.range(0.86, 1.08),
      warm: rng.range(-0.04, 0.08),
      shadow: shadow ? shadow * t.scale : 0,
      rank: rank ?? rng.next(),
    });
  };

  const water = theme.water ?? [];
  const clearings = [...(theme.clearings ?? []), ...water.map((w) => ({ x: w.x, z: w.z, r: w.radius * 1.45 }))];
  const clear = (x: number, z: number) => clearings.every((c) => Math.hypot(x - c.x, z - c.z) > c.r);
  const dry = (x: number, z: number) => water.every((w) => Math.hypot(x - w.x, z - w.z) > pondRadius(w, Math.atan2(z - w.z, x - w.x)) * 1.12);

  // Pond dressing: lilies on the water, stones and reeds/grass on the shore.
  for (const w of water) {
    const lilies = Math.round(w.radius * 1.4);
    for (let i = 0; i < lilies; i++) {
      const a = rng.range(0, Math.PI * 2);
      const r = pondRadius(w, a) * rng.range(0.25, 0.72);
      add(rng.next() < 0.6 ? 'k_lily_large' : 'k_lily_small', { x: w.x + Math.cos(a) * r, z: w.z + Math.sin(a) * r, rot: rng.range(0, 6.28), scale: rng.range(2.8, 3.8), y: 0.2 });
    }
    const shore = Math.round(w.radius * 3);
    for (let i = 0; i < shore; i++) {
      const a = rng.range(0, Math.PI * 2);
      const r = pondRadius(w, a) * rng.range(1.0, 1.22);
      const roll = rng.next();
      const id = roll < 0.3 ? 'k_stone_smallA' : roll < 0.45 ? 'k_stone_smallFlatA' : roll < 0.85 ? 'k_grass_large' : 'k_flower_purpleC';
      add(id, { x: w.x + Math.cos(a) * r, z: w.z + Math.sin(a) * r, rot: rng.range(0, 6.28), scale: rng.range(2.6, 3.6) });
    }
  }

  // Hand-placed objects always survive any quality level (rank 0).
  for (const pl of theme.placements ?? []) {
    add(pl.id, { x: pl.x, z: pl.z, rot: ((pl.rot ?? 0) * Math.PI) / 180, scale: pl.scale ?? 1 }, pl.shadow, 0);
    if (pl.glow) glows.push({ x: pl.x, y: pl.glow.y * (pl.scale ?? 1), z: pl.z, color: pl.glow.color, size: pl.glow.size * (pl.scale ?? 1) });
  }

  const inZone = (x: number, z: number, r0: number, r1: number) => {
    const cheb = Math.max(Math.abs(x), Math.abs(z));
    return cheb >= r0 && cheb <= r1;
  };
  const pickInZone = (r0: number, r1: number): [number, number] | null => {
    for (let tries = 0; tries < 30; tries++) {
      const x = rng.range(-r1, r1);
      const z = rng.range(-r1, r1);
      if (inZone(x, z, r0, r1)) return [x, z];
    }
    return null;
  };
  for (const d of theme.decor) {
    // uniform (stress test): every type spread over the whole map like the old
    // per-cell streamer (theme counts are per ~5000 u^2; forest-edge types x0.3).
    const w = uniform && (d.zone === 'outside' || d.zone === 'edge') ? 0.3 : 1;
    const side = 2 * (uniformHalf + 6);
    const n = Math.max(1, Math.round(d.count * mul * w * (uniform ? (side * side) / 5000 : 1)));
    const [r0, r1] = uniform ? [0, uniformHalf + 6] : ZONES[d.zone];
    const ok = (x: number, z: number) => inZone(x, z, r0, r1) && dry(x, z) && (d.inClearings || clear(x, z));
    const list: { x: number; z: number; rot: number; scale: number }[] = [];
    const push = (x: number, z: number) => list.push({ x, z, rot: rng.range(0, Math.PI * 2), scale: rng.range(d.scale[0], d.scale[1]) });
    if (d.cluster) {
      const [smin, smax] = d.cluster.size;
      let guard = 0;
      while (list.length < n && guard++ < n * 4) {
        const c = pickInZone(r0, r1);
        if (!c) break;
        const size = Math.round(rng.range(smin, smax));
        for (let k = 0; k < size && list.length < n; k++) {
          const a = rng.range(0, Math.PI * 2);
          const r = d.cluster.radius * Math.sqrt(rng.next()) * (0.4 + 0.6 * rng.next());
          const x = c[0] + Math.cos(a) * r;
          const z = c[1] + Math.sin(a) * r;
          if (ok(x, z)) push(x, z);
        }
      }
    } else {
      for (let i = 0; i < n; i++) {
        const c = pickInZone(r0, r1);
        if (c && ok(c[0], c[1])) push(c[0], c[1]);
      }
    }
    for (const t of list) {
      add(d.id, t, d.shadow);
      if (d.glow) glows.push({ x: t.x, y: d.glow.y * t.scale, z: t.z, color: d.glow.color, size: d.glow.size * t.scale });
    }
  }
  return { instances: out, glows };
}

const r3 = (v: number) => Math.round(v * 1000) / 1000;

/** Group instances by chunk and pack them into flat number arrays. */
export function packLayout(instances: Instance[], glows: Glow[], water: PondDef[], chunkSize: number, halfSize: number): WorldLayout {
  const models: string[] = [];
  const index = new Map<string, number>();
  const chunks: Record<string, number[]> = {};
  for (const it of instances) {
    let m = index.get(it.model);
    if (m === undefined) {
      m = models.length;
      models.push(it.model);
      index.set(it.model, m);
    }
    const key = `${Math.floor(it.x / chunkSize)},${Math.floor(it.z / chunkSize)}`;
    (chunks[key] ??= []).push(m, r3(it.x), r3(it.z), r3(it.y), r3(it.rotY), r3(it.tiltX), r3(it.tiltZ), r3(it.scale), r3(it.bright), r3(it.warm), r3(it.shadow), r3(it.rank));
  }
  return { version: 1, chunkSize, halfSize, models, chunks, glows, water, stats: { instances: instances.length, chunks: Object.keys(chunks).length } };
}
