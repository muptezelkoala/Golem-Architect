// 5f: NPC body collision, quest markers, quests screen data, village fade
// order, craft note reset logic, combat paths in a safe zone, bot determinism.
import { DEFAULT_LOADOUT, NPCS, QUESTS, VILLAGES } from '../src/sim/data';
import { npcBlockers, PLACED, safeZonesOf } from '../src/sim/interact';
import { newQuestLog, npcMarker, questAvailable, questList } from '../src/sim/quests';
import { World } from '../src/sim/World';
import { VillageFade } from '../src/game/villageFade';
import { PlayBot } from '../tools/bot/bot';

let bad = 0, n = 0;
const ok = (c: boolean, m: string) => {
  n++;
  console.log(`${c ? 'ok  ' : 'FAIL'} explore: ${m}`);
  if (!c) bad++;
};

const V = VILLAGES[0];
const npc = NPCS[0];
const at = { x: V.x + npc.x, z: V.z + npc.z };

function world() {
  const w = new World(3);
  w.campSleep = false;
  w.safeZones = safeZonesOf(VILLAGES);
  w.interactables = PLACED;
  w.npcBlockers = npcBlockers();
  return w;
}

// 1. NPC body: the golem can't walk through, enemies can.
{
  ok((npc.radius ?? 0) > 0 && npcBlockers().length === NPCS.length, `npc radius from villages.json (${npc.radius})`);
  const w = world();
  const p = w.spawnPlayer(DEFAULT_LOADOUT, at.x - 3, at.z, 0);
  let minD = Infinity;
  for (let i = 0; i < 90; i++) {
    w.step([{ type: 'MoveDir', entityId: p.id, x: 1, z: 0 }]);
    minD = Math.min(minD, Math.hypot(p.pos.x - at.x, p.pos.z - at.z));
  }
  const need = npc.radius! + p.radius * 0.7 - 0.02;
  ok(minD >= need, `golem walking into the NPC stays outside its body (closest ${minD.toFixed(2)} >= ${need.toFixed(2)})`);
  ok(Math.abs(p.pos.z - at.z) > 0.05 || p.pos.x < at.x, 'golem is pushed off (slides or stops), not through');
  const w2 = world();
  w2.safeZones = []; // enemies avoid the zone; test the NPC body alone
  const e = w2.spawnEnemy('minion', at.x - 2, at.z);
  e.spawnTicks = 0;
  e.pos.x = at.x;
  e.pos.z = at.z;
  w2.step([]);
  ok(Math.hypot(e.pos.x - at.x, e.pos.z - at.z) < 0.05, 'enemies are not pushed by NPC bodies');
  // Dialog still reachable next to the body.
  const w3 = world();
  const p3 = w3.spawnPlayer(DEFAULT_LOADOUT, at.x + 1, at.z, 0);
  p3.quests = newQuestLog();
  w3.step([{ type: 'Dialog', entityId: p3.id, npc: npc.id, action: { startQuest: QUESTS[0].id } }]);
  ok(p3.quests.q[QUESTS[0].id]?.s === 'active', 'talking works from beside the body');
}

// 2. Markers: none / "!" / "?" through the chain.
{
  const log = newQuestLog();
  const [q1, q2] = QUESTS;
  ok(npcMarker(npc.id, log, {}) === '!' && questAvailable(log, q1.id) && !questAvailable(log, q2.id), 'new game: "!" (first quest available, second locked behind it)');
  log.q[q1.id] = { s: 'active', p: [3] };
  ok(npcMarker(npc.id, log, {}) === null, 'quest running, nothing to hand in: no marker');
  log.q[q1.id].p[0] = 8;
  ok(npcMarker(npc.id, log, {}) === '?', 'kill objective done: "?"');
  log.q[q1.id] = { s: 'done', p: [8] };
  ok(npcMarker(npc.id, log, {}) === '!' && questAvailable(log, q2.id), 'first done, second not started: "!"');
  log.q[q2.id] = { s: 'active', p: [0] };
  ok(npcMarker(npc.id, log, { wood: 10, stone: 8, iron: 4 }) === null, 'delivery short: no marker');
  ok(npcMarker(npc.id, log, { wood: 10, stone: 8, iron: 5 }) === '?', 'delivery carried: "?"');
  log.q[q2.id] = { s: 'done', p: [1] };
  ok(npcMarker(npc.id, log, { wood: 99 }) === null, 'chain done: no marker');
  ok(npcMarker('nobody', newQuestLog(), {}) === null, 'NPC without quests: no marker');
}

// 3. Quests screen data.
{
  const [q1, q2] = QUESTS;
  ok(questList(newQuestLog(), {}).active.length === 0 && questList(undefined, {}).done.length === 0, 'empty log: empty lists');
  const log = newQuestLog();
  log.q[q1.id] = { s: 'active', p: [5] };
  let d = questList(log, {});
  ok(d.active.length === 1 && d.active[0].name === q1.name && d.active[0].objectives[0].have === 5 && d.active[0].objectives[0].need === 8 && d.active[0].status === 'active', 'active quest with kill progress 5/8');
  log.q[q1.id] = { s: 'done', p: [8] };
  log.q[q2.id] = { s: 'active', p: [0] };
  d = questList(log, { wood: 12, stone: 3 });
  const objs = d.active[0].objectives;
  ok(d.done.length === 1 && d.done[0].id === q1.id && d.done[0].objectives.every((o) => o.done), 'done list holds the first quest, objectives full');
  ok(objs.length === 3 && objs[0].have === 10 && objs[0].done && objs[1].have === 3 && !objs[1].done && objs[2].have === 0, 'delivery listed per material (carried capped at need)');
  log.q[q2.id] = { s: 'active', p: [1] };
  ok(questList(log, {}).active[0].status === 'ready', 'delivered: ready to turn in');
}

// 4. Village fade order: swap at full black; fade-in timed from the frame after the swap.
{
  const f = new VillageFade(250, 350);
  let t = 0;
  const frames: { t: number; black: number; swap: boolean; done: boolean }[] = [];
  let guard = 0;
  while (guard++ < 200) {
    const fr = f.frame(t);
    frames.push({ t, ...fr });
    if (fr.swap) {
      f.swapped(150);
      t += 150; // the swap frame takes 150 ms
    } else t += 16.7;
    if (fr.done) break;
  }
  const sw = frames.findIndex((x) => x.swap);
  ok(sw > 0 && frames.filter((x) => x.swap).length === 1 && frames[sw].black === 1, 'one swap, at full black');
  ok(frames.slice(0, sw).every((x, i, a) => i === 0 || x.black >= a[i - 1].black) && frames[sw - 1].black < 1, 'fade out rises to black before the swap');
  ok(frames[sw + 1].black === 1, 'frame after the long swap frame is still black (fade-in starts there)');
  const r = f.report!;
  ok(r && r.fadeInMs >= 350 && r.fadeInMs < 380 && r.swapMs === 150, `visible fade-in ${r?.fadeInMs} ms >= 350 despite a 150 ms swap frame`);
  ok(r.maxFrameMs < 20, `swap frame not counted in the fade-in (longest ${r.maxFrameMs} ms)`);
  const vis = frames.slice(sw + 2, -1).filter((x) => x.black > 0 && x.black < 1).length;
  ok(vis >= 18, `${vis} intermediate fade-in frames shown`);
}

// 4b. (5g) After the swap the screen stays black until the world reports ready (chunks streamed + uploaded):
// the 25 ms upload frames fall in the hold, not in the fade-in; and the hold is capped.
{
  const run = (readyAfterMs: number) => {
    const f = new VillageFade(250, 350, 1500);
    let t = 0, swapAt = -1, guard = 0;
    const frames: { t: number; black: number }[] = [];
    while (guard++ < 400) {
      const loading = swapAt >= 0 && t - swapAt < readyAfterMs;
      const fr = f.frame(t, !loading);
      frames.push({ t, black: fr.black });
      if (fr.swap) {
        f.swapped(140);
        t += 140;
        swapAt = t;
      } else t += loading ? 25 : 16.7; // upload frames while the chunks stream in
      if (fr.done) break;
    }
    return { r: f.report!, frames, swapAt };
  };
  const a = run(120);
  ok(a.r.holdMs >= 120 && a.r.holdMs < 170 && a.r.holdFrames >= 4, `held black ${a.r.holdMs} ms (${a.r.holdFrames} frames) while the world loads`);
  ok(a.frames.filter((x) => x.t >= a.swapAt && x.t < a.swapAt + 120).every((x) => x.black === 1), 'all upload frames are fully black');
  ok(a.r.fadeInMs >= 350 && a.r.fadeInMs < 380 && a.r.maxFrameMs < 20, `fade-in ${a.r.fadeInMs} ms after the hold, longest frame ${a.r.maxFrameMs} ms (uploads not in it)`);
  const b = run(1e9);
  ok(b.r.holdMs >= 1500 && b.r.holdMs < 1540 && b.frames.at(-1)!.black === 0, `never ready: hold capped at ${b.r.holdMs} ms, then fades in anyway`);
}

// 5. Combat paths in a no-combat zone: command, held (every tick), skill, swing begun outside.
{
  const w = world();
  w.npcBlockers = [];
  const p = w.spawnPlayer(DEFAULT_LOADOUT, V.x + V.safeRadius + 0.6, V.z, 0);
  const e = w.spawnEnemy('warrior', V.x + V.safeRadius + 2.2, V.z);
  e.spawnTicks = 0;
  e.armor = 0;
  w.step([{ type: 'Attack', entityId: p.id, targetId: 0 }]);
  ok(p.attack.windupTicks > 0 || p.attack.cooldownTicks > 0, 'outside: swing starts');
  const hp0 = e.hp;
  // step inside while the swing winds up
  p.pos.x = V.x + V.safeRadius - 1;
  let blocked = 0, strikes = 0;
  for (let i = 0; i < 20; i++) {
    w.step([{ type: 'Attack', entityId: p.id, targetId: 0 }, { type: 'UseSkill', entityId: p.id, slot: 0 }]);
    p.pos.x = V.x + V.safeRadius - 1;
    blocked += w.events.filter((x) => x.type === 'combatBlocked').length;
    strikes += w.events.filter((x) => x.type === 'strike' && x.id === p.id).length;
  }
  ok(strikes === 0 && e.hp === hp0, `swing begun outside does not land once inside (strikes ${strikes}, enemy hp ${e.hp}/${hp0})`);
  ok(blocked >= 20 && p.skills[0].cooldownTicks === 0, 'held attack + skill refused every tick inside');
}

// 6. Bot: same seed -> same run; a short run makes progress.
{
  const a = new PlayBot(11).run(1.5);
  const b = new PlayBot(11).run(1.5);
  const key = (r: typeof a) => JSON.stringify({ ...r, walked: Math.round(r.walked * 1000) });
  ok(key(a) === key(b), `bot deterministic for one seed (tick ${a.finalTick}, pos ${a.finalPos})`);
  ok(a.q1DoneMin !== null && (a.kills.minion ?? 0) > 0, `bot finishes quest 1 in ${a.q1DoneMin} sim min without dev shortcuts`);
}

console.log(`explore: ${n - bad}/${n} checks`);
if (bad) process.exit(1);
console.log('explore: ok');
