// World golden data for the Godot port (Aşama 22): the TS world generation, summarised, so the
// Godot headless test (godot/tests/test_world_golden.gd) can check it builds the same world from the same seed.
//   npx tsx tools/dev/world-golden.ts        -> docs/golden/world.json + docs/golden/rng.json
// Reads only src/ (TS code unchanged). Same composition as tools/world/bake.ts (meadow) + World.spawnCamps homes.
import { mkdirSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import themes from '../../src/data/themes.json' with { type: 'json' };
import world from '../../src/data/world.json' with { type: 'json' };
import campsJson from '../../src/data/camps.json' with { type: 'json' };
import villageJson from '../../src/data/village.json' with { type: 'json' };
import villagesJson from '../../src/data/villages.json' with { type: 'json' };
import npcsJson from '../../src/data/npcs.json' with { type: 'json' };
import enemiesJson from '../../src/data/enemies.json' with { type: 'json' };
import colliderJson from '../../src/data/colliders.json' with { type: 'json' };
import { bakeColliders, bridgeRailBoxes, type ColliderDefs } from '../../src/world/colliders';
import { generateLayout, isTreeId, villageInstances, type Instance, type LayoutTheme, type VillageLayoutDef } from '../../src/world/layout';
import { Terrain, type TerrainDef } from '../../src/world/terrain';
import { hash2, noise2 } from '../../src/world/noise';
import { nodeClearings, NODES } from '../../src/sim/nodes';
import { Rng } from '../../src/sim/rng';
import { StaticGrid } from '../../src/sim/collision';
import { bakeClearings } from '../world/clearings';

const ROOT = resolve(import.meta.dirname, '../..');
const OUT = join(ROOT, 'docs/golden');
mkdirSync(OUT, { recursive: true });

const SEEDS = [1337, 4242];
const defs = colliderJson.models as unknown as ColliderDefs;
const theme = (themes as unknown as Record<string, LayoutTheme>)[world.theme];
const terrain = new Terrain(world.terrain as unknown as TerrainDef);
const walkHalf = world.walkHalf ?? world.halfSize;
const village = { x: world.village.x, z: world.village.z, r: world.village.r, layout: villageJson as unknown as VillageLayoutDef };

/** Per-model sums (order-independent checksum of every instance). */
function modelSums(list: Instance[]) {
  const m: Record<string, { n: number; x: number; z: number; y: number; rot: number; scale: number; rank: number }> = {};
  for (const it of list) {
    const s = (m[it.model] ??= { n: 0, x: 0, z: 0, y: 0, rot: 0, scale: 0, rank: 0 });
    s.n++, (s.x += it.x), (s.z += it.z), (s.y += it.y), (s.rot += it.rotY), (s.scale += it.scale), (s.rank += it.rank);
  }
  return m;
}

function worldFor(seed: number) {
  const clearings = bakeClearings(campsJson, nodeClearings());
  const { instances, glows, extraBoxes } = generateLayout(theme, terrain, { halfSize: world.halfSize, seed, mul: 1, uniformHalf: 0, clearings, village });
  const colliders = bakeColliders(instances, defs, [...extraBoxes, ...bridgeRailBoxes(terrain.bridges)], walkHalf);
  const vi = villageInstances(village, terrain, seed);
  const ruinedCol = bakeColliders(vi.ruined.instances, defs, [], walkHalf);
  // New game (village invaded): base + ruined village colliders, as Game sets them before spawnCamps.
  const grid = new StaticGrid({ circles: [...colliders.circles, ...ruinedCol.circles], boxes: [...colliders.boxes, ...ruinedCol.boxes] });
  const nearestDry = (x: number, z: number, r: number) => {
    const dry = (px: number, pz: number) => !terrain.isWater(px, pz) && !grid.hits(px, pz, r);
    if (dry(x, z)) return { x, z };
    for (let ring = 1; ring <= 20; ring++)
      for (let k = 0; k < 16; k++) {
        const a = (k / 16) * Math.PI * 2;
        const px = x + Math.cos(a) * ring, pz = z + Math.sin(a) * ring;
        if (Math.abs(px) < walkHalf - r && Math.abs(pz) < walkHalf - r && dry(px, pz)) return { x: px, z: pz };
      }
    return { x, z };
  };
  const q = (v: number) => Math.round(v * 10000) / 10000;
  const enemies = enemiesJson as unknown as Record<string, { radius?: number }>;
  const camps = campsJson.camps.map((def) => {
    const total = def.members.reduce((n, m) => n + m.count, 0);
    const slots: { enemy: string; x: number; z: number }[] = [];
    for (const m of def.members)
      for (let i = 0; i < m.count; i++) {
        const a = (slots.length / Math.max(1, total)) * Math.PI * 2;
        const r = enemies[m.enemy]?.radius ?? 0.5;
        const home = nearestDry(def.x + Math.cos(a) * def.spread, def.z + Math.sin(a) * def.spread, r);
        slots.push({ enemy: m.enemy, x: q(home.x), z: q(home.z) });
      }
    return { id: def.id, x: def.x, z: def.z, slots };
  });
  const trees = instances.filter((it) => isTreeId(it.model)).map((it) => [it.model, it.x, it.z, it.y, it.rotY, it.scale]);
  return {
    seed,
    counts: {
      instances: instances.length,
      trees: trees.length,
      glows: glows.length,
      circles: colliders.circles.length / 3,
      boxes: colliders.boxes.length / 6,
      villageClean: vi.clean.instances.length,
      villageRuined: vi.ruined.instances.length,
      ruinedCircles: ruinedCol.circles.length / 3,
      ruinedBoxes: ruinedCol.boxes.length / 6,
    },
    models: modelSums(instances),
    trees,
    first: instances.slice(0, 40).map((it) => [it.model, it.x, it.z, it.y, it.rotY, it.tiltX, it.tiltZ, it.scale, it.bright, it.warm, it.shadow, it.rank]),
    village: vi.ruined.instances.map((it) => [it.model, it.x, it.z, it.y, it.rotY, it.scale]),
    collidersSum: {
      circles: colliders.circles.reduce((a, b) => a + b, 0),
      boxes: colliders.boxes.reduce((a, b) => a + b, 0),
    },
    camps,
  };
}

const vdef = villagesJson.villages[0];
const golden = {
  _doc: 'Aşama 22: TS dünya üretimi özeti (tools/dev/world-golden.ts). Godot testi aynı veriden aynısını üretmeli (tolerans 1e-4).',
  terrainSeed: world.terrain.seed,
  bridges: terrain.bridges.map((b) => ({ x: b.x, z: b.z, dx: b.dx, dz: b.dz, halfLen: b.halfLen, halfWid: b.halfWid, deckY: b.deckY, road: b.roadId })),
  roads: terrain.roads.map((r) => ({ id: r.id, points: r.xs.length, length: r.length })),
  rivers: terrain.rivers.map((r) => ({ id: r.id, points: r.xs.length, length: r.length })),
  heights: (() => {
    const out: number[][] = [];
    for (let z = -150; z <= 150; z += 10) for (let x = -150; x <= 150; x += 10) {
      const s = terrain.sample(x + 0.37, z - 0.21);
      out.push([x + 0.37, z - 0.21, s.h, s.path, s.wet]);
    }
    return out;
  })(),
  nodes: NODES.map((n) => [n.id, n.type, n.x, n.z, n.rot]),
  npcs: npcsJson.npcs.map((n) => {
    const v = villagesJson.villages.find((q) => q.id === n.village)!;
    return [n.id, v.x + n.x, v.z + n.z];
  }),
  well: { x: vdef.x + vdef.well.x, z: vdef.z + vdef.well.z, radius: vdef.well.radius },
  spawn: { x: vdef.x + vdef.outsideSpawn.x, z: vdef.z + vdef.outsideSpawn.z },
  worlds: SEEDS.map(worldFor),
};
writeFileSync(join(OUT, 'world.json'), JSON.stringify(golden));

// RNG + noise golden: mulberry32 raw 32-bit outputs (exact integers) and hash/noise samples.
const seq = (seed: number, n: number) => {
  const r = new Rng(seed);
  const out: number[] = [];
  for (let i = 0; i < n; i++) out.push(Math.round(r.next() * 4294967296));
  return out;
};
const rngGolden = {
  _doc: 'Aşama 22: mulberry32 (src/sim/rng.ts) ham 32-bit çıktılar (next()·2^32) ve son durum; hash2/noise2 örnekleri.',
  seqs: [1, 1337, -1640531527, 0x7fffffff].map((seed) => {
    const n = seed === 1 ? 10000 : 1000;
    const r = new Rng(seed);
    for (let i = 0; i < n; i++) r.next();
    return { seed, n, values: seq(seed, n), endState: r.state };
  }),
  hash: [[0, 0, 0], [1, 2, 3], [-5, 7, 11], [123456, -654321, 7], [-1, -1, -1]].map(([x, y, s]) => [x, y, s, hash2(x, y, s)]),
  noise: [[0.5, 0.5, 0], [12.34, -56.78, 7], [-3.3, 9.9, 8], [100.01, 200.02, 1]].map(([x, y, s]) => [x, y, s, noise2(x, y, s)]),
};
writeFileSync(join(OUT, 'rng.json'), JSON.stringify(rngGolden));
console.log(`docs/golden/world.json: ${golden.worlds.map((w) => `seed ${w.seed}: ${w.counts.instances} inst, ${w.counts.trees} trees`).join('; ')}, ${golden.nodes.length} nodes; docs/golden/rng.json`);
