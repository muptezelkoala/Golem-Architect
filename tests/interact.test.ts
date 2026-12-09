// Villages (5d): interaction range, craft station opens the craft panel and
// gates the Craft command, safe zone keeps enemies out (AI leash), village
// look kept in the save, old saves still load.
import village from '../src/data/village.json' with { type: 'json' };
import { DEFAULT_LOADOUT, INTERACTABLES, MATERIALS, RECIPES, VILLAGES, VILLAGE_PROGRESS, WORLD } from '../src/sim/data';
import { nearestInteractable, PLACED, placeInteractables, runInteraction, safeZonesOf, villageAt, zoneAt } from '../src/sim/interact';
import { World } from '../src/sim/World';
import { makeSave, parseSave, SAVE_VERSION } from '../src/save/save';
import { CraftPanel } from '../src/ui/CraftPanel';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} interact: ${m}`);
  if (!c) bad++;
};

const V = VILLAGES[0];
const station = PLACED.find((p) => p.type === 'craftStation')!;

// 0. Data: every village has a station and a safe zone; the station decor sits where the interactable is.
{
  ok(VILLAGES.length >= 1 && VILLAGES.every((v) => v.safeRadius > 0 && VILLAGE_PROGRESS.includes(v.defaultState)), `${VILLAGES.length} village(s) with a safe zone`);
  ok(VILLAGES.every((v) => PLACED.some((p) => p.village === v.id && p.type === 'craftStation' && p.action === 'openCraft')), 'every village has a craft station');
  ok(V.x === WORLD.village.x && V.z === WORLD.village.z, 'starting village = world.json village center');
  const decor = village.items.find((it) => Math.abs(it.x - station.x) < 0.01 && Math.abs(it.z - station.z) < 0.01);
  ok(!!decor && !('only' in decor) && (decor as { ruin?: string }).ruin === decor.model, `station decor (${decor?.model}) at the same spot, in both looks`);
  // Generic per village: a second village places its own station relative to its own center.
  const two = placeInteractables([...INTERACTABLES, { ...INTERACTABLES[0], id: 'b_craft', village: 'b' }], new Map([...VILLAGES.map((v) => [v.id, v] as const), ['b', { ...V, id: 'b', x: -40, z: 30 }]]));
  ok(two.length === 2 && two[1].wx === -40 + station.x && two[1].wz === 30 + station.z, 'placement is per village (relative to each center)');
}

// 1. Interaction range.
{
  const r = station.range;
  ok(nearestInteractable(station.wx + r - 0.01, station.wz, PLACED, 'craftStation') === station, 'just inside the range: prompt');
  ok(nearestInteractable(station.wx + r + 0.01, station.wz, PLACED, 'craftStation') === null, 'just outside: no prompt');
  ok(nearestInteractable(V.x + 40, V.z) === null, 'far away: nothing');
  ok(nearestInteractable(station.wx, station.wz, PLACED, 'other') === null, 'type filter');
}

// 2. Station action opens the craft panel (fake host element: no DOM in tests).
{
  const host = { innerHTML: '', querySelectorAll: () => [] } as unknown as HTMLElement;
  const mats: Record<string, number> = {};
  for (const m of MATERIALS) mats[m.id] = 20;
  const panel = new CraftPanel(host, mats, [], () => {}, 'station');
  let opened = '';
  const ran = runInteraction(station, {
    openCraft: (it) => {
      opened = it.id;
      panel.render();
    },
  });
  ok(ran && opened === station.id, 'tapping the prompt runs the station action (openCraft)');
  ok(host.innerHTML.includes('data-craft') && RECIPES.every((r) => host.innerHTML.includes(`data-craft="${r.limb}"`)), 'craft panel rendered with every recipe');
}

// 3. Craft command: only within reach of a station.
{
  const w = new World(3);
  w.interactables = PLACED;
  const r = RECIPES[0];
  const mats = { ...r.cost } as Record<string, number>;
  const p = w.spawnPlayer(DEFAULT_LOADOUT, station.wx + station.range + 2, station.wz, 0, { level: 1, xp: 0 }, [], mats);
  w.step([{ type: 'Craft', entityId: p.id, limbId: r.limb }]);
  ok(w.events.some((e) => e.type === 'crafted' && e.result === 'noStation') && p.inventory!.length === 0, 'out of reach: refused, nothing spent');
  p.pos.x = station.wx + 1;
  w.step([{ type: 'Craft', entityId: p.id, limbId: r.limb }]);
  ok(w.events.some((e) => e.type === 'crafted' && e.result === 'ok') && p.inventory![0] === r.limb && Object.keys(p.materials!).length === 0, 'at the station: crafted, materials spent');
  w.step([{ type: 'Craft', entityId: p.id, limbId: r.limb }]);
  ok(w.events.some((e) => e.type === 'crafted' && e.result === 'materials'), 'same craft rules (missing materials)');
}

// 4. Safe zone: enemies stay out and don't hit a golem inside; outside they do.
{
  const zones = safeZonesOf(VILLAGES);
  ok(zoneAt(zones, V.x, V.z) === 0 && zoneAt(zones, V.x + V.safeRadius + 0.1, V.z) === -1, 'zone test');

  const run = (golemDist: number, ticks = 300) => {
    const w = new World(11);
    w.campSleep = false;
    w.safeZones = zones;
    const p = w.spawnPlayer(DEFAULT_LOADOUT, V.x + golemDist, V.z);
    const hp0 = p.hp;
    const es = ['minion', 'warrior', 'rogue', 'mage'].map((id, i) => {
      const e = w.spawnEnemy(id, V.x + V.safeRadius + 4, V.z - 3 + i * 2);
      e.spawnTicks = 0;
      return e;
    });
    let minD = Infinity;
    for (let t = 0; t < ticks; t++) {
      w.step([]);
      for (const e of es) if (w.isAlive(e)) minD = Math.min(minD, Math.hypot(e.pos.x - V.x, e.pos.z - V.z) - e.radius);
    }
    return { hit: hp0 - p.hp, minD };
  };
  const inside = run(V.safeRadius - 3);
  ok(inside.minD >= V.safeRadius - 0.35, `golem inside: no enemy body enters (closest edge ${inside.minD.toFixed(2)} from center, zone ${V.safeRadius})`);
  ok(inside.hit === 0, 'golem inside: never hurt');
  const outside = run(V.safeRadius + 1.5);
  ok(outside.hit > 0, `golem just outside: attacked (${outside.hit} damage)`);

  // Golem across the village: the straight chase line crosses the zone, enemies go around it.
  {
    const w = new World(13);
    w.safeZones = zones;
    const p = w.spawnPlayer(DEFAULT_LOADOUT, V.x - V.safeRadius - 2.5, V.z);
    const es = ['minion', 'warrior', 'rogue'].map((id, i) => {
      const e = w.spawnEnemy(id, V.x + V.safeRadius + 3, V.z - 1 + i);
      e.spawnTicks = 0;
      return e;
    });
    let minD = Infinity, reached = 0;
    for (let t = 0; t < 30 * 30; t++) {
      p.hp = p.maxHp;
      w.step([]);
      for (const e of es) minD = Math.min(minD, Math.hypot(e.pos.x - V.x, e.pos.z - V.z) - e.radius);
    }
    for (const e of es) if (Math.hypot(e.pos.x - p.pos.x, e.pos.z - p.pos.z) < 6) reached++;
    ok(minD >= V.safeRadius - 0.35, `chase across the village: bodies stay out (closest edge ${minD.toFixed(2)}, zone ${V.safeRadius})`);
    ok(reached >= 1, `chase across the village: ${reached}/3 went around and reached the golem in 30 s`);
  }

  // An enemy knocked / spawned inside walks out.
  const w = new World(5);
  w.safeZones = zones;
  w.spawnPlayer(DEFAULT_LOADOUT, V.x, V.z);
  const e = w.spawnEnemy('minion', V.x + 4, V.z);
  e.spawnTicks = 0;
  for (let t = 0; t < 30 * 8; t++) w.step([]);
  ok(Math.hypot(e.pos.x - V.x, e.pos.z - V.z) >= V.safeRadius, 'enemy inside the zone walks out');

  // Village notice hysteresis.
  ok(villageAt(null, V.x + V.safeRadius - 0.1, V.z, VILLAGES) === V && villageAt(V, V.x + V.safeRadius + 1, V.z, VILLAGES) === V && villageAt(V, V.x + V.safeRadius + V.exitMargin + 0.1, V.z, VILLAGES) === null, 'entry below the radius, exit only past the margin');
}

// 5. Village state in the save (Aşama 15, v9): new save invaded, v4-v8 looks mapped, old saves load (default invaded).
{
  const g = { level: 3, xp: 9, loadout: DEFAULT_LOADOUT, inventory: ['chest_rare'], materials: { wood: 4 }, x: 1, z: 2 };
  const s = makeSave(g);
  ok(s.version === SAVE_VERSION && s.world.villages[V.id].state === 'invaded', 'new save: current version, starting village invaded');
  const rep = makeSave(g, { [V.id]: { state: 'repairing', sec: 42.25 } });
  const back = parseSave(JSON.stringify(rep))!;
  ok(back.world.villages[V.id].state === 'repairing' && back.world.villages[V.id].sec === 42.3, 'repairing + seconds kept through save / load');
  ok(parseSave(JSON.stringify({ ...rep, world: { villages: { [V.id]: { state: 'burnt' }, other: { state: 'cleared' } } } }))!.world.villages[V.id].state === 'invaded' && !('other' in parseSave(JSON.stringify({ ...rep, world: { villages: { other: { state: 'cleared' } } } }))!.world.villages), 'bad state -> default; unknown ids dropped');
  for (const v of [4, 5, 6, 7, 8]) {
    const ruined = parseSave(JSON.stringify({ ...s, version: v, world: { villages: { [V.id]: 'ruined' } } }))!;
    const clean = parseSave(JSON.stringify({ ...s, version: v, world: { villages: { [V.id]: 'clean' } } }))!;
    ok(ruined.version === SAVE_VERSION && ruined.world.villages[V.id].state === 'invaded' && clean.world.villages[V.id].state === 'repaired' && clean.golem.level === 3, `v${v}: ruined -> invaded, clean -> repaired`);
  }
  const m3 = parseSave(JSON.stringify({ ...s, version: 3, world: { village: 'clean' } }))!;
  ok(m3.version === SAVE_VERSION && m3.world.villages[V.id].state === 'invaded' && m3.golem.inventory[0] === 'chest_rare' && m3.golem.materials.wood === 4, 'v3 save (old test-switch look) -> village invaded, rest kept');
  const v1 = parseSave(JSON.stringify({ version: 1, golem: { level: 2, xp: 0, loadout: DEFAULT_LOADOUT, pos: { x: 0, z: 0 } } }))!;
  ok(v1.version === SAVE_VERSION && v1.world.villages[V.id].state === 'invaded', 'v1 save without world -> invaded');
  const dead = parseSave(JSON.stringify(makeSave(g, { [V.id]: { state: 'invaded', sec: 3, dead: [2, 0, 2, 99, -1] } })))!;
  ok(JSON.stringify(dead.world.villages[V.id].dead) === '[0,2]', 'killed raider slots kept (deduplicated, bad ones dropped)');
}

if (bad) process.exit(1);
console.log('interact: ok');
