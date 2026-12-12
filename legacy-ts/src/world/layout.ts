// Pure (no three.js / DOM) world layout generation. Runs at build time
// (tools/world/bake.ts) and writes per-chunk instance lists that the runtime
// chunk system turns into geometry inside Web Workers.
import { Rng } from '../sim/rng';
import type { StaticColliders } from './colliders';
import { pondLevel, pondRadius, type PondDef, type Terrain } from './terrain';

export { pondRadius };
export type { PondDef };

/** Zone rings (Chebyshev distance from the origin) for a world of half size `h`. */
export type ZoneName = 'any' | 'mid' | 'outer' | 'edge' | 'outside';
export const zonesFor = (h: number): Record<ZoneName, [number, number]> => ({
  any: [4, h - 3],
  mid: [10, h * 0.7],
  outer: [16, h - 4],
  edge: [h - 12, h - 1],
  outside: [h + 1, h + 18],
});
/** The 80x80 meadow these decor counts were tuned for (zone ring areas = density reference). */
const OLD_ZONES: Record<ZoneName, [number, number]> = { any: [5, 37], mid: [7, 26], outer: [16, 36], edge: [33, 39], outside: [41, 58] };
const ringArea = ([r0, r1]: [number, number]) => (2 * r1) ** 2 - (2 * r0) ** 2;

export interface DecorDef {
  id: string;
  count: number;
  zone: ZoneName;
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

/** Aşama 20: share of generated decor kept (themes.json decorKeep): trees (id has _tree_) and everything else on the ground. */
export interface DecorKeep {
  tree: number;
  ground: number;
}
/** Even thinning: keep item i when floor((i+1)·keep) > floor(i·keep). Deterministic, consumes no rng. */
export const keepIndex = (i: number, keep: number): boolean => Math.floor((i + 1) * keep + 1e-9) > Math.floor(i * keep + 1e-9);
export const isTreeId = (id: string): boolean => id.includes('_tree_');

export interface LayoutTheme {
  decor: DecorDef[];
  decorKeep?: DecorKeep;
  placements?: PlacementDef[];
  clearings?: { x: number; z: number; r: number }[];
}

/** Village look (2d): every village item is baked in both states; the save picks one. */
export type VillageState = 'clean' | 'ruined';
export const VILLAGE_STATES: readonly VillageState[] = ['clean', 'ruined'];

/** One village object (src/data/village.json). x/z relative to the village center. */
export interface VillageItem {
  model: string;
  x: number;
  z: number;
  /** Degrees, or "center": the model's front (+z) faces the village center. */
  rot?: number | 'center';
  scale?: number;
  shadow?: number;
  glow?: { color: string; size: number; y: number };
  /** Model when ruined (default: ruinOf[model], else the same model); null = gone when ruined. */
  ruin?: string | null;
  /** Exists in one state only. */
  only?: VillageState;
}
export interface VillageLayoutDef {
  ruinOf: Record<string, string>;
  items: VillageItem[];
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
  /** Village items only (Aşama 15): index in village.json items (staged repair). */
  item?: number;
}

export interface Glow {
  x: number;
  y: number;
  z: number;
  color: string;
  size: number;
  /** Village glows (Aşama 15): the village.json item it belongs to. */
  item?: number;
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
  /** Static collision (read by the simulation, see src/sim/collision.ts). */
  colliders: StaticColliders;
  /** Village looks (2d): per-state decor, glows and colliders added on top (see applyVillageState). */
  states?: Record<VillageState, VillageLayer>;
  stats: { instances: number; chunks: number };
}

/** One village look's extra layer. items / itemColliders (Aşama 15): per packed instance its village.json item, per item its colliders. */
export interface VillageLayer {
  chunks: Record<string, number[]>;
  glows: Glow[];
  colliders: StaticColliders;
  items?: Record<string, number[]>;
  itemColliders?: StaticColliders[];
}

/**
 * Staged repair (Aşama 15): base + per village item either its clean look
 * (repaired(item)) or its ruined look. Chunks without village instances are
 * shared with the base layout (same arrays), so a chunk only needs a rebuild
 * when its list changed (see villageChunkKeys).
 */
export function villageMix(layout: WorldLayout, repaired: (item: number) => boolean): WorldLayout {
  const st = layout.states;
  if (!st || !st.clean.items || !st.ruined.items || !st.clean.itemColliders || !st.ruined.itemColliders) return applyVillageState(layout, [...Array(64).keys()].every(repaired) ? 'clean' : 'ruined');
  const chunks: Record<string, number[]> = { ...layout.chunks };
  const circles = [...layout.colliders.circles], boxes = [...layout.colliders.boxes];
  const glows = [...layout.glows];
  for (const s of VILLAGE_STATES) {
    const want = s === 'clean';
    const L = st[s];
    for (const [k, list] of Object.entries(L.chunks)) {
      const items = L.items![k];
      const out: number[] = [];
      for (let i = 0; i < items.length; i++) if (repaired(items[i]) === want) for (let j = 0; j < INSTANCE_STRIDE; j++) out.push(list[i * INSTANCE_STRIDE + j]);
      if (out.length) chunks[k] = chunks[k] ? [...chunks[k], ...out] : out;
    }
    L.itemColliders!.forEach((c, item) => {
      if (repaired(item) !== want) return;
      circles.push(...c.circles);
      boxes.push(...c.boxes);
    });
    for (const g of L.glows) if (g.item === undefined ? want : repaired(g.item) === want) glows.push(g);
  }
  return { ...layout, chunks, glows, colliders: { circles, boxes } };
}

/** Chunk keys that hold village instances (the only ones a village look change rebuilds). */
export function villageChunkKeys(layout: WorldLayout): string[] {
  const st = layout.states;
  if (!st) return [];
  return [...new Set([...Object.keys(st.clean.chunks), ...Object.keys(st.ruined.chunks)])];
}

/**
 * The layout as seen in one village state: base chunks + that state's
 * village instances, glows and colliders. Everything downstream (chunk
 * workers, glows, simulation colliders) uses the result unchanged.
 */
export function applyVillageState(layout: WorldLayout, state: VillageState): WorldLayout {
  const st = layout.states?.[state];
  if (!st) return layout;
  const chunks: Record<string, number[]> = { ...layout.chunks };
  for (const [k, list] of Object.entries(st.chunks)) chunks[k] = chunks[k] ? [...chunks[k], ...list] : list;
  return {
    ...layout,
    chunks,
    glows: [...layout.glows, ...st.glows],
    colliders: { circles: [...layout.colliders.circles, ...st.colliders.circles], boxes: [...layout.colliders.boxes, ...st.colliders.boxes] },
  };
}

export interface LayoutOptions {
  /** Walkable half size of the world. */
  halfSize: number;
  seed?: number;
  /** Multiplies scatter counts (stress test). */
  mul?: number;
  /** >0: spread every decor type over a square of this half size (stress test). */
  uniformHalf?: number;
  /** Extra clearings (enemy camps: keep trees off them so enemies stay visible). */
  clearings?: { x: number; z: number; r: number }[];
  /** Village (2d): replaces the theme's hand placements inside its radius, baked per state. */
  village?: { x: number; z: number; r: number; layout: VillageLayoutDef };
}

/** Per-state village instances (see VillageState). */
export type StateInstances = Record<VillageState, { instances: Instance[]; glows: Glow[] }>;

/** Bake the village items for both looks. Own RNG: the rest of the map does not shift. */
export function villageInstances(v: NonNullable<LayoutOptions['village']>, terrain: Terrain, seed: number): StateInstances {
  const out: StateInstances = { clean: { instances: [], glows: [] }, ruined: { instances: [], glows: [] } };
  const rng = new Rng(seed ^ 0x7a11a6e);
  for (let item = 0; item < v.layout.items.length; item++) {
    const it = v.layout.items[item];
    const x = v.x + it.x, z = v.z + it.z;
    const rot = it.rot === 'center' ? Math.atan2(-it.x, -it.z) : ((it.rot ?? 0) * Math.PI) / 180;
    const scale = it.scale ?? 1;
    const y = terrain.heightAt(x, z);
    const tilt = [rng.range(-0.04, 0.04), rng.range(-0.04, 0.04)];
    const bright = rng.range(0.9, 1.06), warm = rng.range(-0.02, 0.06);
    for (const state of VILLAGE_STATES) {
      if (it.only && it.only !== state) continue;
      const model = state === 'clean' ? it.model : it.ruin === undefined ? (v.layout.ruinOf[it.model] ?? it.model) : it.ruin;
      if (!model) continue;
      const ruined = state === 'ruined';
      out[state].instances.push({
        model,
        x,
        z,
        y,
        rotY: rot + (ruined ? tilt[0] * 2 : 0),
        tiltX: ruined ? tilt[0] * 2.5 : tilt[0] * 0.5,
        tiltZ: ruined ? tilt[1] * 2.5 : tilt[1] * 0.5,
        scale,
        // ruins: a little greyer and dimmer, never dark (pastel style)
        bright: ruined ? bright * 0.9 : bright,
        warm: ruined ? warm - 0.05 : warm,
        shadow: it.shadow ? it.shadow * scale : 0,
        rank: 0,
        item,
      });
      if (it.glow && !ruined) out[state].glows.push({ x, y: y + it.glow.y * scale, z, color: it.glow.color, size: it.glow.size * scale, item });
    }
  }
  return out;
}

/** How far scatter keeps away from a road edge, by kind of object. */
function roadMargin(id: string): number {
  if (id.includes('tree')) return 2.2;
  if (/stone|log|stump|bush|mushroom/.test(id)) return 1.2;
  return 0.35;
}

/**
 * Placement rules: zones (rings), clustered groves / flower patches,
 * clearings, no scatter on roads / in water, pond + riverbank dressing,
 * hand placements, and blocked-road "closed region" gates at the map edge.
 * Every instance sits on the terrain (y from the height model).
 */
export function generateLayout(theme: LayoutTheme, terrain: Terrain, opts: LayoutOptions): { instances: Instance[]; glows: Glow[]; extraBoxes: number[] } {
  const { halfSize, seed = 1337, mul = 1, uniformHalf = 0 } = opts;
  const uniform = uniformHalf > 0;
  const rng = new Rng(seed);
  const out: Instance[] = [];
  const glows: Glow[] = [];
  /** Invisible collision boxes (gate walls): x,z,hw,hd,c,s. */
  const extraBoxes: number[] = [];
  const add = (model: string, t: { x: number; z: number; rot: number; scale: number; y?: number; tiltX?: number; tiltZ?: number }, shadow?: number, rank?: number) => {
    const y = t.y ?? terrain.heightAt(t.x, t.z);
    out.push({
      model,
      x: t.x,
      z: t.z,
      y,
      rotY: t.rot,
      tiltX: t.tiltX ?? rng.range(-0.05, 0.05),
      tiltZ: t.tiltZ ?? rng.range(-0.05, 0.05),
      scale: t.scale,
      bright: rng.range(0.86, 1.08),
      warm: rng.range(-0.04, 0.08),
      shadow: shadow ? shadow * t.scale : 0,
      rank: rank ?? rng.next(),
    });
  };

  const ponds = terrain.def.ponds;
  const clearings = [...(theme.clearings ?? []), ...(opts.clearings ?? []), ...ponds.map((w) => ({ x: w.x, z: w.z, r: w.radius * 1.45 }))];
  const clear = (x: number, z: number) => clearings.every((c) => Math.hypot(x - c.x, z - c.z) > c.r);

  // Pond dressing: lilies on the water, stones and reeds/grass on the shore.
  for (const w of ponds) {
    const lilies = Math.round(w.radius * 1.4);
    for (let i = 0; i < lilies; i++) {
      const a = rng.range(0, Math.PI * 2);
      const r = pondRadius(w, a) * rng.range(0.25, 0.72);
      add(rng.next() < 0.6 ? 'k_lily_large' : 'k_lily_small', { x: w.x + Math.cos(a) * r, z: w.z + Math.sin(a) * r, rot: rng.range(0, 6.28), scale: rng.range(2.8, 3.8), y: pondLevel(w) + 0.17 });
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

  // Riverbank dressing: stones, reeds and flowers along both banks, lilies in calm spots.
  for (const river of terrain.rivers) {
    for (let i = 2; i < river.xs.length - 2; i += 2) {
      const dx = river.xs[i + 1] - river.xs[i - 1], dz = river.zs[i + 1] - river.zs[i - 1];
      const len = Math.hypot(dx, dz) || 1;
      const nx = -dz / len, nz = dx / len;
      for (const side of [-1, 1]) {
        if (rng.next() > 0.55) continue;
        const off = river.halfW * rng.range(1.2, 1.75) * side;
        const x = river.xs[i] + nx * off, z = river.zs[i] + nz * off;
        if (terrain.roadDistance(x, z).d < 2.6) continue;
        const roll = rng.next();
        const id = roll < 0.22 ? 'k_stone_smallA' : roll < 0.34 ? 'k_stone_smallFlatA' : roll < 0.74 ? 'k_grass_large' : roll < 0.88 ? 'k_flower_yellowC' : 'k_plant_bush';
        add(id, { x, z, rot: rng.range(0, 6.28), scale: rng.range(2.4, 3.4) });
      }
      if (rng.next() < 0.1 && !terrain.bridges.some((b) => Math.hypot(river.xs[i] - b.x, river.zs[i] - b.z) < 6)) {
        const wl = terrain.riverLevel(river, river.s[i]);
        add('k_lily_small', { x: river.xs[i], z: river.zs[i], rot: rng.range(0, 6.28), scale: rng.range(2.6, 3.2), y: wl + 0.14 });
      }
    }
  }

  // Hand-placed objects always survive any quality level (rank 0).
  const vil = opts.village;
  for (const pl of theme.placements ?? []) {
    // The village (village.json) owns everything inside its radius.
    if (vil && Math.hypot(pl.x - vil.x, pl.z - vil.z) < vil.r + 4) continue;
    add(pl.id, { x: pl.x, z: pl.z, rot: ((pl.rot ?? 0) * Math.PI) / 180, scale: pl.scale ?? 1 }, pl.shadow, 0);
    if (pl.glow) glows.push({ x: pl.x, y: terrain.heightAt(pl.x, pl.z) + pl.glow.y * (pl.scale ?? 1), z: pl.z, color: pl.glow.color, size: pl.glow.size * (pl.scale ?? 1) });
  }

  // Closed-region gates: every road ends at a blockage (fallen tree, rockfall, log pile).
  for (const road of terrain.roads) {
    const kind = (road.def as { gate?: string }).gate;
    if (!kind || uniform) continue;
    const n = road.xs.length;
    const ex = road.xs[n - 1], ez = road.zs[n - 1];
    const dx0 = ex - road.xs[n - 4], dz0 = ez - road.zs[n - 4];
    const dl = Math.hypot(dx0, dz0) || 1;
    const dx = dx0 / dl, dz = dz0 / dl; // along the road, outward
    const px = -dz, pz = dx; // across the road
    const at = (along: number, across: number) => ({ x: ex + dx * along + px * across, z: ez + dz * along + pz * across });
    const yaw = Math.atan2(dx, dz);
    // The closed end is a real wall: spans the road and meets the world border (walkHalf), so nobody slips around it.
    const wall = at(1.2, 0);
    extraBoxes.push(wall.x, wall.z, 9, 0.8, px, pz);
    const rock = (along: number, across: number, id: string, sc: number) => add(id, { ...at(along, across), rot: rng.range(0, 6.28), scale: sc }, 1.4, 0);
    if (kind === 'tree') {
      // A big tree lying across the road, with its crown on one side.
      const base = at(1.5, -4.6);
      add('k_tree_oak', { ...base, rot: Math.atan2(-px, -pz), scale: 4.2, tiltZ: -Math.PI / 2 + 0.08, tiltX: 0 }, 0, 0);
      add('k_tree_pineTallA_detailed', { ...at(2.4, 4.8), rot: Math.atan2(px, pz), scale: 3.6, tiltZ: -Math.PI / 2 + 0.1, tiltX: 0 }, 0, 0);
      rock(1.0, 0.6, 'k_stump_round', 3.2);
      rock(2.4, -1.6, 'k_plant_bushLarge', 3.4);
      rock(0.6, 2.2, 'k_stone_largeA', 2.6);
    } else if (kind === 'rocks') {
      // Rockfall.
      rock(1.4, 0, 'k_stone_largeA', 4.6);
      rock(1.0, -2.6, 'k_stone_largeB', 4.2);
      rock(1.2, 2.5, 'k_stone_largeC', 4.4);
      rock(3.0, -1.2, 'k_stone_largeE', 3.8);
      rock(2.6, 1.6, 'k_stone_largeA', 3.4);
      rock(0.2, -4.2, 'k_stone_smallA', 3.2);
      rock(0.3, 4.1, 'k_stone_smallC', 3.2);
    } else {
      // Stacked logs.
      for (let i = 0; i < 4; i++) add('k_log_large', { ...at(1.4 + (i % 2) * 0.3, -3.2 + i * 2.1), rot: yaw + Math.PI / 2 + rng.range(-0.15, 0.15), scale: 3.6, y: terrain.heightAt(ex + dx * 1.4, ez + dz * 1.4) + (i % 2 ? 0.45 : 0) }, 1.2, 0);
      add('k_log_large', { ...at(1.7, 0.1), rot: yaw + Math.PI / 2, scale: 3.6, y: terrain.heightAt(ex + dx * 1.7, ez + dz * 1.7) + 1.0 }, 0, 0);
      rock(2.6, -3.8, 'k_stump_round', 3.4);
      rock(2.4, 3.6, 'k_stump_round', 3.4);
    }
  }

  const zones = uniform ? { any: [0, uniformHalf + 6], mid: [0, uniformHalf + 6], outer: [0, uniformHalf + 6], edge: [0, uniformHalf + 6], outside: [0, uniformHalf + 6] } : zonesFor(halfSize);
  const inZone = (x: number, z: number, r0: number, r1: number) => {
    const cheb = Math.max(Math.abs(x), Math.abs(z));
    return cheb >= r0 && cheb <= r1;
  };
  const pickInZone = (r0: number, r1: number): [number, number] | null => {
    if (r0 > r1 * 0.5) {
      // thin ring: sample straight on one of the four sides
      const u = rng.range(r0, r1), v = rng.range(-r1, r1);
      const side = Math.floor(rng.next() * 4);
      return side === 0 ? [u, v] : side === 1 ? [-u, v] : side === 2 ? [v, u] : [v, -u];
    }
    for (let tries = 0; tries < 30; tries++) {
      const x = rng.range(-r1, r1);
      const z = rng.range(-r1, r1);
      if (inZone(x, z, r0, r1)) return [x, z];
    }
    return null;
  };
  for (const d of theme.decor) {
    // Counts in the theme are per old 80x80 meadow ring: scale by ring area so the
    // density per square unit stays the same on the big map.
    // uniform (stress test): every type spread over the whole map like the old
    // per-cell streamer (theme counts are per ~5000 u^2; forest-edge types x0.3).
    const w = uniform && (d.zone === 'outside' || d.zone === 'edge') ? 0.3 : 1;
    const side = 2 * (uniformHalf + 6);
    const [r0, r1] = zones[d.zone];
    const areaScale = uniform ? (side * side) / 5000 : ringArea([r0, r1]) / ringArea(OLD_ZONES[d.zone]);
    const n = Math.max(1, Math.round(d.count * mul * w * areaScale));
    const margin = roadMargin(d.id);
    const ok = (x: number, z: number) => {
      if (!inZone(x, z, r0, r1) || terrain.nearWater(x, z, 0.3) || !(d.inClearings || clear(x, z))) return false;
      const r = terrain.roadDistance(x, z);
      return r.d > r.halfW + margin;
    };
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
    const keep = Math.min(1, Math.max(0, (isTreeId(d.id) ? theme.decorKeep?.tree : theme.decorKeep?.ground) ?? 1)); // also in the stress world, so bench:quick shows the gain
    for (let li = 0; li < list.length; li++) {
      const t = list[li];
      add(d.id, t, d.shadow); // always runs (its rng draws keep every later placement identical) ...
      if (!keepIndex(li, keep)) {
        out.pop(); // ... and the thinned instance is dropped again
        continue;
      }
      if (d.glow) glows.push({ x: t.x, y: terrain.heightAt(t.x, t.z) + d.glow.y * t.scale, z: t.z, color: d.glow.color, size: d.glow.size * t.scale });
    }
  }
  return { instances: out, glows, extraBoxes };
}

const r3 = (v: number) => Math.round(v * 1000) / 1000;

/** Group instances by chunk and pack them into flat number arrays. */
export function packLayout(
  instances: Instance[],
  glows: Glow[],
  water: PondDef[],
  colliders: StaticColliders,
  chunkSize: number,
  halfSize: number,
  states?: Record<VillageState, { instances: Instance[]; glows: Glow[]; colliders: StaticColliders; itemColliders?: StaticColliders[] }>,
): WorldLayout {
  const models: string[] = [];
  const index = new Map<string, number>();
  const pack = (list: Instance[]) => {
    const chunks: Record<string, number[]> = {};
    for (const it of list) {
      let m = index.get(it.model);
      if (m === undefined) {
        m = models.length;
        models.push(it.model);
        index.set(it.model, m);
      }
      const key = `${Math.floor(it.x / chunkSize)},${Math.floor(it.z / chunkSize)}`;
      (chunks[key] ??= []).push(m, r3(it.x), r3(it.z), r3(it.y), r3(it.rotY), r3(it.tiltX), r3(it.tiltZ), r3(it.scale), r3(it.bright), r3(it.warm), r3(it.shadow), r3(it.rank));
    }
    return chunks;
  };
  const chunks = pack(instances);
  const out: WorldLayout = { version: 1, chunkSize, halfSize, models, chunks, glows, water, colliders, stats: { instances: instances.length, chunks: Object.keys(chunks).length } };
  if (states) {
    const st = {} as NonNullable<WorldLayout['states']>;
    for (const s of VILLAGE_STATES) {
      const items: Record<string, number[]> = {};
      for (const it of states[s].instances) (items[`${Math.floor(it.x / chunkSize)},${Math.floor(it.z / chunkSize)}`] ??= []).push(it.item ?? -1);
      st[s] = { chunks: pack(states[s].instances), glows: states[s].glows, colliders: states[s].colliders, items, itemColliders: states[s].itemColliders };
    }
    out.states = st;
  }
  return out;
}
