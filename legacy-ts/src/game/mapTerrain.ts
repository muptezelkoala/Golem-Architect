/**
 * Map terrain image (Aşama 10), pure: RGBA pixels of the walkable world seen
 * from above, built ONCE from the terrain model (height, water, roads, wet
 * banks) + the baked decor (trees -> forest shade, big rocks), with hillshade
 * from the height grid. Square image: pixel (i, j) = world (x0 + (i+0.5)/ppu,
 * z0 + (j+0.5)/ppu). The map screen caches it in a canvas and only blits it.
 */
import { MAP, TERRAIN, WORLD } from '../sim/data';

export interface MapImage {
  size: number;
  /** World coordinate of the image's left/top edge (x and z). */
  x0: number;
  z0: number;
  ppu: number;
  rgba: Uint8ClampedArray<ArrayBuffer>;
}

/** Points to stamp: trees (forest shade) and big rocks. */
export interface MapDecor {
  trees: number[]; // x, z pairs
  rocks: number[];
}

const hex = (h: string): [number, number, number] => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)];

/** Tree / big-rock positions from a baked layout's chunks (model ids by name). */
export function decorFromLayout(layout: { models: string[]; chunks: Record<string, number[]> }): MapDecor {
  const tree = layout.models.map((m) => m.includes('tree'));
  const rock = layout.models.map((m) => /stone_large|rock_large|cliff/.test(m));
  const out: MapDecor = { trees: [], rocks: [] };
  for (const list of Object.values(layout.chunks))
    for (let i = 0; i < list.length; i += 12) {
      const m = list[i];
      if (tree[m]) out.trees.push(list[i + 1], list[i + 2]);
      else if (rock[m]) out.rocks.push(list[i + 1], list[i + 2]);
    }
  return out;
}

export function buildMapImage(decor: MapDecor = { trees: [], rocks: [] }, ppu = MAP.pxPerUnit): MapImage {
  const half = WORLD.walkHalf ?? WORLD.halfSize;
  const size = Math.round(2 * half * ppu);
  const x0 = -half, z0 = -half;
  const n = size * size;
  const h = new Float32Array(n);
  const kind = new Uint8Array(n); // 0 ground, 1 water
  const path = new Float32Array(n);
  const wet = new Float32Array(n);
  let hmin = Infinity, hmax = -Infinity;
  for (let j = 0; j < size; j++) {
    const z = z0 + (j + 0.5) / ppu;
    for (let i = 0; i < size; i++) {
      const x = x0 + (i + 0.5) / ppu;
      const k = j * size + i;
      const s = TERRAIN.sample(x, z);
      h[k] = s.h;
      path[k] = s.path;
      wet[k] = s.wet;
      if (TERRAIN.waterSurfaceAt(x, z) > s.h + 0.05) kind[k] = 1;
      else {
        if (s.h < hmin) hmin = s.h;
        if (s.h > hmax) hmax = s.h;
      }
    }
  }
  const C = MAP.colors;
  const low = hex(C.lowGrass), high = hex(C.highGrass), road = hex(C.road), wetC = hex(C.wet), water = hex(C.water);
  const forest = hex(C.forest), rock = hex(C.rock);
  // Forest / rock coverage (0..1) stamped as soft discs.
  const cover = new Float32Array(n), stone = new Float32Array(n);
  const stamp = (buf: Float32Array, pts: number[], r: number, k: number) => {
    const rp = r * ppu;
    for (let p = 0; p < pts.length; p += 2) {
      const ci = (pts[p] - x0) * ppu, cj = (pts[p + 1] - z0) * ppu;
      for (let j = Math.max(0, Math.floor(cj - rp)); j <= Math.min(size - 1, Math.ceil(cj + rp)); j++)
        for (let i = Math.max(0, Math.floor(ci - rp)); i <= Math.min(size - 1, Math.ceil(ci + rp)); i++) {
          const d = Math.hypot(i + 0.5 - ci, j + 0.5 - cj) / rp;
          if (d < 1) buf[j * size + i] = Math.min(1, buf[j * size + i] + k * (1 - d * d));
        }
    }
  };
  stamp(cover, decor.trees, MAP.forest.radius, 0.85);
  stamp(stone, decor.rocks, MAP.forest.rockRadius, 1);
  const [lx, lz] = MAP.light;
  const ll = Math.hypot(lx, lz, 1);
  const span = Math.max(0.01, hmax - hmin);
  const rgba = new Uint8ClampedArray(n * 4);
  for (let j = 0; j < size; j++)
    for (let i = 0; i < size; i++) {
      const k = j * size + i;
      let r: number, g: number, b: number;
      if (kind[k] === 1) [r, g, b] = water;
      else {
        const t = Math.min(1, Math.max(0, (h[k] - hmin) / span));
        r = low[0] + (high[0] - low[0]) * t;
        g = low[1] + (high[1] - low[1]) * t;
        b = low[2] + (high[2] - low[2]) * t;
        const mix = (c: [number, number, number], a: number) => {
          r += (c[0] - r) * a;
          g += (c[1] - g) * a;
          b += (c[2] - b) * a;
        };
        mix(wetC, Math.min(1, wet[k]) * 0.7);
        mix(road, Math.min(1, path[k]));
        mix(forest, cover[k] * (1 - path[k]));
        mix(rock, stone[k]);
      }
      // Hillshade: slope normal from the neighbours (per world unit) against the light.
      const hl = h[j * size + Math.max(0, i - 1)], hr = h[j * size + Math.min(size - 1, i + 1)];
      const hu = h[Math.max(0, j - 1) * size + i], hd = h[Math.min(size - 1, j + 1) * size + i];
      const dx = ((hr - hl) * ppu) / 2, dz = ((hd - hu) * ppu) / 2;
      const nl = Math.hypot(dx, dz, 1);
      const lit = (-dx * lx - dz * lz + 1) / (nl * ll); // n = (-dx, 1, -dz)/|n|, L = (lx, 1, lz)/|L|
      const flat = 1 / ll;
      const f = kind[k] === 1 ? 1 : Math.max(0.55, Math.min(1.35, 1 + (lit - flat) * MAP.shade * 3)); // water stays flat
      const o = k * 4;
      rgba[o] = r * f;
      rgba[o + 1] = g * f;
      rgba[o + 2] = b * f;
      rgba[o + 3] = 255;
    }
  return { size, x0, z0, ppu, rgba };
}
