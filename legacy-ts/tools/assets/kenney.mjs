// Kenney (zip) packs -> one decor GLB per pack.
//
// For every selected model:
//  1. bake the pack's colors (material color x colormap texture at each
//     vertex UV) into vertex colors,
//  2. apply the shared pastel palette,
//  3. add a soft height gradient + tiny color noise (less "toy-like"),
//  4. drop textures/materials: all decor shares one vertex-colored material at
//     runtime, so a whole map cell renders in a single draw call.
// Prefabs (house, well, ...) are assembled from several kit pieces.
import { createHash } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { Document } from '@gltf-transform/core';
import { PNG } from 'pngjs';
import { linearToSrgb, pastel, srgbToLinear } from './palette.mjs';

export function fetchZip(cacheDir, name, url, sha256) {
  const dir = join(cacheDir, name);
  const zip = join(cacheDir, `${name}.zip`);
  if (!existsSync(zip)) {
    execFileSync('curl', ['-sSfL', '-o', zip, url], { stdio: 'inherit' });
  }
  const got = createHash('sha256').update(readFileSync(zip)).digest('hex');
  if (sha256 && got !== sha256) throw new Error(`${name}: sha256 mismatch (${got})`);
  if (!existsSync(dir)) {
    mkdirSync(dir, { recursive: true });
    execFileSync('unzip', ['-q', '-o', zip, '-d', dir]);
  }
  return dir;
}

function loadPng(path) {
  if (!path || !existsSync(path)) return null;
  return PNG.sync.read(readFileSync(path));
}

function sample(png, u, v) {
  const x = Math.min(png.width - 1, Math.max(0, Math.floor((u - Math.floor(u)) * png.width)));
  const y = Math.min(png.height - 1, Math.max(0, Math.floor((v - Math.floor(v)) * png.height)));
  const i = (y * png.width + x) * 4;
  return [png.data[i] / 255, png.data[i + 1] / 255, png.data[i + 2] / 255];
}

function hash3(x, y, z) {
  let h = Math.imul(Math.round(x * 997) ^ 0x9e3779b9, 0x85ebca6b);
  h = Math.imul(h ^ Math.round(y * 991), 0xc2b2ae35);
  h = Math.imul(h ^ Math.round(z * 983), 0x27d4eb2f);
  h ^= h >>> 15;
  return (h >>> 0) / 4294967296;
}

/** Smooth 3D value noise in [0,1]. */
function noise3(x, y, z) {
  const xi = Math.floor(x), yi = Math.floor(y), zi = Math.floor(z);
  const fx = x - xi, fy = y - yi, fz = z - zi;
  const u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy), w = fz * fz * (3 - 2 * fz);
  const h = (a, b, c) => hash3(a * 1.0, b * 1.0, c * 1.0);
  const l = (a, b, t) => a + (b - a) * t;
  return l(
    l(l(h(xi, yi, zi), h(xi + 1, yi, zi), u), l(h(xi, yi + 1, zi), h(xi + 1, yi + 1, zi), u), v),
    l(l(h(xi, yi, zi + 1), h(xi + 1, yi, zi + 1), u), l(h(xi, yi + 1, zi + 1), h(xi + 1, yi + 1, zi + 1), u), v),
    w,
  );
}

/**
 * Bake colors of every primitive in `doc` into COLOR_0 (linear), then strip
 * materials/textures. `colormap` is the decoded PNG used by textured kits.
 */
export function bakeVertexColors(doc, colormap, opts = {}) {
  const root = doc.getRoot();
  // Model-space height range for the gradient.
  let minY = Infinity;
  let maxY = -Infinity;
  for (const mesh of root.listMeshes())
    for (const prim of mesh.listPrimitives()) {
      const pos = prim.getAttribute('POSITION');
      for (let i = 0; i < pos.getCount(); i++) {
        const y = pos.getElement(i, [])[1];
        minY = Math.min(minY, y);
        maxY = Math.max(maxY, y);
      }
    }
  // Prefab parts share one height frame (so an upper floor isn't "dirty at
  // the bottom"): opts.yBase/yScale place this part, opts.ySpan is the house height.
  if (opts.ySpan) {
    minY = -(opts.yBase ?? 0) / (opts.yScale ?? 1);
    maxY = minY + opts.ySpan / (opts.yScale ?? 1);
  }
  const span = Math.max(1e-3, maxY - minY);
  const weather = opts.weather ?? 0;
  const shared = doc.createMaterial('decor').setBaseColorFactor([1, 1, 1, 1]);

  for (const mesh of root.listMeshes())
    for (const prim of mesh.listPrimitives()) {
      const mat = prim.getMaterial();
      const factor = mat ? mat.getBaseColorFactor() : [1, 1, 1, 1];
      const useTex = !!(mat && mat.getBaseColorTexture() && colormap);
      // Kenney kits shift UVs with KHR_texture_transform; apply it when sampling.
      const tt = mat?.getBaseColorTextureInfo()?.getExtension('KHR_texture_transform');
      const off = tt ? tt.getOffset() : [0, 0];
      const scl = tt ? tt.getScale() : [1, 1];
      const rot = tt ? tt.getRotation() : 0;
      const cr = Math.cos(rot), sr = Math.sin(rot);
      const pos = prim.getAttribute('POSITION');
      const uv = prim.getAttribute('TEXCOORD_0');
      const n = pos.getCount();
      const out = new Float32Array(n * 3);
      const p = [];
      const t = [];
      for (let i = 0; i < n; i++) {
        pos.getElement(i, p);
        // glTF baseColorFactor is linear; colormap texels are sRGB.
        let c = [linearToSrgb(factor[0]), linearToSrgb(factor[1]), linearToSrgb(factor[2])];
        if (useTex && uv) {
          uv.getElement(i, t);
          const su = t[0] * scl[0], sv = t[1] * scl[1];
          const s = sample(colormap, off[0] + cr * su + sr * sv, off[1] - sr * su + cr * sv);
          c = [c[0] * s[0], c[1] * s[1], c[2] * s[2]];
        }
        const neutralSrc = Math.max(c[0], c[1], c[2]) - Math.min(c[0], c[1], c[2]) < 0.16;
        c = pastel(c[0], c[1], c[2], opts);
        // e.g. lantern glass: neutral parts above a height become a warm color.
        if (opts.topColor && neutralSrc && (p[1] - minY) / span >= opts.topColor.from) c = [...opts.topColor.color];
        const hn = Math.min(1, Math.max(0, (p[1] - minY) / span));
        if (weather > 0) {
          // Light, natural weathering: a little soil splash at the base and
          // soft low-frequency staining. Deliberately subtle.
          const wx = p[0] + (opts.yBase ?? 0) * 0.37;
          const dirt = Math.max(0, 1 - hn / 0.28) * 0.2 * weather;
          c = [c[0] + (0.46 - c[0]) * dirt, c[1] + (0.39 - c[1]) * dirt, c[2] + (0.3 - c[2]) * dirt];
          const stain = Math.max(0, noise3(wx * 3.1, p[1] * 3.1, p[2] * 3.1) - 0.55) * 0.35 * weather;
          c = [c[0] * (1 - stain), c[1] * (1 - stain * 0.9), c[2] * (1 - stain * 1.1)];
          if (opts.moss && hn > 0.55) {
            const m = Math.max(0, noise3(wx * 2.3 + 5, p[1] * 2.3, p[2] * 2.3) - 0.6) * 0.5 * weather;
            c = [c[0] + (0.5 - c[0]) * m, c[1] + (0.58 - c[1]) * m, c[2] + (0.42 - c[2]) * m];
          }
        }
        // Soft vertical gradient (darker near the ground) + slight noise.
        const k = (0.84 + 0.2 * hn) * (0.96 + hash3(p[0], p[1], p[2]) * 0.08);
        out[i * 3] = srgbToLinear(Math.min(1, c[0] * k));
        out[i * 3 + 1] = srgbToLinear(Math.min(1, c[1] * k));
        out[i * 3 + 2] = srgbToLinear(Math.min(1, c[2] * k));
      }
      const acc = doc.createAccessor().setType('VEC3').setArray(out).setBuffer(root.listBuffers()[0]);
      prim.setAttribute('COLOR_0', acc);
      if (uv) prim.setAttribute('TEXCOORD_0', null);
      prim.setMaterial(shared);
      if (opts.smooth) smoothNormals(prim);
    }
  for (const m of root.listMaterials()) if (m !== shared) m.dispose();
  for (const tex of root.listTextures()) tex.dispose();
}

/**
 * Average normals of vertices sharing a position (per primitive): faceted
 * canopies shade like soft, rounded volumes instead of hard toy-like facets.
 */
function smoothNormals(prim) {
  const pos = prim.getAttribute('POSITION');
  const nor = prim.getAttribute('NORMAL');
  if (!pos || !nor) return;
  const n = pos.getCount();
  const groups = new Map();
  const P = [];
  for (let i = 0; i < n; i++) {
    pos.getElement(i, P);
    const k = `${P[0].toFixed(3)},${P[1].toFixed(3)},${P[2].toFixed(3)}`;
    (groups.get(k) ?? groups.set(k, []).get(k)).push(i);
  }
  const N = Array.from({ length: n }, (_, i) => nor.getElement(i, []));
  const out = new Float32Array(n * 3);
  for (const idx of groups.values()) {
    for (const i of idx) {
      const own = N[i];
      // Only blend with normals facing roughly the same way: back faces of
      // double-sided leaves would otherwise cancel out (-> black, zero normal).
      let x = 0, y = 0, z = 0;
      for (const j of idx) {
        const o = N[j];
        if (own[0] * o[0] + own[1] * o[1] + own[2] * o[2] > 0.2) {
          x += o[0];
          y += o[1];
          z += o[2];
        }
      }
      const l = Math.hypot(x, y, z);
      if (l < 1e-4) out.set(own, i * 3);
      else out.set([x / l, y / l, z / l], i * 3);
    }
  }
  nor.setArray(out);
}

/** Ensure a doc has exactly one buffer (needed before creating accessors). */
export function ensureBuffer(doc) {
  if (!doc.getRoot().listBuffers().length) doc.createBuffer();
}

export { Document, loadPng, writeFileSync };
