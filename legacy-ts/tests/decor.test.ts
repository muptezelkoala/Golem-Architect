// Aşama 20: decor density from themes.json decorKeep (ground 50 % less, trees 25 % less), colliders / clearings / roads untouched,
// deterministic. Also: the golem hit-flash never stays on during a pause (pink golem), and bundled SVG icons are in sync.
import { readFileSync, readdirSync } from 'node:fs';
import themes from '../src/data/themes.json';
import world from '../src/data/world.json';
import campsJson from '../src/data/camps.json';
import villageJson from '../src/data/village.json';
import { TERRAIN, CAMPS } from '../src/sim/data';
import { nodeClearings, NODES, NODES_DATA } from '../src/sim/nodes';
import { bakeClearings } from '../tools/world/clearings';
import { generateLayout, isTreeId, keepIndex, type LayoutTheme, type VillageLayoutDef } from '../src/world/layout';
import { HitFlash, FLASH_STRENGTH } from '../src/render/golem/hitFlash';
import { PHOSPHOR } from '../src/ui/phosphorIcons';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} decor: ${m}`);
  if (!c) bad++;
};

const theme = (themes as unknown as Record<string, LayoutTheme>)[world.theme];
const village = { x: world.village.x, z: world.village.z, r: world.village.r, layout: villageJson as unknown as VillageLayoutDef };
const clearings = bakeClearings(campsJson, nodeClearings());
const gen = (t: LayoutTheme) => generateLayout(t, TERRAIN, { halfSize: world.halfSize, seed: 1337, mul: 1, uniformHalf: 0, clearings, village }).instances;

const keepCfg = theme.decorKeep!;
ok(!!keepCfg && keepCfg.tree === 0.75 && keepCfg.ground === 0.5, `oranlar JSON parametresi: ağaç ${keepCfg?.tree}, zemin ${keepCfg?.ground}`);
const before = gen({ ...theme, decorKeep: { tree: 1, ground: 1 } });
const after = gen(theme);
const count = (a: typeof before, tree: boolean) => a.filter((t) => isTreeId(t.model) === tree).length;
const [bt, bg, at, ag] = [count(before, true), count(before, false), count(after, true), count(after, false)];
console.log(`decor sayıları: ağaç ${bt} -> ${at} (${((at / bt - 1) * 100).toFixed(1)} %), zemin ${bg} -> ${ag} (${((ag / bg - 1) * 100).toFixed(1)} %)`);
ok(Math.abs(at / bt - 0.75) < 0.03, `ağaçlar ≈ %25 az (${bt} -> ${at})`);
ok(Math.abs(ag / bg - 0.5) < 0.03, `zemin dekoru ≈ %50 az (${bg} -> ${ag})`);
// every kept instance exists unchanged in the full layout (thinning only removes; rng stream untouched)
const key = (t: { model: string; x: number; z: number }) => `${t.model}|${t.x}|${t.z}`;
const all = new Set(before.map(key));
ok(after.every((t) => all.has(key(t))), 'kalan her nesne tam yerleşimde aynı yerde (yalnız seyreltme, rng akışı değişmedi)');
ok(JSON.stringify(gen(theme).slice(0, 300)) === JSON.stringify(after.slice(0, 300)) && gen(theme).length === after.length, 'seyreltmeli yerleşim deterministik');
// clearings: nothing blocking inside node / camp clearings, nothing on roads
const blocking = after.filter((t) => /tree|bush|stone_large|stump|log/.test(t.model));
const inNode = blocking.filter((t) => NODES.some((x) => Math.hypot(t.x - x.x, t.z - x.z) < NODES_DATA.clearing)).length;
const inCamp = blocking.filter((t) => CAMPS.camps.some((c) => Math.hypot(t.x - c.x, t.z - c.z) < c.spread + (c.clearing ?? CAMPS.defaults.clearing))).length;
ok(inNode === 0 && inCamp === 0, `düğüm / kamp açıklıkları aynı (içeride ${inNode} / ${inCamp} engel)`);
const roadHits = (a: typeof before) => a.filter((t) => { const r = TERRAIN.roadDistance(t.x, t.z); return r.d < r.halfW; }).length;
ok(roadHits(after) <= roadHits(before), `yollar etkilenmedi: yol üstü nesne ${roadHits(before)} -> ${roadHits(after)} (yalnız azalabilir; kapı/taş yol sonu nesneleri)`);
ok([0, 1, 2, 3, 4, 5, 6, 7, 8, 9].map((i) => keepIndex(i, 0.5)).filter(Boolean).length === 5 && [...Array(100).keys()].filter((i) => keepIndex(i, 0.75)).length === 75, 'seyreltme: eşit aralıklı, tam oran');

// pink golem: a hit flash must not outlive the frame it was drawn in when time stops (dialog / window = dt 0)
{
  const f = new HitFlash();
  f.trigger();
  ok(f.step(1 / 60) === FLASH_STRENGTH, 'vuruş flaşı oynarken açık');
  f.trigger();
  ok(f.step(0) === 0 && f.step(0) === 0, 'diyalog/pencere (dt=0): flaş sıfırlanır, golem rengi varsayılan');
  f.trigger();
  let n = 0;
  while (f.step(1 / 60) > 0 && n < 100) n++;
  ok(n > 0 && n < 12, `flaş ~0,12 sn sürer (${n} kare)`);
  f.trigger();
  f.clear();
  ok(f.step(1 / 60) === 0, 'revive/reset flaşı temizler');
}

// bundled icons: generated module = the SVG files
{
  const dir = new URL('../src/assets/icons/phosphor/', import.meta.url);
  const files = readdirSync(dir).filter((f) => f.endsWith('.svg'));
  ok(files.length === 5 && files.every((f) => PHOSPHOR[f.replace(/\.svg$/, '')] === readFileSync(new URL(f, dir), 'utf8').trim()), `5 SVG dosyası phosphorIcons.ts ile eşit (npm run icons)`);
  ok(readFileSync(new URL('../docs/LICENSE-phosphor-icons.txt', import.meta.url), 'utf8').includes('MIT License'), 'lisans dosyası docs/ altında');
}
if (bad) process.exit(1);
