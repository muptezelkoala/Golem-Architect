// 5h: quest 2 material diagnosis. Regression for the root cause (the game never
// said where Taş / Demir Hurdası drop: every deliver material must have a camp
// source and a hint line), drops are not tied to the XP share range, hint
// generation from loot.json + camps.json, map marker data, the quest 1 -> 2
// transition on a clean and on a v4-migrated save, the human bot only uses what
// the game shows.
import { CAMPS, DEFAULT_LOADOUT, DIALOGS_BY_ID, ENEMIES, LOOT, MAP, MATERIALS, NPCS, QUESTS, VILLAGES, WORLD } from '../src/sim/data';
import { materialSources, missingFor, missingLines, questTargetCamp, sourceLine, targetCampFor } from '../src/sim/hints';
import { checkMapData, mapMarkers, toScreen } from '../src/game/mapMarkers';
import { resolveNode, visibleChoices } from '../src/sim/dialog';
import { SAVE_VERSION } from '../src/save/save';
import { PLACED, safeZonesOf } from '../src/sim/interact';
import { raidCampId, spawnVillages, villageSaves, villageStateMap } from '../src/sim/village';
import { deliveryOf, newQuestLog, questStatus, questSummary, questSystem } from '../src/sim/quests';
import { dealDamage } from '../src/sim/systems/combat';
import { pickupSystem } from '../src/sim/systems/loot';
import { World } from '../src/sim/World';
import { parseSave } from '../src/save/save';
import { PlayBot, PROFILES } from '../tools/bot/bot';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} hints: ${m}`);
  if (!c) bad++;
};

// 1. Regression (root cause): every material a quest asks for drops from an enemy that lives in a camp,
//    and the hint names it. Before 5h nothing in the game said Taş drops only from İskelet Savaşçı in Doğu Kampı.
for (const q of QUESTS) {
  for (const m of Object.keys(deliveryOf(q))) {
    const src = materialSources(m);
    ok(src.some((s) => s.camps.length > 0), `${q.id}: ${m} has a camp source (${src.map((s) => `${s.enemy}@${s.camps.map((c) => c.id).join('+') || '-'}`).join(', ')})`);
    ok(!sourceLine(m, 0, 1).includes('kaynak yok'), `${q.id}: ${m} hint line: "${sourceLine(m, 0, 1)}"`);
  }
}

// 2. Source extraction from loot.json x camps.json (not hard-coded): Taş only from warrior -> Doğu Kampı.
{
  const stone = materialSources('stone');
  ok(stone.length === 1 && stone[0].enemy === 'warrior' && stone[0].camps.map((c) => c.id).join() === CAMPS.camps.filter((c) => c.members.some((m) => m.enemy === 'warrior')).map((c) => c.id).join(), `Taş (savaşçının kampları, Aşama 17: üçü): ${stone.map((s) => `${s.enemyName} – ${s.camps.map((c) => c.name).join(', ')}`).join('; ')}`);
  const iron = materialSources('iron');
  ok(iron[0].enemy === 'warrior' && Math.abs(iron[0].perKill - 0.75) < 1e-9 && iron.some((s) => s.enemy === 'mage'), `Demir: savaşçı önce (0,75/öldürme), büyücü de (${iron.map((s) => `${s.enemy} ${s.perKill.toFixed(2)}`).join(', ')})`);
  // Generated: a table entry added at runtime shows up, camps follow camps.json membership.
  LOOT.drops.minion.push({ material: 'stone', chance: 0.5, min: 1, max: 1 });
  const s2 = materialSources('stone');
  ok(s2.some((s) => s.enemy === 'minion' && s.camps.length === CAMPS.camps.filter((c) => c.members.some((m) => m.enemy === 'minion')).length), 'yeni loot satırı ipucuna düşer (kod değil veri)');
  LOOT.drops.minion.pop();
  const lines = missingLines('return_goods', { wood: 7, iron: 2 });
  ok(lines.length === 3 && lines[1] === `Taş 0/8: ${ENEMIES.warrior.name} – Batı Kampı, Doğu Kampı, Güneybatı Kampı; Kaya` && lines[2].endsWith('; Demir Madeni'), `diyalog satırları: ${lines.join(' | ')}`);
  ok(missingLines('return_goods', { wood: 10, stone: 8, iron: 5 }).length === 0, 'hepsi tamam: liste boş');
  ok(targetCampFor(missingFor('return_goods', {})) === 'east' && targetCampFor(missingFor('return_goods', { stone: 8, iron: 5 })) === 'west', 'hedef kamp: başta Doğu, yalnız tahta kalınca Batı');
  const log = { q: { return_goods: { s: 'active' as const, p: [0] } }, flags: [] };
  ok(questTargetCamp(log, {}) === 'east' && questTargetCamp(newQuestLog(), {}) === null, 'harita hedefi yalnız etkin teslim görevinde');
  const hud = questSummary(log, { wood: 7, iron: 2 }, () => 'X')!;
  ok(hud.endsWith('Tahta 7/10, Taş 0/8, Demir Hurdası 2/5'), `HUD satırı: "${hud}"`);
}

// 3. Drops are not tied to the XP share range (the kill count is): a far kill still drops at the corpse.
{
  const w = new World(3);
  w.campSleep = false;
  const p = w.spawnPlayer(DEFAULT_LOADOUT, 0, 0, 0, { level: 5, xp: 0 }, [], {});
  w.debugLoot = true;
  let rolls = 0, drops = 0, far = 0;
  // 10 kills: stays under maxOnGround (above it the oldest stack goes to the nearest golem with room).
  for (let i = 0; i < 10; i++) {
    const e = w.spawnEnemy('warrior', 40, 0);
    e.spawnTicks = 0;
    w.events = [];
    dealDamage(w, p, e, 1e6);
    rolls += w.events.filter((v) => v.type === 'lootRoll').length;
    for (const v of w.events) if (v.type === 'drop') (drops++, Math.hypot(v.x - 40, v.z) < 1 && far++);
  }
  ok(rolls === 10 * LOOT.drops.warrior.length && drops > 4 && w.pickups.length <= LOOT.pickup.maxOnGround && far === drops, `40 u uzaktaki öldürme: ${rolls} zar, ${drops} yığın, hepsi cesedin yanında`);
  const before = w.pickups.length;
  pickupSystem(w);
  ok(w.pickups.length === before && Object.keys(p.materials ?? {}).length === 0, 'uzaktaki yığın kendiliğinden toplanmaz (üstüne yürümek gerekir)');
  p.pos.x = w.pickups[0].x;
  p.pos.z = w.pickups[0].z;
  pickupSystem(w);
  ok(Object.values(p.materials ?? {}).some((v) => v > 0), 'üstüne yürüyünce toplanır');
  w.debugLoot = false;
  w.events = [];
  const e = w.spawnEnemy('warrior', 1, 0);
  e.spawnTicks = 0;
  dealDamage(w, p, e, 1e6);
  ok(!w.events.some((v) => v.type === 'lootRoll'), 'debugLoot kapalıyken lootRoll olayı yok');
}

// 4. Map marker data (Aşama 10: full map only, the minimap is gone).
{
  const mk = mapMarkers();
  const errs = checkMapData(mk);
  ok(errs.length === 0, `harita verisi geçerli${errs.length ? ': ' + errs.join('; ') : ''}`);
  ok(mk.filter((m) => m.kind === 'camp').length === CAMPS.camps.length && mk.filter((m) => m.kind === 'village').length === VILLAGES.length && mk.filter((m) => m.kind === 'npc').length === NPCS.length, `işaretler JSON'dan: ${mk.length} (köy ${VILLAGES.length}, NPC ${NPCS.length}, kamp ${CAMPS.camps.length})`);
  const east = mk.find((m) => m.id === 'east')!;
  ok(east.x === 23 && east.z === 21 && east.detail === `${ENEMIES.warrior.name} ×3, ${ENEMIES.minion.name} ×3`, `Doğu Kampı: ${east.detail}`);
  ok(checkMapData([...mk, { kind: 'dragon', id: 'x', x: 999, z: 0, label: '' }]).length === 2, 'bilinmeyen ikon + dünya dışı işaret yakalanır');
  const [sx, sy] = toScreen(1, 1);
  ok(Math.abs(sx) < 1e-9 && sy > 0 && MAP.zoom.max > MAP.zoom.min, 'harita kamera gibi döner (dünya +1,+1 = ekranda aşağı)');
  ok(MATERIALS.every((m) => !m.pickupScale || m.pickupScale.length === 3) && new Set(MATERIALS.map((m) => m.color)).size === MATERIALS.length && new Set(MATERIALS.map((m) => String(m.pickupScale))).size === MATERIALS.length, 'her materyalin rengi ve yer şekli farklı');
}

// 5. Quest 1 -> 2 on a clean and on a v4-migrated save: dialog routing, "Teslim et" only with enough materials.
const V = VILLAGES[0], npc = NPCS[0];
function questFlow(label: string, raw: string | null) {
  const save = raw ? parseSave(raw) : null;
  ok(!raw || (save !== null && save.version === SAVE_VERSION), `${label}: kayıt okundu (v${raw ? JSON.parse(raw).version : '-'} -> ${SAVE_VERSION})`);
  const w = new World(5);
  w.campSleep = false;
  w.safeZones = safeZonesOf(VILLAGES);
  w.interactables = PLACED;
  spawnVillages(w, save?.world.villages ?? villageSaves()); // Aşama 15: invaded, elder outside, raiders inside
  const elderAt = () => w.interactables.find((i) => i.npc === npc.id)!;
  const p = w.spawnPlayer(DEFAULT_LOADOUT, elderAt().wx + 1, elderAt().wz, 0, { level: save?.golem.level ?? 1, xp: 0 }, [], { ...(save?.golem.materials ?? {}) });
  p.quests = save ? save.progress : newQuestLog();
  const d = DIALOGS_BY_ID.get(npc.dialog)!;
  const ctx = () => ({ log: p.quests, mats: p.materials ?? {}, villages: villageStateMap(w) });
  const act = (action: object) => w.applyNow({ type: 'Dialog', entityId: p.id, npc: npc.id, action: action as never });
  ok(resolveNode(d, d.start, ctx())?.id === 'intro', `${label}: muhtar tanışma düğümünde (köy dışında)`);
  act({ startQuest: 'clear_raiders' });
  const raid = w.camps.find((c) => c.id === raidCampId(V.id))!;
  for (const s of raid.slots) {
    const e = w.get(s.entityId)!;
    p.pos.x = e.pos.x - 2; // next to it (inside the share range)
    p.pos.z = e.pos.z;
    dealDamage(w, p, e, 1e6);
    w.step([]);
  }
  for (let i = 0; i < 3; i++) w.step([]);
  p.pos.x = elderAt().wx + 1; // back to the elder (now near the village center)
  p.pos.z = elderAt().wz;
  ok(w.villages[0].state === 'cleared' && questStatus(p.quests, 'clear_raiders') === 'ready' && resolveNode(d, d.start, ctx())?.id === 'raiders_done', `${label}: 9 yağmacı -> köy temiz, görev hazır`);
  act({ completeQuest: 'clear_raiders' });
  act({ startQuest: 'return_goods' });
  ok(questStatus(p.quests, 'return_goods') === 'active' && resolveNode(d, d.start, ctx())?.id === 'goods', `${label}: 2. görev etkin, diyalog "goods"`);
  const goods = d.nodes.goods;
  const canTurn = () => visibleChoices(goods, ctx()).some((c) => c.choice.actions?.some((a) => 'deliver' in a));
  ok(!canTurn() && missingLines(goods.missing!.quest, p.materials ?? {}).length > 0, `${label}: eksikken "Teslim et" yok, eksikler listeleniyor (${missingLines('return_goods', p.materials ?? {}).length})`);
  p.materials = { ...p.materials, wood: 10, stone: 8, iron: 5 };
  ok(canTurn() && missingLines('return_goods', p.materials).length === 0, `${label}: yeterli materyalle "Teslim et" görünür`);
  const evs = [...act({ deliver: 'return_goods' }), ...act({ completeQuest: 'return_goods' })];
  ok(questStatus(p.quests, 'return_goods') === 'done' && evs.some((e) => e.type === 'villageState' && e.state === 'repairing'), `${label}: teslim -> görev bitti, köy onarılıyor`);
}
questFlow('temiz kayıt', null);
const v4 = JSON.stringify({ version: 4, savedAt: '2026-12-08T20:00:00Z', golem: { level: 3, xp: 40, loadout: {}, inventory: [], materials: { wood: 3, bone: 5 }, pos: { x: 14.3, z: -17.96 } }, world: { villages: { start: 'ruined' } } });
questFlow('v4 kayıt', v4);

// 6. Bot: human profile picks camps only from the game's hint, finishes from a clean and from a migrated v4 save.
{
  ok(PROFILES.human.campChoice === 'hint' && PROFILES.ideal.campChoice === 'loot', 'human bot yalnız oyunun gösterdiği ipucunu kullanır, ideal loot tablosunu bilir');
  const a = new PlayBot(4, 'human').run(30);
  ok(a.result === 'done', `human, temiz kayıt: zincir ${a.totalMin?.toFixed(1)} dk`);
  const b = new PlayBot(4, 'human', null, parseSave(v4)).run(30);
  ok(b.result === 'done', `human, v4 kayıt (Sv 3, 3 Tahta): zincir ${b.totalMin?.toFixed(1)} dk`);
  ok(WORLD.walkHalf! > 0, 'dünya sınırı tanımlı');
}

if (bad) {
  console.log(`hints: ${bad} FAIL`);
  process.exit(1);
}
console.log('hints: all ok');
