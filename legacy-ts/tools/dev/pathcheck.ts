// Path check helper (Aşama 16): does a walk (village-relative points "x,z;x,z;...") cross statics (ruined or repaired look)?
//   npx tsx tools/dev/pathcheck.ts "-5.77,0.61;-4.27,0.45"
import { readFileSync } from 'node:fs';
import { StaticGrid } from '../../src/sim/collision';
import { VILLAGES } from '../../src/sim/data';
import { pathHits } from '../../src/game/villagers';
import { villageMix, type WorldLayout } from '../../src/world/layout';
const base = JSON.parse(readFileSync(new URL('../../public/world/meadow.json', import.meta.url), 'utf8')) as WorldLayout;
const v = VILLAGES[0];
const grids = [false, true].map((rep) => new StaticGrid(villageMix(base, () => rep).colliders));
const pts = (process.argv[2] ?? '').split(';').filter(Boolean).map((p) => p.split(',').map(Number) as [number, number]);
for (const g of grids) console.log(pathHits(pts, (x, z) => g.hits(v.x + x, v.z + z, 0.25)).slice(0, 8).join(' ') || 'ok');
