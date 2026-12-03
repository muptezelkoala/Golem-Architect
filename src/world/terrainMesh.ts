// Pure terrain chunk mesh builder (typed arrays only). Runs inside the chunk
// Web Workers, and in tests. One chunk = a (segs+1)^2 vertex grid in world
// space; the index buffer is the same for every chunk (built once).
import { noise2, smoothstep } from './noise';
import type { Sample, Terrain } from './terrain';

export interface TerrainArrays {
  position: Float32Array;
  normal: Float32Array;
  /** Large-scale lush / sun-dried / mossy tint. */
  color: Float32Array;
  /** World xz / 8: the grass texture repeats every 8 units. */
  uv: Float32Array;
  /** (road amount, muddy-bank amount) */
  surf: Float32Array;
  /** Bounding sphere [cx, cy, cz, r]. */
  sphere: [number, number, number, number];
}

export function terrainIndex(segs: number): Uint16Array {
  const idx = new Uint16Array(segs * segs * 6);
  const row = segs + 1;
  let o = 0;
  for (let j = 0; j < segs; j++)
    for (let i = 0; i < segs; i++) {
      const a = j * row + i, b = a + 1, c = a + row, d = c + 1;
      // Split along the alternating diagonal so ridges look less grid-like.
      if ((i + j) % 2 === 0) idx.set([a, c, b, b, c, d], o);
      else idx.set([a, c, d, a, d, b], o);
      o += 6;
    }
  return idx;
}

/** Normalized sun direction (matches themes.json sun.dir, 10/20/6). */
const SUN = (() => { const l = Math.hypot(10, 20, 6); return [10 / l, 20 / l, 6 / l]; })();
/** How strongly slope shading is exaggerated on top of the lit shader. */
const RELIEF = 2.4;

export function buildTerrainChunk(terrain: Terrain, cx: number, cz: number, chunkSize: number, segs: number, seed: number): TerrainArrays {
  const row = segs + 1;
  const n = row * row;
  const step = chunkSize / segs;
  const x0 = cx * chunkSize;
  const z0 = cz * chunkSize;
  // Heights on a grid with a 1-cell border so normals use central differences
  // (identical across chunk borders = no visible seams).
  const g = segs + 3;
  const H = new Float32Array(g * g);
  const s: Sample = { h: 0, path: 0, wet: 0 };
  const position = new Float32Array(n * 3);
  const normal = new Float32Array(n * 3);
  const color = new Float32Array(n * 3);
  const uv = new Float32Array(n * 2);
  const surf = new Float32Array(n * 2);
  for (let j = -1; j <= segs + 1; j++)
    for (let i = -1; i <= segs + 1; i++) {
      terrain.sample(x0 + i * step, z0 + j * step, s);
      s.h -= terrain.deckDip(x0 + i * step, z0 + j * step);
      H[(j + 1) * g + (i + 1)] = s.h;
      if (i >= 0 && i <= segs && j >= 0 && j <= segs) {
        const v = j * row + i;
        const x = x0 + i * step, z = z0 + j * step;
        position[v * 3] = x;
        position[v * 3 + 1] = s.h;
        position[v * 3 + 2] = z;
        uv[v * 2] = x / 8;
        uv[v * 2 + 1] = z / 8;
        surf[v * 2] = s.path;
        surf[v * 2 + 1] = s.wet;
        // Lush / sun-dried / mossy areas blend into each other (breaks tiling).
        const n1 = noise2(x * 0.035, z * 0.035, seed + 9) * 0.65 + noise2(x * 0.09, z * 0.09, seed + 10) * 0.35;
        const n2 = noise2(x * 0.05 + 40, z * 0.05 - 17, seed + 11);
        const dry = smoothstep(0.55, 0.8, n1) * 0.85;
        const moss = smoothstep(0.6, 0.85, n2) * 0.8;
        const k = 0.92 + noise2(x * 0.2, z * 0.2, seed + 12) * 0.14;
        color[v * 3] = (1 + (1.1 - 1) * dry + (0.88 - 1) * moss) * k;
        color[v * 3 + 1] = (1 + (1.05 - 1) * dry + (0.95 - 1) * moss) * k;
        color[v * 3 + 2] = (1 + (0.86 - 1) * dry + (0.9 - 1) * moss) * k;
      }
    }
  for (let j = 0; j <= segs; j++)
    for (let i = 0; i <= segs; i++) {
      const c = (j + 1) * g + (i + 1);
      const dhx = (H[c + 1] - H[c - 1]) / (2 * step);
      const dhz = (H[c + g] - H[c - g]) / (2 * step);
      const l = Math.sqrt(dhx * dhx + 1 + dhz * dhz);
      const v = (j * row + i) * 3;
      normal[v] = -dhx / l;
      normal[v + 1] = 1 / l;
      normal[v + 2] = -dhz / l;
      // Baked relief (free at runtime): faces toward the sun get lighter, faces
      // away darker, plus a faint tint by height (low = cooler/darker, high =
      // warmer/lighter). Kept small so the pastel palette stays intact.
      const facing = (normal[v] * SUN[0] + normal[v + 1] * SUN[1] + normal[v + 2] * SUN[2]) / SUN[1];
      const slope = Math.max(0.8, Math.min(1.12, 1 + (facing - 1) * RELIEF));
      const hgt = Math.max(-1, Math.min(1, H[c] / 1.6));
      const ci = (j * row + i) * 3;
      const tone = slope * (1 + hgt * 0.05);
      color[ci] *= tone * (1 + hgt * 0.025);
      color[ci + 1] *= tone;
      color[ci + 2] *= tone * (1 - hgt * 0.03);
    }
  let lo = Infinity, hi = -Infinity;
  for (let v = 0; v < n; v++) {
    const y = position[v * 3 + 1];
    if (y < lo) lo = y;
    if (y > hi) hi = y;
  }
  const half = chunkSize / 2;
  const cy = (lo + hi) / 2;
  return { position, normal, color, uv, surf, sphere: [x0 + half, cy, z0 + half, Math.sqrt(half * half * 2 + ((hi - lo) / 2) ** 2) + 0.1] };
}
