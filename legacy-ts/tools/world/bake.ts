// Build-time world bake: theme placement rules -> per-chunk instance lists.
//   npm run world   (also runs automatically before `dev` and `build`)
// Output: public/world/<name>.json, loaded by the runtime chunk system.
import { mkdirSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import themes from '../../src/data/themes.json' with { type: 'json' };
import world from '../../src/data/world.json' with { type: 'json' };
import campsJson from '../../src/data/camps.json' with { type: 'json' };
import villageJson from '../../src/data/village.json' with { type: 'json' };
import colliderJson from '../../src/data/colliders.json' with { type: 'json' };
import { bakeColliders, bridgeRailBoxes, type ColliderDefs } from '../../src/world/colliders';
import { generateLayout, packLayout, VILLAGE_STATES, villageInstances, type LayoutTheme, type VillageLayoutDef } from '../../src/world/layout';
import { Terrain, type TerrainDef } from '../../src/world/terrain';
import { nodeClearings } from '../../src/sim/nodes';
import { bakeClearings } from './clearings';

const ROOT = resolve(import.meta.dirname, '../..');
const OUT = join(ROOT, 'public/world');
mkdirSync(OUT, { recursive: true });

const theme = (themes as unknown as Record<string, LayoutTheme>)[world.theme];
const terrain = new Terrain(world.terrain as unknown as TerrainDef);
// Enemy camps and gathering nodes (Aşama 14, R5/R6) stay free of trees / bushes / rocks (grass and flowers may grow there).
const campClearings = bakeClearings(campsJson, nodeClearings());
// The starting village (2d): its own layout, baked once per look (clean / ruined).
const village = { x: world.village.x, z: world.village.z, r: world.village.r, layout: villageJson as unknown as VillageLayoutDef };
const jobs = [
  { name: 'meadow', mul: 1, uniformHalf: 0, halfSize: world.halfSize, walkHalf: world.walkHalf ?? world.halfSize, clearings: campClearings, village },
  // Temporary stress-test world (2a decision gate, adapted to the 2b terrain):
  // the same terrain (hills, roads, river, bridge) but 3x the scatter density,
  // played inside |x|,|z| <= 100 so the auto-running golem keeps crossing into
  // unloaded chunks.
  // No camp clearings here: the stress world stays identical so measurements compare.
  { name: 'meadow_stress', mul: 3, uniformHalf: 100, halfSize: 100, walkHalf: 100, clearings: [] as typeof campClearings, village: undefined },
];
for (const j of jobs) {
  const { instances, glows, extraBoxes } = generateLayout(theme, terrain, { halfSize: j.halfSize, seed: 1337, mul: j.mul, uniformHalf: j.uniformHalf, clearings: j.clearings, village: j.village });
  const colliders = bakeColliders(instances, colliderJson.models as unknown as ColliderDefs, [...extraBoxes, ...bridgeRailBoxes(terrain.bridges)], j.walkHalf);
  let states;
  if (j.village) {
    const vi = villageInstances(j.village, terrain, 1337);
    states = Object.fromEntries(
      VILLAGE_STATES.map((s) => [
        s,
        {
          ...vi[s],
          colliders: bakeColliders(vi[s].instances, colliderJson.models as unknown as ColliderDefs, [], j.walkHalf),
          // Aşama 15 (staged repair): colliders per village.json item.
          itemColliders: villageJson.items.map((_, item) => bakeColliders(vi[s].instances.filter((it) => it.item === item), colliderJson.models as unknown as ColliderDefs, [], j.walkHalf)),
        },
      ]),
    ) as Parameters<typeof packLayout>[6];
  }
  const layout = packLayout(instances, glows, terrain.def.ponds, colliders, world.chunkSize, j.halfSize, states);
  const json = JSON.stringify(layout);
  writeFileSync(join(OUT, `${j.name}.json`), json);
  console.log(`world/${j.name}.json  ${layout.stats.instances} instances in ${layout.stats.chunks} chunks, ${colliders.circles.length / 3} circles + ${colliders.boxes.length / 6} boxes  ${(json.length / 1024).toFixed(0)} KB`);
}
