// Quests + dialogs + NPCs (5e): objective types, delivery spends / refuses,
// dialog conditions and actions, village reward, combat block in a safe zone,
// save migration, data validation.
import { DEFAULT_LOADOUT, DIALOGS_BY_ID, NPCS, QUESTS, QUESTS_BY_ID, RECIPES, VILLAGES, type QuestDef } from '../src/sim/data';
import { checkDialogs, checkQuests } from '../src/sim/contentCheck';
import { condOk, resolveNode, visibleChoices } from '../src/sim/dialog';
import { combatBlockedAt, PLACED, safeZonesOf } from '../src/sim/interact';
import { applyDialogAction, newQuestLog, questStatus, questSummary, questSystem } from '../src/sim/quests';
import { dealDamage } from '../src/sim/systems/combat';
import { World } from '../src/sim/World';
import { makeSave, parseSave, SAVE_VERSION } from '../src/save/save';
import { spawnVillages, villageSaves } from '../src/sim/village';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} quests: ${m}`);
  if (!c) bad++;
};

const V = VILLAGES[0];
const npc = NPCS[0];
const npcAt = { x: V.x + npc.x, z: V.z + npc.z };

/** World with the village zones + interactables, golem next to the NPC. */
function setup(mats: Record<string, number> = {}) {
  const w = new World(7);
  w.campSleep = false;
  w.safeZones = safeZonesOf(VILLAGES);
  w.interactables = PLACED;
  const p = w.spawnPlayer(DEFAULT_LOADOUT, npcAt.x + 1, npcAt.z, 0, { level: 3, xp: 0 }, [], mats);
  p.quests = newQuestLog();
  return { w, p };
}
const kill = (w: World, p: ReturnType<typeof setup>['p'], defId: string, x = p.pos.x + 2, z = p.pos.z) => {
  const e = w.spawnEnemy(defId, x, z);
  e.spawnTicks = 0;
  e.armor = 0;
  w.events = [];
  dealDamage(w, p, e, 100000);
  questSystem(w);
  return w.events;
};
/** Test-only quests (registered in the id map, not in quests.json). */
function testQuest(q: Omit<QuestDef, 'name' | 'desc'>): QuestDef {
  const def = { name: q.id, desc: '', ...q } as QuestDef;
  QUESTS_BY_ID.set(def.id, def);
  return def;
}

// 0. Data validation (real files clean; broken samples caught).
{
  const qe = checkQuests(), de = checkDialogs();
  ok(qe.length === 0, `quests.json valid${qe.length ? ': ' + qe.join('; ') : ''}`);
  ok(de.length === 0, `dialogs.json + npcs valid${de.length ? ': ' + de.join('; ') : ''}`);
  const broken = checkQuests([
    { id: 'a', name: 'A', desc: '', giver: 'nobody', turnIn: null, objectives: [{ type: 'kill', enemy: 'dragon', count: 2 }], rewards: {} },
    { id: 'a', name: 'B', desc: '', giver: null, turnIn: null, objectives: [{ type: 'fly' } as never, { type: 'deliver', materials: { gold: 3 } }, { type: 'craft', limb: 'arm_x', count: 0 }], rewards: { materials: { gems: 1 } }, next: 'zzz' },
  ]);
  for (const want of ['unknown giver', "unknown enemy 'dragon'", 'repeated', "unknown objective type 'fly'", "unknown material 'gold'", "unknown limb 'arm_x'", 'positive integer', "unknown material 'gems'", "unknown next quest 'zzz'"])
    ok(broken.some((e) => e.includes(want)), `validator catches: ${want}`);
  const d = DIALOGS_BY_ID.get(npc.dialog)!;
  const bd = checkDialogs([{ id: 'x', start: 'nope', nodes: { a: { text: 't', choices: [{ text: 'c', goto: 'missing', if: [{ quest: 'q?', is: 'active' }], actions: [{ startQuest: 'q?' }] }] } } }]);
  for (const want of ["start node 'nope' missing", "goto 'missing' missing", "unknown quest 'q?'"]) ok(bd.some((e) => e.includes(want)), `dialog validator catches: ${want}`);
  ok(!!d && NPCS.length >= 1 && PLACED.some((i) => i.action === 'talk' && i.npc === npc.id && i.label === 'Konuş'), 'NPC is an interactable ("Konuş")');
}

// 1. kill objective (any enemy / one type), shared range, quest ready -> turn in -> rewards.
{
  const { w, p } = setup();
  // Aşama 15: Q1 is a clear objective now (tests/village.test.ts); the kill objective type is tested on a test quest like the old Q1.
  testQuest({ id: 't_kill_any', giver: 'elder', turnIn: 'elder', objectives: [{ type: 'kill', enemy: null, count: 8, label: 'Yaratık öldür' }], rewards: { xp: 60, materials: { wood: 4, stone: 2 } } });
  ok(applyDialogAction(w, p, npc.id, { startQuest: 't_kill_any' }) === 'ok' && questStatus(p.quests, 't_kill_any') === 'active', 'start quest');
  ok(applyDialogAction(w, p, npc.id, { startQuest: 't_kill_any' }) === 'state', 'no double start');
  ok(applyDialogAction(w, p, 'someone', { startQuest: 'return_goods' }) === 'notGiver', 'only its giver starts it');
  for (let i = 0; i < 7; i++) kill(w, p, ['minion', 'rogue', 'warrior', 'mage'][i % 4]);
  ok(p.quests!.q.t_kill_any.p[0] === 7 && questStatus(p.quests, 't_kill_any') === 'active', 'kill 7/8: still active');
  ok(questSummary(p.quests, p.materials!, () => 'Muhtar')!.includes('7/8'), `HUD line: "${questSummary(p.quests, p.materials!, () => 'Muhtar')}"`);
  kill(w, p, 'minion', p.pos.x + 200, p.pos.z);
  ok(p.quests!.q.t_kill_any.p[0] === 7, 'kill far away (outside the share range) does not count');
  const evs = kill(w, p, 'minion');
  ok(questStatus(p.quests, 't_kill_any') === 'ready' && evs.some((e) => e.type === 'quest' && e.what === 'ready'), 'kill 8/8: ready (event)');
  kill(w, p, 'minion');
  ok(p.quests!.q.t_kill_any.p[0] === 8, 'counter stops at the target');
  const xp0 = p.xp ?? 0, lvl0 = p.level;
  w.events = [];
  ok(applyDialogAction(w, p, npc.id, { completeQuest: 't_kill_any' }) === 'ok' && questStatus(p.quests, 't_kill_any') === 'done', 'turn in: done');
  ok((p.xp ?? 0) > xp0 || p.level > lvl0, 'XP reward paid');
  ok(p.materials!.wood === 4 && p.materials!.stone === 2, 'material reward paid');
  ok(applyDialogAction(w, p, npc.id, { completeQuest: 't_kill_any' }) === 'state', 'no double completion');

  const typed = testQuest({ id: 't_kill_mage', giver: null, turnIn: null, objectives: [{ type: 'kill', enemy: 'mage', count: 2 }], rewards: { xp: 5 } });
  applyDialogAction(w, p, npc.id, { startQuest: typed.id });
  kill(w, p, 'minion');
  kill(w, p, 'mage');
  ok(p.quests!.q.t_kill_mage.p[0] === 1, 'typed kill: only that enemy counts');
  const e2 = kill(w, p, 'mage');
  ok(questStatus(p.quests, typed.id) === 'done' && e2.some((e) => e.type === 'quest' && e.what === 'done'), 'no turn-in NPC: completes by itself');
}

// 2. deliver: refused when short, spends exactly the amounts; then village reward event.
{
  const { w, p } = setup({ wood: 10, stone: 7, iron: 9 });
  p.quests!.q.clear_raiders = { s: 'done', p: [8] };
  applyDialogAction(w, p, npc.id, { startQuest: 'return_goods' });
  const ctx = () => ({ log: p.quests, mats: p.materials! });
  ok(!condOk({ canDeliver: 'return_goods' }, ctx()), 'canDeliver false with 7/8 stone');
  ok(applyDialogAction(w, p, npc.id, { deliver: 'return_goods' }) === 'materials' && p.materials!.stone === 7 && p.materials!.wood === 10, 'short: refused, nothing spent');
  ok(applyDialogAction(w, p, npc.id, { completeQuest: 'return_goods' }) === 'state', 'cannot complete before delivering');
  p.materials!.stone = 8;
  ok(condOk({ canDeliver: 'return_goods' }, ctx()) && condOk({ hasMaterials: { wood: 10 } }, ctx()) && !condOk({ hasMaterials: { wood: 11 } }, ctx()), 'material conditions');
  ok(applyDialogAction(w, p, npc.id, { deliver: 'return_goods' }) === 'ok', 'deliver ok');
  ok(p.materials!.wood === undefined && p.materials!.stone === undefined && p.materials!.iron === 4, 'delivered materials spent (10 wood, 8 stone, 5 of 9 iron)');
  ok(questStatus(p.quests, 'return_goods', p.materials) === 'ready' && !condOk({ canDeliver: 'return_goods' }, ctx()), 'after delivery: ready, no second delivery');
  w.events = [];
  spawnVillages(w, villageSaves({ [V.id]: { state: 'cleared', sec: 5 } }));
  applyDialogAction(w, p, npc.id, { completeQuest: 'return_goods' });
  const ve = w.events.find((e) => e.type === 'villageState');
  ok(!!ve && ve.type === 'villageState' && ve.village === V.id && ve.state === 'repairing' && w.villages[0].state === 'repairing', 'completing: repair starts (cleared -> repairing event)');
}

// 3. collect (read live, not spent), craft (any / one limb), reach.
{
  const { w, p } = setup({ bone: 2 });
  const col = testQuest({ id: 't_collect', giver: null, turnIn: 'elder', objectives: [{ type: 'collect', material: 'bone', count: 3 }], rewards: {} });
  applyDialogAction(w, p, npc.id, { startQuest: col.id });
  ok(questStatus(p.quests, col.id, p.materials) === 'active', 'collect 2/3: active');
  p.materials!.bone = 3;
  ok(questStatus(p.quests, col.id, p.materials) === 'ready', 'collect 3/3: ready');
  applyDialogAction(w, p, npc.id, { completeQuest: col.id });
  ok(p.materials!.bone === 3, 'collect does not spend');

  const r = RECIPES[0];
  const anyCraft = testQuest({ id: 't_craft_any', giver: null, turnIn: 'elder', objectives: [{ type: 'craft', limb: null, count: 1 }], rewards: {} });
  const oneCraft = testQuest({ id: 't_craft_one', giver: null, turnIn: 'elder', objectives: [{ type: 'craft', limb: RECIPES[1].limb, count: 1 }], rewards: {} });
  applyDialogAction(w, p, npc.id, { startQuest: anyCraft.id });
  applyDialogAction(w, p, npc.id, { startQuest: oneCraft.id });
  const station = PLACED.find((i) => i.type === 'craftStation')!;
  p.pos.x = station.wx;
  p.pos.z = station.wz + 1;
  Object.assign(p.materials!, r.cost);
  w.step([{ type: 'Craft', entityId: p.id, limbId: r.limb }]);
  ok(questStatus(p.quests, anyCraft.id) === 'ready' && questStatus(p.quests, oneCraft.id) === 'active', `craft: any limb counts, a specific one only for ${RECIPES[1].limb}`);

  const reach = testQuest({ id: 't_reach', giver: null, turnIn: 'elder', objectives: [{ type: 'reach', village: V.id, r: 4 }], rewards: {} });
  applyDialogAction(w, p, npc.id, { startQuest: reach.id });
  w.step([]);
  ok(questStatus(p.quests, reach.id) === 'active', 'reach: not there yet');
  p.pos.x = V.x;
  p.pos.z = V.z - 1;
  w.step([]);
  ok(questStatus(p.quests, reach.id) === 'ready', 'reach: arrived -> ready');
}

// 4. Dialog: routing by quest state, conditional choices, Dialog command near the NPC only.
{
  const d = DIALOGS_BY_ID.get(npc.dialog)!;
  const { w, p } = setup();
  const ctx = () => ({ log: p.quests, mats: p.materials! });
  ok(resolveNode(d, d.start, ctx())?.id === 'intro', 'new golem: intro');
  ok(visibleChoices(resolveNode(d, 'intro', ctx())!.node, ctx()).length === 2, 'flag not set: first-time choice shown (2 of 3)');
  applyDialogAction(w, p, npc.id, { setFlag: 'elder_met' });
  ok(condOk({ flag: 'elder_met', set: true }, ctx()) && visibleChoices(d.nodes.intro, ctx()).some((c) => c.choice.text === 'Yardım ederim.'), 'flag set: other choice');
  w.step([{ type: 'Dialog', entityId: p.id, npc: npc.id, action: { startQuest: 'clear_raiders' } }]);
  ok(questStatus(p.quests, 'clear_raiders') === 'active' && resolveNode(d, d.start, ctx())?.id === 'raiders_wait', 'Dialog command starts the quest; route -> raiders_wait');
  p.quests!.q.clear_raiders.p[0] = 9;
  ok(resolveNode(d, d.start, ctx())?.id === 'raiders_done', 'ready -> raiders_done');
  const far = setup();
  far.p.pos.x += 30;
  far.w.step([{ type: 'Dialog', entityId: far.p.id, npc: npc.id, action: { startQuest: 'clear_raiders' } }]);
  ok(questStatus(far.p.quests, 'clear_raiders') === 'none', 'Dialog command refused away from the NPC');
  const evs = w.applyNow({ type: 'Dialog', entityId: p.id, npc: npc.id, action: { completeQuest: 'clear_raiders' } });
  ok(questStatus(p.quests, 'clear_raiders') === 'done' && evs.some((e) => e.type === 'quest' && e.what === 'done') && w.tick === 1, 'applyNow: applied between ticks (tick not advanced), events returned');
  p.quests!.q.return_goods = { s: 'active', p: [0] };
  ok(resolveNode(d, d.start, ctx())?.id === 'goods' && !visibleChoices(d.nodes.goods, ctx()).some((c) => c.choice.actions?.some((a) => 'deliver' in a)), 'goods: deliver choice hidden without materials');
  Object.assign(p.materials!, { wood: 10, stone: 8, iron: 5 });
  ok(visibleChoices(d.nodes.goods, ctx()).length === 2, 'goods: deliver choice shown with materials');
}

// 5. Safe zone: no attack / skill inside (flag off); outside fine; flag on allows it.
{
  const { w, p } = setup();
  p.pos.x = V.x;
  p.pos.z = V.z;
  ok(combatBlockedAt(w.safeZones, p.pos.x, p.pos.z), 'inside: combat blocked (allowCombatInside false)');
  w.step([{ type: 'Attack', entityId: p.id, targetId: 0 }, { type: 'UseSkill', entityId: p.id, slot: 0 }]);
  ok(p.attack.cooldownTicks === 0 && p.skills[0].cooldownTicks === 0 && w.events.filter((e) => e.type === 'combatBlocked').length === 2, 'inside: attack + skill refused, warning events');
  p.pos.x = V.x + V.safeRadius + 2;
  w.step([{ type: 'Attack', entityId: p.id, targetId: 0 }, { type: 'UseSkill', entityId: p.id, slot: 0 }]);
  ok(p.attack.cooldownTicks > 0 && p.skills[0].cooldownTicks > 0, 'outside: attack + skill work');
  const open = setup();
  open.w.safeZones = safeZonesOf(VILLAGES.map((v) => ({ ...v, allowCombatInside: true })));
  open.p.pos.x = V.x;
  open.p.pos.z = V.z;
  open.w.step([{ type: 'Attack', entityId: open.p.id, targetId: 0 }]);
  ok(open.p.attack.cooldownTicks > 0, 'allowCombatInside true: attack works inside');
  // enemies still stay out / don't target (rule unchanged, see interact.test.ts)
}

// 6. Save v5: quest log + flags kept; v1-v4 load with an empty log; bad entries dropped.
{
  const log = newQuestLog();
  log.q.clear_raiders = { s: 'active', p: [5] };
  log.q.return_goods = { s: 'done', p: [1] };
  log.flags.push('elder_met');
  const g = { level: 4, xp: 3, loadout: DEFAULT_LOADOUT, inventory: [], materials: { wood: 2 }, x: 1, z: 2 };
  const s = makeSave(g, { start: { state: 'repaired', sec: 0 } }, new Date(), log);
  const back = parseSave(JSON.stringify(s))!;
  ok(back.version === SAVE_VERSION && back.progress.q.clear_raiders.p[0] === 5 && back.progress.q.return_goods.s === 'done' && back.progress.flags[0] === 'elder_met' && back.world.villages.start.state === 'repaired', 'v6: quests, flags, village kept');
  log.q.clear_raiders.p[0] = 6;
  ok(back.progress.q.clear_raiders.p[0] === 5, 'save holds a copy');
  const junk = parseSave(JSON.stringify({ ...s, progress: { q: { nope: { s: 'active', p: [1] }, clear_raiders: { s: 'weird', p: [] }, return_goods: { s: 'active', p: [-3, 'x'] } }, flags: ['ok', 7, ''] } }))!;
  ok(!('nope' in junk.progress.q) && !('clear_raiders' in junk.progress.q) && junk.progress.q.return_goods.p[0] === 0 && junk.progress.flags.length === 1, 'unknown quest / bad state dropped, counters clamped, bad flags dropped');
  for (const v of [1, 2, 3, 4]) {
    const old = { ...s, version: v } as Record<string, unknown>;
    delete old.progress;
    if (v < 4) old.world = { village: 'clean' };
    const m = parseSave(JSON.stringify(old))!;
    ok(m.version === SAVE_VERSION && Object.keys(m.progress.q).length === 0 && m.progress.flags.length === 0 && m.golem.level === 4, `v${v} save -> current, empty quest log`);
  }
  // a whole quest line: questSummary for each state
  ok(QUESTS.length >= 2 && QUESTS.every((q) => questSummary({ q: { [q.id]: { s: 'active', p: q.objectives.map(() => 0) } }, flags: [] }, {}, () => 'X') !== null), 'every quest has a HUD line');
}

if (bad) process.exit(1);
console.log('quests: ok');
