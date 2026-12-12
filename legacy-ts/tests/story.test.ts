// Aşama 18: bubbles (first sight once, ambient cooldown), save v11 migration, the elder's escort
// (spawn at the bridge, waits / follows, ends at the welcome point, creatures never target him), window opacity CSS.
import { readFileSync } from 'node:fs';
import { BubbleDirector, BUBBLES } from '../src/game/bubbles';
import { villagePeople } from '../src/game/villagers';
import { DEFAULT_LOADOUT, NPCS, TERRAIN, VILLAGES, WORLD } from '../src/sim/data';
import { TICK_RATE } from '../src/sim/constants';
import { escortBegin, forceVillageState, respawnPoint, spawnVillages, villageSaves } from '../src/sim/village';
import { newQuestLog } from '../src/sim/quests';
import { makeSave, parseSave, SAVE_VERSION } from '../src/save/save';
import { safeZonesOf, PLACED } from '../src/sim/interact';
import { StaticGrid } from '../src/sim/collision';
import { pathHits } from '../src/game/villagers';
import { villageMix, type WorldLayout } from '../src/world/layout';
import { World } from '../src/sim/World';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} story: ${m}`);
  if (!c) bad++;
};
const V = VILLAGES[0];

// 1. Bubbles: first sight once per speaker and state; ambient waits >= 240 s, one at a time, near a person, windows closed.
{
  const people = villagePeople(V, 'cleared', 60);
  const near = people.find((q) => q.visible)!;
  const dir = new BubbleDirector([]);
  const first = dir.update(people, 'cleared', near.x, near.z, 0, true);
  ok(first.length >= 1 && first.length <= BUBBLES.maxShown, `ilk görüş: ${first.length} balon`);
  ok(dir.flags().length >= 1 && dir.flags().every((f) => f.endsWith('|cleared')), 'bayraklar "konuşmacı|durum"');
  // after they expire nobody speaks again (same state): no loop
  for (let t = 1; t < 30; t += 0.5) dir.update(people, 'cleared', near.x, near.z, t, true); // everyone gets their one first-sight line
  let again = 0;
  for (let t = 40; t < 230; t += 0.5) again += dir.update(people, 'cleared', near.x, near.z, t, true).length;
  ok(again === 0, '230 sn boyunca balon yok (döngü kalktı)');
  // ambient: not before the cooldown, only when quiet and near
  ok(BUBBLES.ambient.cooldownSec >= 240 && BUBBLES.lines.ambient.length >= 8 && BUBBLES.lines.ambient.length <= 12, `ambiyans bekleme ${BUBBLES.ambient.cooldownSec} sn, ${BUBBLES.lines.ambient.length} satır`);
  const q = new BubbleDirector(dir.flags());
  q.update(people, 'cleared', near.x, near.z, 0, true);
  ok(q.update(people, 'cleared', near.x, near.z, BUBBLES.ambient.cooldownSec - 1, true).length === 0, 'bekleme dolmadan ambiyans yok');
  ok(q.update(people, 'cleared', near.x, near.z, BUBBLES.ambient.cooldownSec + 1, false).length === 0, 'pencere/diyalog açıkken ambiyans yok');
  ok(q.update(people, 'cleared', near.x + 80, near.z, BUBBLES.ambient.cooldownSec + 2, true).length === 0, 'uzakta ambiyans yok');
  const amb = q.update(people, 'cleared', near.x, near.z, BUBBLES.ambient.cooldownSec + 3, true);
  ok(amb.length === 1 && BUBBLES.lines.ambient.includes(amb[0].text), 'yakında, sessizken: tek ambiyans balonu');
  ok(q.update(people, 'cleared', near.x, near.z, BUBBLES.ambient.cooldownSec + 10, true).length === 0 && q.update(people, 'cleared', near.x, near.z, BUBBLES.ambient.cooldownSec * 2 - 5, true).length === 0, 'ikinci ambiyans ≥ 240 sn sonra');
  // restored flags: a speaker that was seen does not speak again after a reload
  const r = new BubbleDirector(dir.flags());
  ok(r.update(people, 'cleared', near.x, near.z, 0, true).length === 0, 'kayıttan yüklenen bayraklar tekrarı engeller');
  // invaded: help line from the elder only
  const inv = villagePeople(V, 'invaded', 0);
  const el = inv.find((q2) => q2.key === 'npc:elder')!;
  const d2 = new BubbleDirector([]);
  const hb = d2.update(inv, 'invaded', el.x + BUBBLES.helpRadius - 1, el.z, 0, true);
  ok(hb.length === 1 && BUBBLES.lines.help.includes(hb[0].text), 'invaded: Muhtar yardım satırı bir kez');
}

// 2. Save v11 + migration.
{
  const s = makeSave({ level: 3, xp: 0, loadout: { ...DEFAULT_LOADOUT }, x: 1, z: 2 }, undefined, new Date(0), newQuestLog(), { story: { bubbles: ['npc:elder|invaded'], escort: false } });
  const back = parseSave(JSON.stringify(s))!;
  ok(SAVE_VERSION === 12 && back.version === 12 && back.story.bubbles.join() === 'npc:elder|invaded' && back.story.escort === false, 'v11 gidiş-dönüş: ilk-görüş bayrakları + eşlik');
  const old = parseSave(JSON.stringify({ ...s, version: 10, story: undefined }))!;
  ok(old.version === 12 && old.story.bubbles.length === 0 && old.story.escort === true, 'v10 → v11: bayrak yok, eşlik yapılmış sayılır');
  const v1 = parseSave(JSON.stringify({ version: 1, savedAt: '', golem: { level: 2, xp: 0, loadout: s.golem.loadout, pos: { x: 0, z: 0 } } }))!;
  ok(v1.version === 12 && v1.story.escort === true, 'v1 kayıt açılır');
  const junk = parseSave(JSON.stringify({ ...s, story: { bubbles: [1, 'a|b', { x: 1 }], escort: 'yes' } }))!;
  ok(junk.story.bubbles.join() === 'a|b' && junk.story.escort === false, 'bozuk story alanı temizlenir');
}

// 3. Escort: bridge spawn, talk -> walk, waits for a far golem, resumes, ends at the welcome point; no creature targets him.
{
  const br = TERRAIN.bridges[0];
  const at = respawnPoint({ [V.id]: 'invaded' });
  ok(Math.hypot(at.x - br.x, at.z - br.z) < 2 && Math.hypot(at.x - V.x, at.z - V.z) > 38, `yeni oyun / ölüm: köprüde, köyden ${Math.hypot(at.x - V.x, at.z - V.z).toFixed(0)} u`);
  const w = new World(3);
  w.halfSize = WORLD.halfSize;
  w.walkHalf = WORLD.walkHalf ?? WORLD.halfSize;
  w.safeZones = safeZonesOf(VILLAGES);
  w.interactables = PLACED;
  const p = w.spawnPlayer(DEFAULT_LOADOUT, at.x, at.z, 0, { level: 1, xp: 0 });
  p.quests = newQuestLog();
  spawnVillages(w, villageSaves({ [V.id]: { state: 'invaded', sec: 0 } }));
  ok(escortBegin(w, p), 'eşlik başladı');
  const el = () => w.interactables.find((i) => i.npc === 'elder')!;
  const e0 = { x: w.escort!.x, z: w.escort!.z };
  ok(Math.hypot(e0.x - p.pos.x, e0.z - p.pos.z) < 4 && w.escort!.phase === 'talk', 'Muhtar golemin yanında, diyalog bekliyor');
  for (let i = 0; i < 60; i++) w.step([]);
  ok(w.escort!.x === e0.x && w.escort!.z === e0.z, 'diyalogdan önce yürümez');
  p.quests.flags.push('escort_go');
  for (let i = 0; i < 20; i++) w.step([]);
  ok(w.escort!.phase === 'walk' && (w.escort!.x !== e0.x || w.escort!.z !== e0.z), 'diyalogdan sonra yürür');
  // golem stays: the elder waits at waitDist
  for (let i = 0; i < 30 * TICK_RATE; i++) w.step([]);
  const dd = Math.hypot(w.escort!.x - p.pos.x, w.escort!.z - p.pos.z);
  ok(w.escort!.phase === 'walk' && dd <= V.escort!.waitDist + 0.5 && dd >= V.escort!.waitDist - 0.5, `golem uzaklaşınca bekler (${dd.toFixed(1)} u)`);
  const held = { x: w.escort!.x, z: w.escort!.z };
  for (let i = 0; i < 3 * TICK_RATE; i++) w.step([]);
  ok(w.escort!.x === held.x && w.escort!.z === held.z, 'beklerken yerinde durur');
  // the golem follows: the elder resumes and arrives; elder speed a bit below the golem's
  let t = 0;
  while (w.escort!.phase !== 'done' && t < 120 * TICK_RATE) {
    const tx = w.escort!.x, tz = w.escort!.z;
    const dx = tx - p.pos.x, dz = tz - p.pos.z, d = Math.hypot(dx, dz) || 1;
    if (d > 3) w.step([{ type: 'MoveDir', entityId: p.id, x: dx / d, z: dz / d }]);
    else w.step([{ type: 'MoveDir', entityId: p.id, x: 0, z: 0 }]);
    t++;
  }
  const wl = V.escort!.welcome;
  ok(w.escort!.phase === 'done' && Math.hypot(w.escort!.x - (V.x + wl.x), w.escort!.z - (V.z + wl.z)) < 0.01 && p.quests.flags.includes('escort_done'), `welcome noktasına vardı (${(t / TICK_RATE).toFixed(0)} sn), bayrak escort_done`);
  ok(Math.abs(el().wx - (V.x + wl.x)) < 0.01 && Math.hypot(wl.x, wl.z) > V.safeRadius + 3, 'Muhtar köyün dışında, karşılama noktasında etkileşilir');
  ok(V.escort!.speedFactor < 1 && V.escort!.speedFactor >= 0.7, `hız golemin biraz altında (×${V.escort!.speedFactor})`);
  // creatures never target the elder: he is not an entity
  ok(![...w.entities.values()].some((e) => e.kind !== 'player' && e.kind !== 'enemy' && e.kind !== 'projectile') && NPCS.every((n) => ![...w.entities.values()].some((e) => e.defId === n.id)), 'Muhtar sim varlığı değil: yaratıklar hedef alamaz');
  // route is free of statics (trees, houses)
  const base = JSON.parse(readFileSync(new URL('../public/world/meadow.json', import.meta.url), 'utf8')) as WorldLayout;
  const grid = new StaticGrid(villageMix(base, () => false).colliders);
  const hits = pathHits(V.escort!.route as [number, number][], (x, z) => grid.hits(V.x + x, V.z + z, 0.25));
  ok(hits.length === 0, `eşlik yolu engelsiz${hits.length ? ': ' + hits.slice(0, 4).join(' ') : ''}`);
  // death: no second escort (a world without escortBegin has none); cleared village needs none
  const w2 = new World(4);
  w2.safeZones = safeZonesOf(VILLAGES);
  spawnVillages(w2, villageSaves({ [V.id]: { state: 'invaded', sec: 0 } }));
  forceVillageState(w2, V.id, 'cleared');
  ok(w2.escort === null, 'eşlik yalnız yeni oyunda (ölüm sonrası yok, Muhtar karşılama noktasında bekler)');
}

// 4. Windows: one opaque rule per window screen (real-browser check: tools/dev/uitest.mjs), opaque dark dialog, pause menu content.
{
  const css = readFileSync(new URL('../src/style.css', import.meta.url), 'utf8');
  const need = ['golem', 'station', 'trade', 'master', 'quests', 'settings', 'codex', 'skills', 'map', 'screeninfo', 'slots'];
  const rule = css.slice(css.indexOf("#menus .screen:is([data-screen='golem']"));
  ok(need.every((n) => rule.slice(0, 600).includes(`[data-screen='${n}']`)) && /background:\s*var\(--bg-win\)/.test(rule), 'pencerelerin tek opak arka plan kuralı (11 pencere)');
  ok(!/\.screen\.side\[data-screen=["'](golem|station|codex|skills)["']\]/.test(css.replace(/\/\*[\s\S]*?\*\//g, '')), 'eski gradyanlı pencere kuralları silindi (Aşama 18 hatasının kökü)');
  ok(/\.dialog-box \{[^}]*background: var\(--bg-panel\)/.test(css), 'diyalog paneli opak koyu');
  const menus = readFileSync(new URL('../src/ui/Menus.ts', import.meta.url), 'utf8');
  ok(!menus.includes('data-act="book"') && ['resume', 'save', 'load', 'settings', 'main'].every((a) => menus.includes(`data-act="${a}"`)), 'pause menüsü: Devam, Kaydet, Yükle, Ayarlar, Ana Menü');
  ok(!menus.includes('data-act="golem">') && !menus.includes('data-act="quests">Görevler') && menus.includes('data-act="new"') && menus.includes('data-need-save'), 'ana menü: Devam Et / Yeni Oyun / Yükle / Ayarlar (Golem ve Görevler yok)');
}

if (bad) process.exit(1);
