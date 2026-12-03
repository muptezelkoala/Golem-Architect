// Debug top-down map of the terrain (and optionally the baked layout):
//   npx tsx tools/world/map.ts out.png [ppu] [layout.json]
// Brightness = height, brown = road, blue = water, green dots = trees, grey = rocks.
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import world from '../../src/data/world.json' with { type: 'json' };
import { Terrain, type TerrainDef } from '../../src/world/terrain';

const out = process.argv[2] ?? 'map.png';
const ppu = Number(process.argv[3] ?? 4);
const t = new Terrain(world.terrain as unknown as TerrainDef);
const H = world.halfSize + 12;
const N = Math.round(H * 2 * ppu);
const img = Buffer.alloc(N * N * 3);
const put = (px: number, py: number, r: number, g: number, b: number) => {
  if (px < 0 || py < 0 || px >= N || py >= N) return;
  const i = (py * N + px) * 3;
  img[i] = r; img[i + 1] = g; img[i + 2] = b;
};
let minH = 9, maxH = -9;
for (let py = 0; py < N; py++)
  for (let px = 0; px < N; px++) {
    const x = (px / ppu) - H, z = (py / ppu) - H;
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
  put(Math.round((br.x + br.dx * u - br.dz * v + H) * ppu), Math.round((br.z + br.dz * u + br.dx * v + H) * ppu), 120, 80, 40);
if (process.argv[4]) {
  const lay = JSON.parse(readFileSync(process.argv[4], 'utf8'));
  lay.models.forEach((m: string, mi: number) => {
    const col = m.includes('tree') ? [40, 110, 50] : m.includes('stone') || m.includes('house') ? [110, 110, 120] : m.includes('log') ? [100, 70, 40] : null;
    if (!col) return;
    for (const arr of Object.values(lay.chunks) as number[][])
      for (let i = 0; i < arr.length; i += 12) if (arr[i] === mi) {
        const cx = Math.round((arr[i + 1] + H) * ppu), cy = Math.round((arr[i + 2] + H) * ppu);
        for (let a = -1; a <= 1; a++) for (let c = -1; c <= 1; c++) put(cx + a, cy + c, col[0], col[1], col[2]);
      }
  });
}
// grid every 50 units
for (let g = -150; g <= 150; g += 50) for (let k = 0; k < N; k++) { put(Math.round((g + H) * ppu), k, 255, 255, 255); put(k, Math.round((g + H) * ppu), 255, 255, 255); }
const ppm = out.replace(/\.png$/, '.ppm');
writeFileSync(ppm, Buffer.concat([Buffer.from(`P6\n${N} ${N}\n255\n`), img]));
execFileSync('convert', [ppm, out]);
console.log(`height range ${minH.toFixed(2)} .. ${maxH.toFixed(2)}  ->  ${out}`);
