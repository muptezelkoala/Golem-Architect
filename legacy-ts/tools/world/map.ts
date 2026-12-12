// Debug top-down map of the terrain (and optionally the baked layout):
//   npx tsx tools/world/map.ts out.png [ppu] [layout.json] [x0,z0,x1,z1]   (last: crop, world units)
// Brightness = height, brown = road, blue = water, green dots = trees, grey = rocks.
import { readFileSync, writeFileSync } from 'node:fs';
import { PNG } from 'pngjs';
import world from '../../src/data/world.json' with { type: 'json' };
import { Terrain, type TerrainDef } from '../../src/world/terrain';

const out = process.argv[2] ?? 'map.png';
const ppu = Number(process.argv[3] ?? 4);
const t = new Terrain(world.terrain as unknown as TerrainDef);
const H = world.halfSize + 12;
const crop = process.argv[5]?.split(',').map(Number) ?? [-H, -H, H, H];
const X0 = crop[0], Z0 = crop[1];
const W = Math.round((crop[2] - crop[0]) * ppu), N = Math.round((crop[3] - crop[1]) * ppu);
const img = Buffer.alloc(W * N * 3);
const put = (px: number, py: number, r: number, g: number, b: number) => {
  if (px < 0 || py < 0 || px >= W || py >= N) return;
  const i = (py * W + px) * 3;
  img[i] = r; img[i + 1] = g; img[i + 2] = b;
};
const sx = (x: number) => Math.round((x - X0) * ppu), sz = (z: number) => Math.round((z - Z0) * ppu);
let minH = 9, maxH = -9;
for (let py = 0; py < N; py++)
  for (let px = 0; px < W; px++) {
    const x = px / ppu + X0, z = py / ppu + Z0;
    const s = t.sample(x, z, { h: 0, path: 0, wet: 0 });
    minH = Math.min(minH, s.h); maxH = Math.max(maxH, s.h);
    // slope shading from the sun side
    const s2 = t.heightAt(x + 0.6, z + 0.6);
    const shade = 1 + (s.h - s2) * 1.2;
    let r = 150, g = 190, b = 120;
    r += s.h * 22; g += s.h * 22; b += s.h * 14;
    if (s.wet > 0.2) { r = r * (1 - s.wet * 0.5) + 150 * s.wet * 0.5; g = g * (1 - s.wet * 0.5) + 140 * s.wet * 0.5; b = b * (1 - s.wet * 0.5) + 90 * s.wet * 0.5; }
    r = r * (1 - s.path) + 205 * s.path; g = g * (1 - s.path) + 180 * s.path; b = b * (1 - s.path) + 130 * s.path;
    if (t.waterSurfaceAt(x, z) > -Infinity && t.isWater(x, z, 0.02)) { r = 70; g = 150; b = 190; }
    put(px, py, Math.min(255, r * shade), Math.min(255, g * shade), Math.min(255, b * shade));
  }
for (const br of t.bridges) for (let u = -br.halfLen; u <= br.halfLen; u += 0.25) for (let v = -br.halfWid; v <= br.halfWid; v += 0.25)
  put(sx(br.x + br.dx * u - br.dz * v), sz(br.z + br.dz * u + br.dx * v), 120, 80, 40);
if (process.argv[4]) {
  const lay = JSON.parse(readFileSync(process.argv[4], 'utf8'));
  lay.models.forEach((m: string, mi: number) => {
    const col = m.includes('tree') ? [40, 110, 50] : m.includes('house') ? [150, 60, 50] : m.includes('stone') ? [110, 110, 120] : m.includes('log') ? [100, 70, 40] : /fence|hedge/.test(m) ? [90, 60, 30] : /well|stall|cart|lantern|banner|barrel/.test(m) ? [230, 200, 60] : null;
    if (!col) return;
    for (const arr of Object.values(lay.chunks) as number[][])
      for (let i = 0; i < arr.length; i += 12) if (arr[i] === mi) {
        const cx = sx(arr[i + 1]), cy = sz(arr[i + 2]);
        const k = Math.max(1, Math.round(ppu / 4));
        for (let a = -k; a <= k; a++) for (let c = -k; c <= k; c++) put(cx + a, cy + c, col[0], col[1], col[2]);
      }
  });
}
// grid: every 50 units (every 5 when cropped small)
const step = crop[2] - crop[0] <= 80 ? 5 : 50;
for (let g = -150; g <= 150; g += step) {
  for (let k = 0; k < N; k++) put(sx(g), k, 255, 255, 255);
  for (let k = 0; k < W; k++) put(k, sz(g), 255, 255, 255);
}
const png = new PNG({ width: W, height: N });
for (let i = 0; i < W * N; i++) {
  png.data[i * 4] = img[i * 3]; png.data[i * 4 + 1] = img[i * 3 + 1]; png.data[i * 4 + 2] = img[i * 3 + 2]; png.data[i * 4 + 3] = 255;
}
writeFileSync(out, PNG.sync.write(png));
console.log(`height range ${minH.toFixed(2)} .. ${maxH.toFixed(2)}  ->  ${out}`);
