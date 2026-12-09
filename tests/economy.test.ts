// Aşama 16 (R4, R11, R13): gold, trader, master rank-ups, NPC unlocks, repeatable quests, intro flag,
// walk-in paths (no house crossing), raider leash, save v10 migration.
import { readFileSync } from 'node:fs';
import { DEFAULT_LOADOUT, ECONOMY, GOLD_ID, INTRO, LOOT, NPCS, NPCS_BY_ID, QUESTS_BY_ID, SKILLS, VILLAGES, WORLD } from '../src/sim/data';
import { TICK_RATE } from '../src/sim/constants';
import { PLACED, safeZonesOf } from '../src/sim/interact';
import { applyDialogAction, newQuestLog, questAvailable, questStatus } from '../src/sim/quests';
import { checkDialogs, checkQuests } from '../src/sim/contentCheck';
import { buyPrice, goldFor, nextRank, rankUpCheck, sellPrice, shopOf } from '../src/sim/economy';
import { dealDamage } from '../src/sim/systems/combat';
import { pickupSystem } from '../src/sim/systems/loot';
import { World } from '../src/sim/World';
import { forceVillageState, npcUnlocked, raidCampId, spawnVillages, startRepair, villageSaves } from '../src/sim/village';
import { npcRoute, pathHits, villagePeople, villagerRoute } from '../src/game/villagers';
import { StaticGrid } from '../src/sim/collision';
import { villageMix, type WorldLayout } from '../src/world/layout';
import { makeSave, parseSave, SAVE_VERSION } from '../src/save/save';
import type { Entity } from '../src/sim/entity';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} economy: ${m}`);
  if (!c) bad++;
};

const V = VILLAGES[0];
const near = (w: World, p: Entity, npc: string) => {
  const it = w.interactables.find((i) => i.npc === npc)!;
  p.pos.x = it.wx + 0.5;
  p.pos.z = it.wz;
};

function mk(state: 'invaded' | 'cleared' | 'repairing' | 'repaired' = 'repaired', level = 20) {
  const w = new World(5);
  w.halfSize = WORLD.halfSize;
  w.walkHalf = WORLD.walkHalf ?? WORLD.halfSize;
  w.safeZones = safeZonesOf(VILLAGES);
  w.interactables = PLACED;
  const p = w.spawnPlayer(DEFAULT_LOADOUT, V.x, V.z + 2, 0, { level, xp: 0 });
  p.quests = newQuestLog();
  spawnVillages(w, villageSaves({ start: { state, sec: 0 } }));
  return { w, p };
}

// 0. Data checks.
ok(checkQuests().length === 0 && checkDialogs().length === 0, `quests/dialogs/npcs data valid (${[...checkQuests(), ...checkDialogs()].join('; ') || 'ok'})`);
ok(['elder', 'smith', 'gatherer', 'trader', 'master'].every((r) => NPCS.some((n) => n.role === r)), 'five NPC roles in npcs.json');

// 1. NPC unlocks follow the village state / repair stage.
{
  const present = (w: World) => NPCS.filter((n) => w.interactables.some((i) => i.npc === n.id)).map((n) => n.id).sort().join(',');
  ok(present(mk('invaded').w) === 'elder', 'invaded: only the elder');
  ok(present(mk('cleared').w) === 'elder,smith', 'cleared: elder + smith');
  const { w, p } = mk('cleared');
  p.pos.x = V.x + 30; // far away (no damage, no zone effects)
  startRepair(w, V.id);
  ok(present(w) === 'elder,smith', 'repairing stage 0: elder + smith');
  const stageTicks = Math.round((V.repair!.totalSec / V.repair!.stages) * TICK_RATE);
  for (let t = 0; t < stageTicks + 2; t++) w.step([]);
  ok(present(w) === 'elder,gatherer,smith', `repairing stage 1: + gatherer (${present(w)})`);
  for (let t = 0; t < stageTicks; t++) w.step([]);
  ok(present(w) === 'elder,gatherer,smith,trader', `repairing stage 2: + trader (${present(w)})`);
  for (let t = 0; t < stageTicks; t++) w.step([]);
  ok(w.villages[0].state === 'repaired' && present(w) === 'elder,gatherer,master,smith,trader', `repaired: + master (${present(w)})`);
  const g = NPCS_BY_ID.get('gatherer')!;
  ok(!npcUnlocked(g, { state: 'cleared', t: 1e6 }) && npcUnlocked(g, { state: 'repaired', t: 0 }), 'unlock is by state order (later states keep it)');
  // Drawn people follow the same unlock: hidden until unlocked, then walk in from their door.
  const pc = villagePeople(V, 'cleared', 0.2);
  ok(pc.find((x) => x.key === 'npc:smith')!.visible && !pc.find((x) => x.key === 'npc:master')!.visible, 'look: smith shown when cleared, master hidden');
  const door = V.buildings![NPCS_BY_ID.get('smith')!.from!.house].door;
  const sm = pc.find((x) => x.key === 'npc:smith')!;
  ok(Math.hypot(sm.x - V.x - door[0], sm.z - V.z - door[1]) < 1 && sm.walking, 'look: smith steps out of its house door');
}

// 2. Walk-in paths never cross a house / static (ruined and repaired look).
{
  const base = JSON.parse(readFileSync(new URL('../public/world/meadow.json', import.meta.url), 'utf8')) as WorldLayout;
  for (const rep of [false, true]) {
    const g = new StaticGrid(villageMix(base, () => rep).colliders);
    const blocked = (x: number, z: number) => g.hits(V.x + x, V.z + z, 0.25);
    const bad: string[] = [];
    for (const n of NPCS) if (n.village === V.id) for (const h of pathHits(npcRoute(V, n), blocked)) bad.push(`${n.id}@${h}`);
    V.villagers!.list.forEach((_, i) => pathHits(villagerRoute(V, i), blocked).forEach((h) => bad.push(`villager${i}@${h}`)));
    ok(bad.length === 0, `${rep ? 'repaired' : 'ruined'} look: no walk crosses statics${bad.length ? ' — ' + bad.slice(0, 5).join(' ') : ''}`);
  }
}

// 3. Gold drops: every kill, range per enemy, no effect on the material loot stream.
{
  const { w, p } = mk('repaired');
  const lootBefore = w.lootRng.state;
  const e = w.spawnEnemy('warrior', V.x + 40, V.z);
  w.events = [];
  dealDamage(w, p, e, 1e6);
  const gold = w.pickups.find((k) => k.material === GOLD_ID);
  const [lo, hi] = LOOT.gold!.drops.warrior;
  ok(!!gold && gold.count >= lo && gold.count <= hi, `warrior drops a gold stack ${gold?.count} (${lo}-${hi})`);
  const w2 = mk('repaired');
  const e2 = w2.w.spawnEnemy('warrior', V.x + 40, V.z);
  dealDamage(w2.w, w2.p, e2, 1e6);
  ok(w2.w.lootRng.state === w.lootRng.state && w.lootRng.state !== lootBefore, 'gold uses no loot RNG (material stream unchanged, deterministic)');
  let inRange = true;
  for (const [id, [a, b]] of Object.entries(LOOT.gold!.drops)) for (let k = 0; k < 200; k++) { const n = goldFor(id, k * 13 + 1, k * 7); if (n < a || n > b) inRange = false; }
  ok(inRange, 'gold amounts always within loot.json ranges');
  p.pos.x = gold!.x;
  p.pos.z = gold!.z;
  p.gold = ECONOMY.goldCap - 1;
  pickupSystem(w);
  ok(p.gold === ECONOMY.goldCap, `pickup fills gold up to the cap (${p.gold})`);
}

// 4. Trader: buy / sell, stock, gold cap, not enough gold, reach.
{
  const { w, p } = mk('repaired');
  near(w, p, 'trader');
  const T = (material: string, count: number, buy: boolean) => w.applyNow({ type: 'Trade', entityId: p.id, npc: 'trader', material, count, buy });
  ok(buyPrice('iron') === Math.ceil(sellPrice('iron') * ECONOMY.buyMult) && buyPrice('iron') > sellPrice('iron'), `buy price = ceil(sell × ${ECONOMY.buyMult}) (iron ${sellPrice('iron')} / ${buyPrice('iron')})`);
  p.gold = 5;
  ok(T('iron', 1, true).length === 0 && !p.materials!.iron && p.gold === 5, 'not enough gold: refused, nothing changes');
  p.gold = 1000;
  T('iron', 2, true);
  ok(p.materials!.iron === 2 && p.gold === 1000 - 2 * buyPrice('iron') && shopOf(w, 'trader').stock.iron === ECONOMY.stock.iron - 2, 'buy: gold paid, material in, stock down');
  T('iron', ECONOMY.stock.iron, true);
  ok(p.materials!.iron === 2, 'buy more than the stock: refused');
  T('iron', 2, false);
  ok(!p.materials!.iron && p.gold === 1000 - 2 * buyPrice('iron') + 2 * sellPrice('iron'), 'sell: material out, gold in');
  ok(T('cloth', 1, false).length === 0, 'sell what you do not have: refused');
  p.materials!.wood = 10;
  p.gold = ECONOMY.goldCap - 1;
  ok(T('wood', 10, false).length === 0 && p.materials!.wood === 10, 'sell over the gold cap: refused');
  for (let t = 0; t < ECONOMY.restockSec * TICK_RATE + 1; t++) w.tick++;
  ok(shopOf(w, 'trader').stock.iron === ECONOMY.stock.iron, `stock refills after ${ECONOMY.restockSec} s`);
  p.pos.x += 20;
  p.gold = 1000;
  T('wood', 1, true);
  ok(p.gold === 1000, 'out of reach: no trade');
  const { w: wi, p: pi } = mk('invaded');
  pi.gold = 1000;
  pi.pos.x = V.x + 2;
  pi.pos.z = V.z + 1.5;
  wi.applyNow({ type: 'Trade', entityId: pi.id, npc: 'trader', material: 'wood', count: 1, buy: true });
  ok(pi.gold === 1000, 'trader not unlocked (invaded): no trade');
}

// 5. Master: rank cost, level need, apply (cooldown refresh).
{
  const { w, p } = mk('repaired', 7);
  near(w, p, 'master');
  const s0 = SKILLS[0];
  const nx = nextRank(p, s0.id)!;
  ok(nx.rank === 2 && nx.gold > 0 && nx.level === s0.ranks[1].unlock.level, `next rank of ${s0.name}: 2, ${nx.gold} gold, Sv ${nx.level}`);
  p.gold = 0;
  ok(rankUpCheck(p, s0.id) === (p.level < nx.level ? 'level' : 'gold'), 'below the level need: level');
  p.level = nx.level;
  ok(rankUpCheck(p, s0.id) === 'gold', 'no gold: gold');
  p.gold = nx.gold;
  ok(rankUpCheck(p, s0.id) === 'materials', 'no materials: materials');
  for (const [m, n] of Object.entries(nx.materials)) p.materials![m] = n;
  const cd0 = p.skills[0].cooldownTotal;
  const evs = w.applyNow({ type: 'RankUp', entityId: p.id, npc: 'master', skill: s0.id });
  ok(evs.some((e) => e.type === 'rankUp' && e.result === 'ok') && p.skillRanks![s0.id] === 2 && p.gold === 0 && Object.keys(nx.materials).every((m) => !p.materials![m]), 'rank up: paid, rank 2');
  ok(p.skills[0].cooldownTotal < cd0, `rank 2 cooldown applied (${cd0} -> ${p.skills[0].cooldownTotal} ticks)`);
  ok(rankUpCheck(p, SKILLS[3].id) === 'locked', 'skill not unlocked yet: locked');
  p.skillRanks![s0.id] = s0.ranks.length;
  ok(nextRank(p, s0.id) === null && rankUpCheck(p, s0.id) === 'max', 'top rank: max');
  const back = parseSave(JSON.stringify(makeSave({ level: 10, xp: 0, loadout: DEFAULT_LOADOUT, x: 0, z: 0, skillRanks: { groundSlam: 2 }, gold: 123 })))!;
  ok(back.golem.skillRanks.groundSlam === 2 && back.golem.gold === 123, 'rank + gold kept in the save');
}

// 6. Repeatable quest: deliver, reward gold + XP, cooldown, then available again.
{
  const { w, p } = mk('repaired');
  near(w, p, 'gatherer');
  const q = QUESTS_BY_ID.get('gather_wood')!;
  ok(applyDialogAction(w, p, 'gatherer', { startQuest: q.id }) === 'ok', 'gatherer gives the wood quest');
  p.materials!.wood = 20;
  p.gold = 0;
  ok(applyDialogAction(w, p, 'gatherer', { deliver: q.id }) === 'ok' && applyDialogAction(w, p, 'gatherer', { completeQuest: q.id }) === 'ok', 'deliver + complete');
  ok(p.gold === q.rewards.gold && p.materials!.wood === 8 && questStatus(p.quests, q.id) === 'done', `reward ${p.gold} gold, wood spent`);
  ok(applyDialogAction(w, p, 'gatherer', { startQuest: q.id }) === 'state' && !questAvailable(p.quests, q.id), 'cooling down: cannot take it again');
  const save = parseSave(JSON.stringify(makeSave({ level: 1, xp: 0, loadout: DEFAULT_LOADOUT, x: 0, z: 0 }, undefined, new Date(), p.quests!)))!;
  ok((save.progress.cd?.[q.id] ?? 0) > 0 && save.progress.q[q.id]?.s === 'done', 'cooldown kept in the save');
  for (let t = 0; t < q.cooldownSec! * TICK_RATE + 2; t++) w.step([]);
  ok(questStatus(p.quests, q.id) === 'none' && questAvailable(p.quests, q.id) && !p.quests!.cd?.[q.id], `after ${q.cooldownSec} s: available again`);
}

// 7. Raider leash: from the village center, safeRadius + leashMargin.
{
  const { w } = mk('invaded');
  const c = w.camps.find((k) => k.id === raidCampId(V.id))!;
  const L = V.safeRadius + V.raiders!.leashMargin!;
  ok(c.leash === L && c.leashCenter === true, `raid camp leash ${c.leash} from the center (village ${V.safeRadius} + ${V.raiders!.leashMargin})`);
  const p = [...w.entities.values()].find((e) => e.kind === 'player')!;
  p.maxHp = p.hp = 1e9;
  // Lure: the golem stands well outside; raiders that chase must turn back at the leash.
  const e = w.get(c.slots[0].entityId)!;
  e.camp!.mode = 1;
  p.pos.x = V.x + L + 15;
  p.pos.z = V.z;
  let far = 0;
  for (let t = 0; t < 30 * 20; t++) {
    w.step([]);
    if (!w.isAlive(e)) break;
    far = Math.max(far, Math.hypot(e.pos.x - V.x, e.pos.z - V.z));
  }
  ok(far <= L + 1.5, `chasing raider never goes past the leash (max ${far.toFixed(1)} u, leash ${L})`);
}

// 8. Save v10: gold, cooldowns, intro flag; v9 opens (intro seen, 0 gold).
{
  const s = makeSave({ level: 3, xp: 5, loadout: DEFAULT_LOADOUT, x: 1, z: 2, gold: 777 }, undefined, new Date(), newQuestLog(), { introSeen: false });
  const back = parseSave(JSON.stringify(s))!;
  ok(SAVE_VERSION === 10 && back.version === 10 && back.golem.gold === 777 && back.introSeen === false, 'v10 round trip: gold + intro not seen');
  const v9 = JSON.parse(JSON.stringify(s));
  v9.version = 9;
  delete v9.introSeen;
  delete v9.golem.gold;
  const m = parseSave(JSON.stringify(v9))!;
  ok(m.version === 10 && m.golem.gold === 0 && m.introSeen === true, 'v9 -> v10: 0 gold, intro counted as seen');
  const big = parseSave(JSON.stringify({ ...s, golem: { ...s.golem, gold: 1e9 } }))!;
  ok(big.golem.gold === ECONOMY.goldCap, 'gold clamped to the cap on load');
  ok(INTRO.pages.length === 3 && INTRO.pages.every((p) => p.title && p.text), 'intro: 3 placeholder pages');
}

// 9. Smith crafts like the workshop (station reach not needed next to him).
{
  const { w, p } = mk('repaired');
  near(w, p, 'smith');
  const st = w.interactables.find((i) => i.type === 'craftStation')!;
  p.pos.x = st.wx + 5; // out of the station's reach, next to the smith
  const sm = w.interactables.find((i) => i.npc === 'smith')!;
  p.pos.x = sm.wx + (sm.wx - st.wx > 0 ? 1 : -1) * 1.5;
  p.pos.z = sm.wz + 1;
  const stationReach = Math.hypot(p.pos.x - st.wx, p.pos.z - st.wz) > st.range;
  w.events = [];
  w.step([{ type: 'Craft', entityId: p.id, limbId: 'nope' }]);
  const ev = w.events.find((e) => e.type === 'crafted');
  ok(stationReach && ev?.type === 'crafted' && ev.result !== 'noStation', `smith in reach: craft checked (${ev?.type === 'crafted' ? ev.result : '-'})`);
  forceVillageState(w, V.id, 'repaired');
}

if (bad) process.exit(1);
