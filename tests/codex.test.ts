// Aşama 10: codex (discovery rule, schema, save), save v6 migration (FPS HUD
// setting + codex), pause windows read the paused sim without changing it,
// map marker data, getMapEnemies(), the enemy card, the FPS setting, the
// recipe book never crafts, the benchmark does not depend on the FPS HUD.
import { readFileSync } from 'node:fs';
import { CAMPS, DEFAULT_LOADOUT, ENEMIES, LOOT, MAP, MATERIALS, NPCS, VILLAGES } from '../src/sim/data';
import { CODEX_VERSION, codexSystem, isDiscovered, newCodex, observedSources, recordKill, recordLoot, sanitizeCodex } from '../src/sim/codex';
import { checkMapData, enemyCard, fromScreen, getMapEnemies, mapMarkers, toScreen } from '../src/game/mapMarkers';
import { buildMapImage, decorFromLayout } from '../src/game/mapTerrain';
import { dealDamage } from '../src/sim/systems/combat';
import { pickupSystem, spawnPickup } from '../src/sim/systems/loot';
import { World } from '../src/sim/World';
import { makeSave, parseSave, SAVE_VERSION, sanitizeSaveSettings } from '../src/save/save';
import { questList } from '../src/sim/quests';
import { CraftPanel } from '../src/ui/CraftPanel';
import { loadSettings } from '../src/settings/Settings';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} codex: ${m}`);
  if (!c) bad++;
};

const kill = (w: World, p: ReturnType<World['spawnPlayer']>, def: string, x = 2, z = 0) => {
  const e = w.spawnEnemy(def, x, z);
  e.spawnTicks = 0;
  w.events = [];
  dealDamage(w, p, e, 1e6);
  return e;
};

// 1. Discovery rule: unknown until the golem kills the type; kill alone = name only; picked-up drops add loot rows.
{
  const w = new World(11);
  w.campSleep = false;
  const p = w.spawnPlayer(DEFAULT_LOADOUT, 0, 0, 0, { level: 5, xp: 0 }, [], {});
  p.codex = newCodex();
  ok(p.codex.v === CODEX_VERSION && !isDiscovered(p.codex, 'warrior'), 'yeni codex boş, sürümlü');
  // A golem-less death (enemy killed by another enemy / environment) does not count.
  const other = w.spawnEnemy('minion', 5, 5);
  const victim = w.spawnEnemy('warrior', 6, 5);
  victim.spawnTicks = 0;
  w.events = [];
  dealDamage(w, other, victim, 1e6);
  codexSystem(w);
  ok(!isDiscovered(p.codex, 'warrior'), 'golem öldürmediyse tür açılmaz');
  kill(w, p, 'warrior');
  const drops = w.events.filter((v) => v.type === 'drop').length;
  codexSystem(w);
  const e = p.codex.enemies.warrior;
  ok(e?.discovered === true && e.kills === 1 && Object.keys(e.drops).length === 0, `ilk öldürme: ad açılır, loot satırı yok (drop ${drops}, henüz toplanmadı)`);
  ok(observedSources(p.codex, 'stone').length === 0, 'toplanmayan drop malzeme kaynağı olmaz');
  // Walk over each stack: pickup events carry the enemy type.
  let picked = 0;
  for (const st of [...w.pickups]) {
    if (!w.pickups.includes(st)) continue; // Aşama 16: the gold stack next to it was taken in the same step
    p.pos.x = st.x;
    p.pos.z = st.z;
    w.events = [];
    pickupSystem(w);
    ok(w.events.some((v) => v.type === 'pickup' && v.src === 'warrior'), `toplama olayı kaynak türü taşır (${st.material})`);
    codexSystem(w);
    picked++;
  }
  const rows = Object.keys(e.drops);
  ok(picked === 0 || (rows.length > 0 && rows.every((m) => e.drops[m].amount > 0 && e.drops[m].times > 0)), `toplanan loot satırları: ${rows.join(', ') || '-'}`);
  ok(rows.every((m) => observedSources(p.codex, m).includes(ENEMIES.warrior.name)), 'malzeme kaynağı gözlenen yaratık');
  ok(rows.every((m) => LOOT.drops.warrior.some((d) => d.material === m)), 'codex yalnız gerçekten düşen malzemeleri yazar');
  // A test stack with no source (bench / dev) never reaches the codex.
  spawnPickup(w, 'cloth', 2, p.pos.x, p.pos.z);
  w.events = [];
  pickupSystem(w);
  codexSystem(w);
  ok(!p.codex.materials.cloth && w.events.some((v) => v.type === 'pickup' && !v.src), 'kaynaksız yığın codex\'e girmez');
  // Camp kill: the camp id is recorded once.
  const ce = w.spawnEnemy('minion', 3, 0);
  ce.spawnTicks = 0;
  ce.camp = { id: 'east', slot: 0, hx: 3, hz: 0 };
  w.events = [];
  dealDamage(w, p, ce, 1e6);
  codexSystem(w);
  ok(p.codex.enemies.minion.camps.join() === 'east' && p.codex.enemies.minion.firstTick === w.tick, 'kamp kimliği ve ilk karşılaşma tick\'i yazılır');
  // The codex travels in the world snapshot (it lives on the player entity).
  const w2 = World.deserialize(w.serialize());
  ok(JSON.stringify(w2.get(p.id)!.codex) === JSON.stringify(p.codex), 'codex sim anlık görüntüsünde aynen kalır');
}

// 2. Schema / sanitize.
{
  const c = newCodex();
  recordKill(c, 'mage', 'north', 5);
  recordLoot(c, 'mage', 'cloth', 3, 6);
  recordLoot(c, 'mage', 'cloth', 2, 7);
  recordKill(c, 'dragon', undefined, 1);
  recordLoot(c, 'mage', 'gold', 1, 1);
  ok(c.enemies.mage.drops.cloth.amount === 5 && c.enemies.mage.drops.cloth.times === 2 && !c.enemies.dragon && !c.materials.gold, 'miktar/sayı birikir; bilinmeyen tür/malzeme yazılmaz');
  const s = sanitizeCodex({ enemies: { mage: { discovered: true, kills: -3, drops: { cloth: { amount: 2.7, times: 0 }, x: { amount: 1 } }, camps: ['a', 3] }, zz: {} }, materials: { cloth: { sources: [{ kind: 'enemy', id: 'mage' }, { kind: 'enemy', id: 'nope' }] } } });
  ok(s.enemies.mage.kills === 0 && s.enemies.mage.drops.cloth.amount === 2 && s.enemies.mage.drops.cloth.times === 1 && !s.enemies.mage.drops.x && s.enemies.mage.camps.join() === 'a' && !s.enemies.zz && s.materials.cloth.sources.length === 1, 'bozuk codex temizlenir');
  ok(JSON.stringify(sanitizeCodex('x')) === JSON.stringify(newCodex()), 'okunamayan codex boş açılır');
}

// 3. Save v6: settings + codex in, v1-v5 open with defaults.
{
  const c = newCodex();
  recordKill(c, 'warrior', 'east', 9);
  recordLoot(c, 'warrior', 'stone', 4, 9);
  const s = makeSave({ level: 3, xp: 1, loadout: { ...DEFAULT_LOADOUT }, x: 1, z: 2 }, undefined, new Date(0), undefined, { settings: { showFps: true }, codex: c });
  const back = parseSave(JSON.stringify(s))!;
  ok(back.version === SAVE_VERSION && back.settings.showFps === true && back.codex.enemies.warrior.drops.stone.amount === 4 && observedSources(back.codex, 'stone')[0] === ENEMIES.warrior.name, 'v6: FPS ayarı ve codex kayıtta');
  const plain = parseSave(JSON.stringify(makeSave({ level: 1, xp: 0, loadout: { ...DEFAULT_LOADOUT }, x: 0, z: 0 })))!;
  ok(plain.settings.showFps === false && Object.keys(plain.codex.enemies).length === 0, 'varsayılan: FPS HUD kapalı, codex boş');
  for (const v of [1, 2, 3, 4, 5]) {
    const old: Record<string, unknown> = { ...JSON.parse(JSON.stringify(s)), version: v };
    delete old.settings;
    delete old.codex;
    if (v < 5) delete old.progress;
    const m = parseSave(JSON.stringify(old));
    ok(!!m && m.version === SAVE_VERSION && m.settings.showFps === false && Object.keys(m.codex.enemies).length === 0 && m.golem.level === 3, `v${v} kayıt -> güncel (FPS kapalı, boş codex)`);
  }
  ok(sanitizeSaveSettings({ showFps: 'yes' }).showFps === false && sanitizeSaveSettings(null).showFps === false, 'bozuk ayar -> FPS kapalı');
  ok(loadSettings().showStats === false, 'Settings varsayılanı: FPS HUD kapalı');
}

// 4. Pause windows read the paused sim without changing it (map state, enemies, quests, codex card, map image).
{
  const w = new World(5);
  const p = w.spawnPlayer(DEFAULT_LOADOUT, VILLAGES[0].x, VILLAGES[0].z, 0, { level: 4, xp: 0 }, [], { wood: 3 });
  p.codex = newCodex();
  w.spawnCamps();
  for (let i = 0; i < 40; i++) w.step([]);
  const before = JSON.stringify(w.serialize());
  const tick = w.tick;
  const en = getMapEnemies(w);
  enemyCard(p.codex, en[0] ?? { defId: 'minion', level: 1 });
  questList(p.quests ?? { q: {}, flags: [] }, p.materials ?? {});
  mapMarkers();
  ok(JSON.stringify(w.serialize()) === before && w.tick === tick, 'pencere verisi okunurken sim değişmez (tick, varlıklar, RNG aynı)');
  // getMapEnemies: every live enemy once (active members in entities + alive slots of dormant camps), nothing else.
  const live = [...w.entities.values()].filter((e) => e.kind === 'enemy' && w.isAlive(e)).length + w.camps.reduce((a, c) => a + (c.active ? 0 : c.slots.filter((s) => s.alive).length), 0);
  ok(en.length === live && en.length > 0 && new Set(en.map((e) => e.id)).size === en.length && en.every((e) => ENEMIES[e.defId] && Number.isFinite(e.x) && e.level >= 1), `getMapEnemies: ${en.length} yaratık (uyuyan kamplar dahil)`);
  const total = CAMPS.camps.reduce((a, c) => a + c.members.reduce((b, m) => b + m.count, 0), 0);
  ok(en.length === total, `başlangıçta kamplardaki tüm yaratıklar (${total})`);
  const dead = [...w.entities.values()].find((e) => e.kind === 'enemy');
  if (dead) {
    dead.hp = 0;
    dead.deadTicks = 1;
    ok(!getMapEnemies(w).some((e) => e.id === dead.id), 'ölü yaratık haritada yok');
  }
}

// 5. Enemy card: unknown until discovered; then name, level, observed loot only.
{
  const c = newCodex();
  const u = enemyCard(c, { defId: 'warrior', level: 3 });
  ok(u.title === 'Bilinmeyen yaratık' && !u.lines.join(' ').includes(ENEMIES.warrior.name), 'keşfedilmemiş: "Bilinmeyen yaratık", ad yok');
  recordKill(c, 'warrior', undefined, 1);
  const k = enemyCard(c, { defId: 'warrior', level: 3 });
  ok(k.title === ENEMIES.warrior.name && k.lines[0] === 'Seviye 3' && k.lines[1].includes('henüz yok'), 'öldürüldü, loot yok: ad + seviye');
  recordLoot(c, 'warrior', 'stone', 2, 2);
  ok(enemyCard(c, { defId: 'warrior', level: 3 }).lines[1].includes('Taş (2'), 'gözlenen loot karta girer');
}

// 6. Map marker data + image.
{
  const mk = mapMarkers();
  ok(checkMapData(mk).length === 0, 'harita işaret verisi geçerli');
  ok(mk.filter((m) => m.kind === 'station').length === 1 && mk.find((m) => m.kind === 'station')!.label === 'Atölye', 'Atölye işareti (villages.json openCraft)');
  ok(mk.filter((m) => m.kind === 'camp').length === CAMPS.camps.length && mk.filter((m) => m.kind === 'npc').length === NPCS.length && mk.filter((m) => m.kind === 'village').length === VILLAGES.length, 'köy, NPC, kamp işaretleri JSON\'dan');
  ok(['golem', 'village', 'npc', 'camp', 'station', 'target'].every((k) => (MAP.icons as Record<string, unknown>)[k]), 'golem oku, köy, NPC, kamp, Atölye, görev halkası ikonları tanımlı');
  const [sx, sy] = toScreen(3, -7);
  const [x, z] = fromScreen(sx, sy);
  ok(Math.abs(x - 3) < 1e-9 && Math.abs(z + 7) < 1e-9, 'ekran <-> dünya dönüşümü tersinir');
  const lay = JSON.parse(readFileSync('public/world/meadow.json', 'utf8'));
  const decor = decorFromLayout(lay);
  const t0 = performance.now();
  const img = buildMapImage(decor);
  const ms = performance.now() - t0;
  const px = (wx: number, wz: number) => {
    const i = Math.floor((wx - img.x0) * img.ppu), j = Math.floor((wz - img.z0) * img.ppu), o = (j * img.size + i) * 4;
    return [img.rgba[o], img.rgba[o + 1], img.rgba[o + 2]];
  };
  ok(img.size === Math.round(2 * 137 * MAP.pxPerUnit) && img.rgba.length === img.size * img.size * 4 && decor.trees.length > 100, `arazi görüntüsü ${img.size}px, ${decor.trees.length / 2} ağaç, ${ms.toFixed(0)} ms (Node)`);
  const t = (lay.water?.[0] ?? null) as null;
  void t;
  // A pond pixel is bluish, a village-centre pixel is not.
  const pond = (JSON.parse(readFileSync('src/data/world.json', 'utf8')).terrain?.ponds ?? [])[0];
  if (pond) {
    const [r, , b] = px(pond.x, pond.z);
    ok(b > r, `gölet mavi (${px(pond.x, pond.z).join(',')})`);
  }
  const [vr, , vb] = px(VILLAGES[0].x + 0.5, VILLAGES[0].z + 0.5);
  ok(vr > vb, 'köy zemini su rengi değil');
}

// 7. Recipe book: same cards, no craft button / handler, materials and inventory untouched.
{
  const mats: Record<string, number> = Object.fromEntries(MATERIALS.map((m) => [m.id, 99]));
  const inv: string[] = [];
  let crafted = 0;
  const el = { innerHTML: '', querySelectorAll: () => [] as unknown[] } as unknown as HTMLElement;
  const book = new CraftPanel(el, mats, inv, () => crafted++, 'book');
  book.render();
  ok(!el.innerHTML.includes('data-craft') && el.innerHTML.includes('Nerede: Atölye') && el.innerHTML.includes('malzeme yeterli'), 'tarif defteri: "Üret" yok, nerede üretildiği yazar');
  ok(crafted === 0 && inv.length === 0 && Object.values(mats).every((v) => v === 99), 'tarif defteri üretim yapmaz');
  const st = new CraftPanel({ innerHTML: '', querySelectorAll: () => [] } as unknown as HTMLElement, mats, inv, () => crafted++, 'station');
  st.render();
  ok(((st as unknown as { el: HTMLElement }).el.innerHTML).includes('data-craft'), 'Atölye (istasyon) üretim düğmesini korur');
}

// 8. The benchmark does not read the FPS HUD (#stats): it posts its own stress metrics.
{
  const tab = readFileSync('tools/bench/tab.mjs', 'utf8');
  const stress = readFileSync('src/game/StressTest.ts', 'utf8');
  const bench = readFileSync('src/game/Benchmark.ts', 'utf8');
  const dep = /#stats|hud\.stats|showStats/;
  ok(!dep.test(tab) && !dep.test(stress) && !dep.test(bench), 'bench:tab, StressTest ve Benchmark FPS HUD\'a bağlı değil');
  ok(/__bench/.test(bench) && !/minimap/i.test(tab), 'bench sonucu ./__bench ile gider; minimap seçeneği kaldırıldı');
}

console.log(bad ? `codex: ${bad} FAIL` : 'codex: all ok');
process.exit(bad ? 1 : 0);
