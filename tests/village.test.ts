// Village layout (2d): models exist, both looks baked, roads and the square stay walkable in both looks, save keeps the look.
import { readFileSync } from 'node:fs';
import manifest from '../tools/assets/manifest.json' with { type: 'json' };
import village from '../src/data/village.json' with { type: 'json' };
import colliderJson from '../src/data/colliders.json' with { type: 'json' };
import { TERRAIN, WORLD } from '../src/sim/data';
import { World } from '../src/sim/World';
import { applyVillageState, VILLAGE_STATES, type VillageLayoutDef, type WorldLayout } from '../src/world/layout';
import { makeSave, parseSave } from '../src/save/save';
import { DEFAULT_LOADOUT } from '../src/sim/data';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} village: ${m}`);
  if (!c) bad++;
};

const V = village as unknown as VillageLayoutDef;
const known = new Set<string>();
for (const p of manifest.zipPacks) {
  for (const m of p.models) known.add(m.id);
  for (const pf of (p as { prefabs?: { id: string }[] }).prefabs ?? []) known.add(pf.id);
}
const used = new Set<string>();
for (const it of V.items) {
  if (it.only !== 'ruined') used.add(it.model);
  if (it.only !== 'clean') {
    const r = it.ruin === undefined ? V.ruinOf[it.model] ?? it.model : it.ruin;
    if (r) used.add(r);
  }
}
const missing = [...used].filter((m) => !known.has(m));
ok(missing.length === 0, `every village model is in the asset manifest${missing.length ? ` (missing ${missing.join(', ')})` : ''}`);
const solid = [...used].filter((m) => /house|well|stall_(green|red|ruin)|cart/.test(m) && !(colliderJson.models as Record<string, unknown>)[m]);
ok(solid.length === 0, `houses / well / stalls / carts collide${solid.length ? ` (no collider: ${solid.join(', ')})` : ''}`);
const houses = V.items.filter((i) => i.model.startsWith('k_house')).length;
const structures = houses + V.items.filter((i) => /k_well|k_stall_(green|red)/.test(i.model)).length;
ok(structures >= 8 && structures <= 12, `${structures} structures (${houses} houses + well + market), target 8-10`);
ok(V.items.filter((i) => i.model.startsWith('k_house')).every((i) => Math.hypot(i.x, i.z) <= WORLD.village.r), `houses within the village radius (${WORLD.village.r} u)`);
ok(V.items.every((i) => Math.hypot(i.x, i.z) <= WORLD.village.r + 5), 'gardens / fences within radius + 5');

const base = JSON.parse(readFileSync('public/world/meadow.json', 'utf8')) as WorldLayout;
ok(!!base.states?.clean && !!base.states?.ruined, 'baked layout has both looks');
const count = (l: WorldLayout, re: RegExp) => Object.values(l.chunks).reduce((n, a) => { for (let i = 0; i < a.length; i += 12) if (re.test(l.models[a[i]])) n++; return n; }, 0);
const clean = applyVillageState(base, 'clean'), ruined = applyVillageState(base, 'ruined');
ok(count(clean, /^k_house_[a-z]+$/) === houses && count(clean, /_ruin$/) === 0, `clean look: ${houses} intact houses, no ruins`);
ok(count(ruined, /^k_house_[a-z]+_ruin$/) === houses && count(ruined, /^k_house_[a-z]+$/) === 0, `ruined look: ${houses} ruined houses, none intact`);
const lanterns = V.items.filter((i) => i.glow).length;
ok(clean.glows.length === base.glows.length + lanterns && ruined.glows.length === base.glows.length, `lanterns glow only when clean (${lanterns})`);
ok(base.glows.every((g) => Math.hypot(g.x - WORLD.village.x, g.z - WORLD.village.z) > WORLD.village.r + 3), 'no old village placements left in the base layout');

// walkable: every road lane through the village and a ring around the well, in both looks
for (const s of VILLAGE_STATES) {
  const w = new World(1);
  w.setColliders(applyVillageState(base, s).colliders);
  let blocked = 0, total = 0;
  for (const road of TERRAIN.roads)
    for (let i = 0; i < road.xs.length; i++) {
      const x = road.xs[i], z = road.zs[i];
      if (Math.hypot(x - WORLD.village.x, z - WORLD.village.z) > WORLD.village.r + 4) continue;
      const j = Math.min(road.xs.length - 1, i + 1), k = Math.max(0, i - 1);
      const tx = road.xs[j] - road.xs[k], tz = road.zs[j] - road.zs[k], tl = Math.hypot(tx, tz) || 1;
      for (const off of [-0.9, 0, 0.9]) {
        total++;
        if (w.statics!.hits(x - (tz / tl) * off, z + (tx / tl) * off, 0.6 * 0.7)) blocked++;
      }
    }
  ok(blocked === 0 && total > 20, `${s}: roads through the village are clear (${total} lane points)`);
  let ring = 0;
  for (let a = 0; a < 32; a++) if (w.statics!.hits(WORLD.village.x + Math.sin(a / 5.09) * 4.5, WORLD.village.z + Math.cos(a / 5.09) * 4.5, 0.42)) ring++;
  ok(ring <= 4, `${s}: the square around the well is open (${ring}/32 ring points blocked)`);
  ok(!w.statics!.hits(WORLD.respawn.x, WORLD.respawn.z, 0.6) && !TERRAIN.isWater(WORLD.respawn.x, WORLD.respawn.z), `${s}: respawn point is free`);
}

// save keeps the look; old v1 saves without it read as clean
{
  const g = { level: 2, xp: 5, loadout: DEFAULT_LOADOUT, x: 1, z: 2 };
  ok(parseSave(JSON.stringify(makeSave(g, 'ruined')))!.world.village === 'ruined', 'save keeps the village look');
  const old = JSON.parse(JSON.stringify(makeSave(g)));
  delete old.world;
  ok(parseSave(JSON.stringify(old))!.world.village === 'clean', 'older v1 save without it -> clean');
  ok(parseSave(JSON.stringify({ ...old, world: { village: 'burnt' } }))!.world.village === 'clean', 'unknown look -> clean');
}

if (bad) process.exit(1);
console.log('village: ok');
