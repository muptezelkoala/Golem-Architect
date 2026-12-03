// Build-time world bake: theme placement rules -> per-chunk instance lists.
//   npm run world   (also runs automatically before `dev` and `build`)
// Output: public/world/<name>.json, loaded by the runtime chunk system.
import { mkdirSync, writeFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import themes from '../../src/data/themes.json' with { type: 'json' };
import world from '../../src/data/world.json' with { type: 'json' };
import { generateLayout, packLayout, type LayoutTheme } from '../../src/world/layout';

const ROOT = resolve(import.meta.dirname, '../..');
const OUT = join(ROOT, 'public/world');
mkdirSync(OUT, { recursive: true });

const theme = (themes as unknown as Record<string, LayoutTheme>)[world.theme];
const jobs = [
  { name: 'meadow', mul: 1, uniformHalf: 0, halfSize: world.halfSize },
  // Temporary stress-test world (2a decision gate): 3x the scatter density,
  // 200x200 so the auto-running golem keeps crossing into unloaded chunks.
  { name: 'meadow_stress', mul: 3, uniformHalf: 100, halfSize: 100 },
];
for (const j of jobs) {
  const { instances, glows } = generateLayout(theme, 1337, j.mul, j.uniformHalf);
  const layout = packLayout(instances, glows, theme.water ?? [], world.chunkSize, j.halfSize);
  const json = JSON.stringify(layout);
  writeFileSync(join(OUT, `${j.name}.json`), json);
  console.log(`world/${j.name}.json  ${layout.stats.instances} instances in ${layout.stats.chunks} chunks  ${(json.length / 1024).toFixed(0)} KB`);
}
