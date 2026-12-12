// R6 diagnosis (Aşama 14): do trees hide creatures? Numbers only.
//   npx tsx tools/world/treediag.ts [--noclear]   (--noclear: without the node clearings, i.e. the layout before Aşama 14)
// For the baked meadow layout (same call as tools/world/bake.ts): tree trunk colliders (sim), trees around each camp
// and node, and the share of creature / golem positions whose body is covered by a tree crown from the isometric
// camera (crown = sphere from the model bounds; body point 1.0 u above the ground).
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { MeshoptDecoder } from 'three/examples/jsm/libs/meshopt_decoder.module.js';
import themes from '../../src/data/themes.json' with { type: 'json' };
import world from '../../src/data/world.json' with { type: 'json' };
import campsJson from '../../src/data/camps.json' with { type: 'json' };
import villageJson from '../../src/data/village.json' with { type: 'json' };
import colliderJson from '../../src/data/colliders.json' with { type: 'json' };
import { generateLayout, type LayoutTheme, type VillageLayoutDef } from '../../src/world/layout';
import { Terrain, type TerrainDef } from '../../src/world/terrain';
import { Rng } from '../../src/sim/rng';
import { NODES, nodeClearings } from '../../src/sim/nodes';
import { bakeClearings } from './clearings';

const ROOT = resolve(import.meta.dirname, '../..');
const noClear = process.argv.includes('--noclear');

// Tree model bounds (unit scale): crown sphere.
const bounds = new Map<string, { h: number; r: number }>();
const buf = readFileSync(resolve(ROOT, 'public/models/decor_nature.glb'));
const ab = buf.buffer.slice(buf.byteOffset, buf.byteOffset + buf.byteLength) as ArrayBuffer;
await new Promise<void>((ok, bad) =>
  new GLTFLoader().setMeshoptDecoder(MeshoptDecoder).parse(ab, '', (g) => {
    g.scene.updateMatrixWorld(true);
    for (const n of g.scene.children) {
      if (!/tree/.test(n.name)) continue;
      const b = new THREE.Box3().setFromObject(n);
      bounds.set(n.name, { h: b.max.y, r: Math.max(b.max.x - b.min.x, b.max.z - b.min.z) / 2 });
    }
    ok();
  }, bad),
);

const theme = (themes as unknown as Record<string, LayoutTheme>)[world.theme];
const terrain = new Terrain(world.terrain as unknown as TerrainDef);
const village = { x: world.village.x, z: world.village.z, r: world.village.r, layout: villageJson as unknown as VillageLayoutDef };
const clearings = noClear ? bakeClearings(campsJson, []) : bakeClearings(campsJson, nodeClearings());
const { instances } = generateLayout(theme, terrain, { halfSize: world.halfSize, seed: 1337, mul: 1, uniformHalf: 0, clearings, village });
const trees = instances.filter((i) => bounds.has(i.model));
const cols = colliderJson.models as unknown as Record<string, { circle?: number[] }[]>;

// Isometric view direction (IsoCamera: yaw 45°, pitch atan(1/√2)), target -> camera.
const pitch = Math.atan(1 / Math.SQRT2);
const d = new THREE.Vector3(Math.sin(Math.PI / 4) * Math.cos(pitch), Math.sin(pitch), Math.cos(Math.PI / 4) * Math.cos(pitch));
const crowns = trees.map((t) => {
  const b = bounds.get(t.model)!;
  return { x: t.x, y: t.y + b.h * t.scale * 0.62, z: t.z, r: b.r * t.scale * 0.9 };
});
const v = new THREE.Vector3();
/** Body point (x, ground + 1, z) covered by a crown in front of it. */
function covered(x: number, z: number): boolean {
  const y = terrain.heightAt(x, z) + 1.0;
  for (const c of crowns) {
    if (Math.abs(c.x - x) > 14 || Math.abs(c.z - z) > 14) continue;
    v.set(c.x - x, c.y - y, c.z - z);
    const along = v.dot(d);
    if (along <= 0) continue; // behind the body
    const perp2 = v.lengthSq() - along * along;
    if (perp2 < c.r * c.r) return true;
  }
  return false;
}
const rng = new Rng(7);
function share(cx: number, cz: number, r: number, n = 400): number {
  let hit = 0;
  for (let i = 0; i < n; i++) {
    const a = rng.range(0, Math.PI * 2), rr = Math.sqrt(rng.next()) * r;
    if (covered(cx + Math.cos(a) * rr, cz + Math.sin(a) * rr)) hit++;
  }
  return hit / n;
}
const near = (x: number, z: number, r: number) => trees.filter((t) => Math.hypot(t.x - x, t.z - z) < r).length;

const radii = trees.map((t) => (cols[t.model]?.find((c) => c.circle)?.circle?.[2] ?? 0) * t.scale);
const sorted = [...radii].sort((a, b) => a - b);
console.log(`layout: ${noClear ? 'before (no node clearings)' : 'with node clearings'} · trees ${trees.length}`);
console.log(`trunk colliders: ${radii.filter((r) => r > 0).length}/${trees.length} trees · radius min ${sorted[0].toFixed(2)} med ${sorted[sorted.length >> 1].toFixed(2)} max ${sorted[sorted.length - 1].toFixed(2)} u (sim: every body, static radius = body × 0.7)`);
const def = campsJson.defaults as { clearing: number; leash: number };
for (const c of campsJson.camps as { id: string; x: number; z: number; spread: number; clearing?: number; leash?: number }[]) {
  const cr = c.spread + (c.clearing ?? def.clearing);
  const leash = c.leash ?? def.leash;
  console.log(`camp ${c.id}: clearing r ${cr} · trees <${cr} ${near(c.x, c.z, cr)} · <${cr + 4} ${near(c.x, c.z, cr + 4)} · <${leash} (leash) ${near(c.x, c.z, leash)} · covered: fight area r ${c.spread + 4} ${(share(c.x, c.z, c.spread + 4) * 100).toFixed(1)}% · leash area ${(share(c.x, c.z, leash) * 100).toFixed(1)}%`);
}
let nodeTrees = 0, nodeCov = 0;
for (const n of NODES) {
  nodeTrees += near(n.x, n.z, 3.5);
  nodeCov += share(n.x, n.z, 2, 50);
}
console.log(`nodes (${NODES.length}): trees <3.5 u ${nodeTrees} · covered within 2 u ${((nodeCov / NODES.length) * 100).toFixed(1)}%`);
console.log(`golem, play area r 70: covered ${(share(0, 0, 70, 3000) * 100).toFixed(1)}% · r 40 ${(share(0, 0, 40, 2000) * 100).toFixed(1)}%`);
