// Village state machine (Aşama 15, R2/R3): invaded -> cleared -> repairing -> repaired, safe zone by state,
// raiders spawn once, clear objective, staged repair timing, save / snapshot, bubbles, workshop, staged layout.
import { readFileSync } from 'node:fs';
import { DEFAULT_LOADOUT, DIALOGS_BY_ID, NPCS, VILLAGES, WORLD } from '../src/sim/data';
import { TICK_RATE } from '../src/sim/constants';
import { combatBlockedAt, PLACED, safeZonesOf, zoneAt } from '../src/sim/interact';
import { applyDialogAction, newQuestLog, questStatus } from '../src/sim/quests';
import { resolveNode } from '../src/sim/dialog';
import { dealDamage } from '../src/sim/systems/combat';
import { World, CORPSE_TICKS } from '../src/sim/World';
import { fireLevel, forceVillageState, itemStages, raidCampId, repairedItems, repairStage, respawnPoint, saveVillages, spawnVillages, stagesDone, startRepair, villageSaves, villageStateMap } from '../src/sim/village';
import { pickBubbles, BUBBLES } from '../src/game/bubbles';
import { villagePeople } from '../src/game/villagers';
import { applyVillageState, villageChunkKeys, villageMix, INSTANCE_STRIDE, type WorldLayout } from '../src/world/layout';
import { makeSave, parseSave } from '../src/save/save';
import type { SimEvent } from '../src/sim/events';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} raid: ${m}`);
  if (!c) bad++;
};

const V = VILLAGES[0];
const npc = NPCS[0];
const total = V.raiders!.members.reduce((n, m) => n + m.count, 0);

function mk(state = villageSaves(), at = { x: V.x, z: V.z + 2 }) {
  const w = new World(11);
  w.halfSize = WORLD.halfSize;
  w.walkHalf = WORLD.walkHalf ?? WORLD.halfSize;
  w.safeZones = safeZonesOf(VILLAGES);
  w.interactables = PLACED;
  const p = w.spawnPlayer(DEFAULT_LOADOUT, at.x, at.z, 0, { level: 10, xp: 0 });
  p.maxHp = p.hp = 1e9; // the raiders fight back: keep the golem standing through the long waits
  p.quests = newQuestLog();
  spawnVillages(w, state);
  return { w, p };
}
const raid = (w: World) => w.camps.find((c) => c.id === raidCampId(V.id))!;
const aliveRaiders = (w: World) => raid(w).slots.filter((s) => (s.entityId ? w.isAlive(w.get(s.entityId)) : s.alive)).length;
function killAll(w: World, p: ReturnType<typeof mk>['p'], n = Infinity): SimEvent[] {
  const evs: SimEvent[] = [];
  let k = 0;
  for (const s of raid(w).slots) {
    const e = s.entityId ? w.get(s.entityId) : undefined;
    if (!e || !w.isAlive(e) || k >= n) continue;
    dealDamage(w, p, e, 1e7);
    k++;
  }
  w.step([]);
  evs.push(...w.events);
  return evs;
}
const step = (w: World, sec: number, out: SimEvent[] = []) => {
  for (let i = 0; i < Math.round(sec * TICK_RATE); i++) {
    w.step([]);
    out.push(...w.events);
  }
  return out;
};

// 1. New game: invaded, raiders inside (6 minion + 3 rogue), zone off, elder outside, workshop closed.
{
  const { w, p } = mk();
  ok(w.villages.length === 1 && w.villages[0].state === 'invaded' && V.defaultState === 'invaded', 'new game: village invaded');
  const c = raid(w);
  const kinds = c.slots.map((s) => s.enemy).sort().join();
  ok(c.once === true && c.slots.length === total && total === 9 && kinds === 'minion,minion,minion,minion,minion,minion,rogue,rogue,rogue', `raiders: ${total} (6 minion + 3 rogue), a once-camp`);
  ok(c.slots.every((s) => Math.hypot(s.x - V.x, s.z - V.z) < V.safeRadius), 'every raider home is inside the village');
  ok(w.safeZones[0].off === true && zoneAt(w.safeZones, V.x, V.z) < 0 && !combatBlockedAt(w.safeZones, p.pos.x, p.pos.z), 'invaded: safe zone off, combat allowed inside (allowCombatInside in effect)');
  const elder = w.interactables.find((i) => i.npc === npc.id)!;
  ok(Math.hypot(elder.wx - V.x, elder.wz - V.z) > V.safeRadius, `elder waits outside the village (${Math.hypot(elder.wx - V.x, elder.wz - V.z).toFixed(1)} u > ${V.safeRadius})`);
  const st = w.interactables.find((i) => i.type === 'craftStation')!;
  p.pos.x = st.wx;
  p.pos.z = st.wz;
  p.materials = { wood: 99, stone: 99, bone: 99, iron: 99, crystal: 99, ember: 99 };
  w.step([{ type: 'Craft', entityId: p.id, limbId: 'arm_rare' } as never]);
  ok(w.events.some((e) => e.type === 'crafted' && e.result === 'invaded'), 'workshop closed while invaded (craft refused: invaded)');
  ok(respawnPoint(villageStateMap(w)).x === V.x + V.outsideSpawn!.x && Math.hypot(WORLD.respawn.x - V.x, WORLD.respawn.z - V.z) < V.safeRadius, 'death while invaded: respawn outside (the usual point is inside)');
  ok(resolveNode(DIALOGS_BY_ID.get(npc.dialog)!, 'root', { log: p.quests, mats: {}, villages: villageStateMap(w) })?.id === 'intro', 'dialog: elder outside -> intro');
}

// 2. Clear objective + invaded -> cleared: zone on, elder in, villagers out, workshop open.
{
  const { w, p } = mk();
  const el = w.interactables.find((i) => i.npc === npc.id)!;
  p.pos.x = el.wx + 1;
  p.pos.z = el.wz;
  ok(applyDialogAction(w, p, npc.id, { startQuest: 'clear_raiders' }) === 'ok', 'Q1 "Köyü kurtar" started');
  p.pos.x = V.x;
  p.pos.z = V.z + 2;
  killAll(w, p, 4);
  ok(p.quests!.q.clear_raiders.p[0] === 4 && questStatus(p.quests, 'clear_raiders') === 'active' && w.villages[0].state === 'invaded', 'clear 4/9: active, still invaded');
  const evs = killAll(w, p);
  ok(w.villages[0].state === 'cleared' && evs.some((e) => e.type === 'villageState' && e.state === 'cleared'), 'every raider dead: cleared (event)');
  ok(p.quests!.q.clear_raiders.p[0] === total && questStatus(p.quests, 'clear_raiders') === 'ready', 'clear 9/9: quest ready');
  ok(w.safeZones[0].off === false && zoneAt(w.safeZones, V.x, V.z) === 0 && combatBlockedAt(w.safeZones, V.x, V.z + 2), 'cleared: safe zone on again, combat blocked inside');
  const el2 = w.interactables.find((i) => i.npc === npc.id)!;
  ok(Math.hypot(el2.wx - V.x, el2.wz - V.z) < 5, 'elder now near the village center');
  const cleared = NPCS.filter((n) => !n.unlock || n.unlock.state === 'invaded' || n.unlock.state === 'cleared').length; // elder + smith (Aşama 16)
  ok(w.npcBlockers.length === cleared + V.villagers!.list.length, `villagers out: ${w.npcBlockers.length - cleared} body circles + ${cleared} NPC`);
  ok(resolveNode(DIALOGS_BY_ID.get(npc.dialog)!, 'root', { log: p.quests, mats: {}, villages: villageStateMap(w) })?.id === 'raiders_done', 'dialog: cleared + ready -> raiders_done');
  const st = w.interactables.find((i) => i.type === 'craftStation')!;
  p.pos.x = st.wx;
  p.pos.z = st.wz;
  w.step([{ type: 'Craft', entityId: p.id, limbId: 'arm_rare' } as never]);
  ok(w.events.some((e) => e.type === 'crafted' && e.result !== 'invaded' && e.result !== 'noStation'), 'cleared: workshop open');
}

// 3. Raiders spawn once: no refill, also not after the camp sleeps and wakes again.
{
  const { w, p } = mk();
  killAll(w, p, 3);
  step(w, (CORPSE_TICKS / TICK_RATE) + 120);
  ok(aliveRaiders(w) === total - 3, `after 2 min: still ${aliveRaiders(w)} alive (no refill)`);
  p.pos.x = V.x + 120; // far: the camp goes dormant
  step(w, 200);
  ok(!raid(w).active, 'camp dormant far away');
  p.pos.x = V.x;
  step(w, 2);
  ok(raid(w).active && aliveRaiders(w) === total - 3, 'woken again: the dead stay dead');
  killAll(w, p);
  step(w, 300);
  ok(aliveRaiders(w) === 0 && w.villages[0].state === 'cleared', 'cleared camp never refills (5 min)');
}

// 4. Staged repair: only from cleared, 3 stages over 180 s of sim time, then repaired.
{
  const { w, p } = mk();
  ok(!startRepair(w, V.id), 'no repair while invaded');
  killAll(w, p);
  const t0 = w.tick;
  ok(startRepair(w, V.id) && w.villages[0].state === 'repairing', 'cleared -> repairing (Q2 reward path)');
  const evs = step(w, V.repair!.totalSec + 1);
  const stages = evs.filter((e) => e.type === 'villageStage') as Extract<SimEvent, { type: 'villageStage' }>[];
  ok(V.repair!.totalSec === 180 && V.repair!.stages === 3 && stages.map((e) => e.stage).join() === '1,2,3', `stage events 1,2,3 (${stages.length})`);
  ok(repairStage(V, 60 * TICK_RATE - 1) === 0 && repairStage(V, 60 * TICK_RATE) === 1 && repairStage(V, 120 * TICK_RATE) === 2 && repairStage(V, 180 * TICK_RATE) === 3, 'stage k done at k × 60 s');
  ok(w.villages[0].state === 'repaired' && evs.some((e) => e.type === 'villageState' && e.state === 'repaired') && w.tick - t0 > 180 * TICK_RATE, 'repaired after 180 s');
  ok(stagesDone(V, { state: 'repaired', t: 0 }) === 3 && stagesDone(V, { state: 'cleared', t: 9999 }) === 0, 'stages shown: none before repairing, all when repaired');
  const st = itemStages(V);
  ok(V.buildings!.every((b) => st[b.item] === b.stage) && st.every((s) => s >= 1 && s <= 3), 'every village item has a stage (buildings own theirs, the rest the nearest)');
  const sets = [1, 2, 3].map((k) => V.buildings!.filter((b) => b.stage === k).length);
  ok(sets.every((n) => n > 0 && n < V.buildings!.length), `each stage repairs only a subset (${sets.join('/')} houses)`);
}

// 5. Fire level: full while invaded, falls over extinguishSec once cleared, out later.
{
  const T = V.extinguishSec! * TICK_RATE;
  ok(fireLevel(V, { state: 'invaded', t: 5 }) === 1 && Math.abs(fireLevel(V, { state: 'cleared', t: T / 2 }) - 0.5) < 1e-9 && fireLevel(V, { state: 'cleared', t: T }) === 0 && fireLevel(V, { state: 'repairing', t: 0 }) === 0, `fire 1 -> 0,5 at ${V.extinguishSec / 2} s -> 0 (extinguishSec ${V.extinguishSec})`);
}

// 6. Save + snapshot: state, seconds, killed raider slots survive; old looks mapped (interact.test covers v1-v8).
{
  const { w, p } = mk();
  killAll(w, p, 2);
  step(w, 1);
  const saved = parseSave(JSON.stringify(makeSave({ level: 1, xp: 0, loadout: DEFAULT_LOADOUT, x: 0, z: 0 }, saveVillages(w))))!;
  ok(saved.world.villages[V.id].state === 'invaded' && saved.world.villages[V.id].dead?.length === 2, 'save: invaded with 2 killed raider slots');
  const again = mk(saved.world.villages);
  ok(aliveRaiders(again.w) === total - 2, 'load: killed raiders stay dead');
  forceVillageState(w, V.id, 'cleared');
  startRepair(w, V.id);
  step(w, 61);
  const sv = saveVillages(w);
  const re = mk(villageSaves(JSON.parse(JSON.stringify(sv))));
  ok(sv[V.id].state === 'repairing' && re.w.villages[0].state === 'repairing' && repairStage(V, re.w.villages[0].t) === 1, `repairing at ${sv[V.id].sec} s saved and resumed at stage 1`);
  const snap = World.deserialize(JSON.parse(JSON.stringify(w.serialize())));
  ok(snap.villages[0].state === 'repairing' && snap.villages[0].t === w.villages[0].t, 'world snapshot v13 keeps the villages');
}

// 7. Villagers and bubbles: placement by state, deterministic lines, at most maxShown, proximity.
{
  const cleared = NPCS.filter((n) => !n.unlock || n.unlock.state === 'invaded' || n.unlock.state === 'cleared').length;
  const inv = villagePeople(V, 'invaded', 0);
  const elder = inv.find((x) => x.key === `npc:${npc.id}`)!;
  ok(inv.filter((x) => x.visible).length === 1 && Math.hypot(elder.x - V.x, elder.z - V.z) > V.safeRadius, 'invaded: only the elder, outside; villagers inside the houses');
  const out0 = villagePeople(V, 'cleared', 0.5), out9 = villagePeople(V, 'cleared', 60);
  const door = V.buildings![V.villagers!.list[0].house].door;
  const v0 = out0.find((x) => x.key === 'villager:0')!;
  ok(Math.hypot(v0.x - (V.x + door[0]), v0.z - (V.z + door[1])) < 1.5 && v0.walking && !out0[out0.length - 1].visible, 'cleared: first villager steps out of its door, later ones still inside');
  const present = out9.filter((x) => x.visible);
  ok(present.every((x) => !x.walking) && present.length === 6 + cleared && V.villagers!.list.length === 6, `a minute later: 6 villagers + ${cleared} NPC standing at their spots (later NPCs not yet)`);
  const far = BUBBLES.helpRadius + 1;
  ok(pickBubbles(inv, 'invaded', elder.x + BUBBLES.helpRadius - 1, elder.z, 3).length === 1 && pickBubbles(inv, 'invaded', elder.x + far, elder.z, 3).length === 0, `help bubble from ${BUBBLES.helpRadius} u, not beyond`);
  ok(BUBBLES.helpRadius >= 35 && BUBBLES.lines.help.includes('Yardım edin!') && BUBBLES.lines.thanks.some((l) => l.includes('Taş golem gerçekmiş')), 'lines from bubbles.json (help + thanks)');
  const many = [...out9, ...out9.map((x) => ({ ...x, key: x.key + 'b' }))];
  let maxSeen = 0;
  for (let t = 0; t < 60; t += 0.25) maxSeen = Math.max(maxSeen, pickBubbles(many, 'cleared', V.x, V.z, t).length);
  ok(maxSeen === BUBBLES.maxShown && BUBBLES.maxShown === 4, `never more than ${BUBBLES.maxShown} at once (seen ${maxSeen})`);
  const a = JSON.stringify(pickBubbles(out9, 'cleared', V.x, V.z, 17.3)), b = JSON.stringify(pickBubbles(out9, 'cleared', V.x, V.z, 17.3));
  ok(a === b && a.length > 2, 'line choice deterministic (same time -> same lines)');
  ok(pickBubbles(out9, 'cleared', V.x + 100, V.z, 17.3).length === 0, 'no bubbles far away');
}

// 8. Staged layout: per item ruined / repaired, chunk keys, colliders between the two looks.
{
  const base = JSON.parse(readFileSync(new URL('../public/world/meadow.json', import.meta.url), 'utf8')) as WorldLayout;
  const count = (l: WorldLayout) => Object.values(l.chunks).reduce((n, c) => n + c.length / INSTANCE_STRIDE, 0);
  const ruined = applyVillageState(base, 'ruined'), clean = applyVillageState(base, 'clean');
  const m0 = villageMix(base, repairedItems(V, { state: 'cleared', t: 0 })), m3 = villageMix(base, repairedItems(V, { state: 'repaired', t: 0 }));
  ok(count(m0) === count(ruined) && count(m3) === count(clean) && m0.colliders.boxes.length === ruined.colliders.boxes.length && m3.colliders.circles.length === clean.colliders.circles.length, 'mix: no stage = ruined look, all stages = clean look (decor + colliders)');
  const m1 = villageMix(base, repairedItems(V, { state: 'repairing', t: 60 * TICK_RATE }));
  ok(JSON.stringify(m1.chunks) !== JSON.stringify(m0.chunks) && JSON.stringify(m1.chunks) !== JSON.stringify(m3.chunks), 'stage 1: a look between the two');
  const keys = villageChunkKeys(base);
  const same = Object.keys(base.chunks).filter((k) => !keys.includes(k)).every((k) => m1.chunks[k] === base.chunks[k]);
  ok(keys.length > 0 && keys.length <= 9 && same, `only ${keys.length} village chunks change, the rest shared`);
}

if (bad) process.exit(1);
console.log('raid: ok');
