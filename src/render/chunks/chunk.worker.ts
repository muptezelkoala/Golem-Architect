/// <reference lib="webworker" />
// Chunk geometry worker: no three.js, plain typed-array math.
// init:  model geometries (position / normal / color / aWind, non-indexed)
//        + the contact-shadow disc
// build: packed instance list -> merged world-space arrays, sent back as
//        transferable ArrayBuffers (zero copy).
import { INSTANCE_STRIDE } from '../../world/layout';
import { Terrain, type TerrainDef } from '../../world/terrain';
import { buildTerrainChunk, type TerrainArrays } from '../../world/terrainMesh';

interface ModelArrays {
  position: Float32Array;
  normal: Float32Array;
  color: Float32Array;
  wind: Float32Array;
}

export type WorkerIn =
  | { type: 'init'; models: Record<string, ModelArrays>; disc: { position: Float32Array; uv: Float32Array }; terrain: TerrainDef }
  | { type: 'build'; job: number; key: string; cx: number; cz: number; chunkSize: number; segs: number; seed: number; models: string[]; instances: Float32Array | null; density: number };

export interface BuiltChunk {
  type: 'built';
  job: number;
  key: string;
  ms: number;
  ground: TerrainArrays;
  decor: { position: Float32Array; normal: Float32Array; color: Float32Array; wind: Float32Array; sphere: Sphere } | null;
  shadow: { position: Float32Array; uv: Float32Array; sphere: Sphere } | null;
}

/** Bounding sphere [cx, cy, cz, r], computed here so the main thread doesn't loop over vertices. */
export type Sphere = [number, number, number, number];

function bounds(p: Float32Array): Sphere {
  let x0 = Infinity, y0 = Infinity, z0 = Infinity, x1 = -Infinity, y1 = -Infinity, z1 = -Infinity;
  for (let i = 0; i < p.length; i += 3) {
    const x = p[i], y = p[i + 1], z = p[i + 2];
    if (x < x0) x0 = x;
    if (x > x1) x1 = x;
    if (y < y0) y0 = y;
    if (y > y1) y1 = y;
    if (z < z0) z0 = z;
    if (z > z1) z1 = z;
  }
  const cx = (x0 + x1) / 2, cy = (y0 + y1) / 2, cz = (z0 + z1) / 2;
  // + wind sway margin
  return [cx, cy, cz, Math.hypot(x1 - cx, y1 - cy, z1 - cz) + 0.5];
}

let MODELS: Record<string, ModelArrays> = {};
let DISC: { position: Float32Array; uv: Float32Array } = { position: new Float32Array(0), uv: new Float32Array(0) };
let TERRAIN: Terrain | null = null;

self.onmessage = (ev: MessageEvent<WorkerIn>) => {
  const m = ev.data;
  if (m.type === 'init') {
    MODELS = m.models;
    DISC = m.disc;
    TERRAIN = new Terrain(m.terrain);
    return;
  }
  const t0 = performance.now();
  const res = build(m.models, m.instances ?? new Float32Array(0), m.density);
  const ground = buildTerrainChunk(TERRAIN!, m.cx, m.cz, m.chunkSize, m.segs, m.seed);
  const out: BuiltChunk = { type: 'built', job: m.job, key: m.key, ms: performance.now() - t0, ground, ...res };
  const transfer: Transferable[] = [ground.position.buffer, ground.normal.buffer, ground.color.buffer, ground.uv.buffer, ground.surf.buffer];
  if (out.decor) transfer.push(out.decor.position.buffer, out.decor.normal.buffer, out.decor.color.buffer, out.decor.wind.buffer);
  if (out.shadow) transfer.push(out.shadow.position.buffer, out.shadow.uv.buffer);
  (self as unknown as DedicatedWorkerGlobalScope).postMessage(out, transfer);
};

function build(models: string[], inst: Float32Array, density: number): Omit<BuiltChunk, 'type' | 'job' | 'key' | 'ms' | 'ground'> {
  const S = INSTANCE_STRIDE;
  // 1) count vertices so every output array is allocated exactly once
  let verts = 0;
  let shadows = 0;
  for (let i = 0; i < inst.length; i += S) {
    if (inst[i + 11] >= density) continue;
    const mdl = MODELS[models[inst[i]]];
    if (mdl) verts += mdl.position.length / 3;
    if (inst[i + 10] > 0) shadows++;
  }
  const discVerts = DISC.position.length / 3;
  const P = new Float32Array(verts * 3);
  const N = new Float32Array(verts * 3);
  const C = new Float32Array(verts * 3);
  const W = new Float32Array(verts);
  const SP = new Float32Array(shadows * discVerts * 3);
  const SU = new Float32Array(shadows * discVerts * 2);
  let o = 0;
  let so = 0;

  for (let i = 0; i < inst.length; i += S) {
    if (inst[i + 11] >= density) continue;
    const x = inst[i + 1], z = inst[i + 2], y = inst[i + 3];
    const ry = inst[i + 4], rx = inst[i + 5], rz = inst[i + 6];
    const sc = inst[i + 7], bright = inst[i + 8], warm = inst[i + 9], shadow = inst[i + 10];
    const mdl = MODELS[models[inst[i]]];
    if (mdl) {
      // Rotation matrix for Euler XYZ (same as THREE.Euler default): R = Rx * Ry * Rz.
      const a = Math.cos(rx), b = Math.sin(rx), c = Math.cos(ry), d = Math.sin(ry), e = Math.cos(rz), f = Math.sin(rz);
      const ae = a * e, af = a * f, be = b * e, bf = b * f;
      const m00 = c * e, m01 = -c * f, m02 = d;
      const m10 = af + be * d, m11 = ae - bf * d, m12 = -b * c;
      const m20 = bf - ae * d, m21 = be + af * d, m22 = a * c;
      const kr = bright * (1 + warm), kg = bright, kb = bright * (1 - warm);
      const pos = mdl.position, nor = mdl.normal, col = mdl.color, wnd = mdl.wind;
      const n = pos.length / 3;
      for (let v = 0; v < n; v++) {
        const j = v * 3;
        const px = pos[j] * sc, py = pos[j + 1] * sc, pz = pos[j + 2] * sc;
        const k = (o + v) * 3;
        P[k] = m00 * px + m01 * py + m02 * pz + x;
        P[k + 1] = m10 * px + m11 * py + m12 * pz + y;
        P[k + 2] = m20 * px + m21 * py + m22 * pz + z;
        const nx = nor[j], ny = nor[j + 1], nz = nor[j + 2];
        N[k] = m00 * nx + m01 * ny + m02 * nz;
        N[k + 1] = m10 * nx + m11 * ny + m12 * nz;
        N[k + 2] = m20 * nx + m21 * ny + m22 * nz;
        C[k] = col[j] * kr;
        C[k + 1] = col[j + 1] * kg;
        C[k + 2] = col[j + 2] * kb;
        W[o + v] = wnd[v];
      }
      o += n;
    }
    if (shadow > 0) {
      // Soft contact shadow decal, slightly offset away from the sun.
      const dp = DISC.position, du = DISC.uv;
      const ox = x + shadow * 0.15, oz = z + shadow * 0.1;
      for (let v = 0; v < discVerts; v++) {
        const k = (so + v) * 3;
        SP[k] = dp[v * 3] * shadow + ox;
        SP[k + 2] = dp[v * 3 + 2] * shadow + oz;
        // Conform to the terrain so the decal doesn't sink into slopes.
        SP[k + 1] = TERRAIN!.heightAt(SP[k], SP[k + 2]) + 0.05;
        SU[(so + v) * 2] = du[v * 2];
        SU[(so + v) * 2 + 1] = du[v * 2 + 1];
      }
      so += discVerts;
    }
  }
  return {
    decor: verts ? { position: P, normal: N, color: C, wind: W, sphere: bounds(P) } : null,
    shadow: shadows ? { position: SP, uv: SU, sphere: bounds(SP) } : null,
  };
}
