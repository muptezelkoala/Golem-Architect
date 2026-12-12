// Aşama 14 (R5, R6): gathering nodes (placement, gather, yield, full stack, regrow, cancel),
// codex discovery / source, hints, save v8 migration, snapshot round trip, decor clearings,
// and the render-only corpse cap.
import themes from '../src/data/themes.json';
import world from '../src/data/world.json';
import campsJson from '../src/data/camps.json';
import villageJson from '../src/data/village.json';
import { CAMPS, LOOT, MATERIALS_BY_ID, TERRAIN, VILLAGES, DEFAULT_LOADOUT, WORLD } from '../src/sim/data';
import { defaultPlacementCtx, nearestNode, nodeClearings, nodeReady, NODES, NODES_DATA, nodeSiteProblem, placeNodes } from '../src/sim/nodes';
import { newCodex, observedSources, sanitizeCodex } from '../src/sim/codex';
import { nodeSources, sourceLine } from '../src/sim/hints';
import { makeSave, parseSave, SAVE_VERSION } from '../src/save/save';
import { World } from '../src/sim/World';
import type { Entity } from '../src/sim/entity';
import type { SimEvent } from '../src/sim/events';
import { corpseCap } from '../src/render/renderConfig';
import { generateLayout, type LayoutTheme, type VillageLayoutDef } from '../src/world/layout';
import { bakeClearings } from '../tools/world/clearings';

let bad = 0, n = 0;
const ok = (c: boolean, m: string) => {
  n++;
  console.log(`${c ? 'ok  ' : 'FAIL'} nodes: ${m}`);
  if (!c) bad++;
};

// 1. Corpse cap (render only): the oldest over the cap are hidden, the living never.
{
  const ages = [-1, 0.1, 0.9, 0.3, -1, 1.1, 0.2, 0.5, 0.6, 0.7, 0.05, 1.0];
  const hide = corpseCap(ages, 8);
  const hidden = ages.filter((_, i) => hide[i]);
  ok(hidden.length === 2 && hidden.includes(1.1) && hidden.includes(1.0), `ceset sınırı 8: en eski 2 gizli (${hidden.join(', ')})`);
  ok(!hide[0] && !hide[4], 'canlılar ceset sınırına girmez');
  ok(corpseCap([0.1, 0.2], 8).every((h) => !h), 'sınır altında hiçbiri gizlenmez');
}

// 2. Placement: 25 nodes, mix, deterministic, off roads / village / camps / water, spaced.
{
  const p = NODES_DATA.placement;
  // Aşama 17: + placement.extra groups (iron mines, fill); every group places all of its nodes.
  const groups = [p, ...(p.extra ?? [])];
  const want = groups.reduce((s, g) => s + g.count, 0);
  ok(NODES.length === want && want <= 45, `düğüm sayısı ${NODES.length} (JSON ${want}, ≤ 45)`);
  const cnt = (t: string) => NODES.filter((x) => x.type === t).length;
  const mixOf = (t: string) => groups.reduce((s, g) => s + (g.mix[t] ?? 0), 0);
  ok(cnt('log') === mixOf('log') && cnt('rock') === mixOf('rock') && cnt('iron') === mixOf('iron') && cnt('iron') === 8, `tür dağılımı kütük ${cnt('log')} / kaya ${cnt('rock')} / demir ${cnt('iron')}`);
  ok(JSON.stringify(placeNodes(NODES_DATA, defaultPlacementCtx(), WORLD.walkHalf ?? WORLD.halfSize)) === JSON.stringify(NODES), 'yerleşim deterministik (aynı veri -> aynı konumlar)');
  const first = placeNodes({ ...NODES_DATA, placement: { ...p, extra: [] } }, defaultPlacementCtx(), WORLD.walkHalf ?? WORLD.halfSize);
  ok(first.length === p.count && JSON.stringify(first) === JSON.stringify(NODES.slice(0, p.count)), `ilk grup (n0–n${p.count - 1}) ek gruplardan etkilenmez (codex kimlikleri)`);
  const ctx = defaultPlacementCtx();
  const probs = NODES.map((x) => nodeSiteProblem(x.x, x.z, p, ctx)).filter(Boolean);
  ok(probs.length === 0, `yol/köy/kamp/su/elle yerleşim dışı (${probs.join(',') || 'sorun yok'})`);
  let minRoad = Infinity, minVil = Infinity, minCamp = Infinity, minGap = Infinity;
  for (const a of NODES) {
    const r = TERRAIN.roadDistance(a.x, a.z);
    minRoad = Math.min(minRoad, r.d - r.halfW);
    for (const v of VILLAGES) minVil = Math.min(minVil, Math.hypot(a.x - v.x, a.z - v.z) - v.safeRadius);
    for (const c of CAMPS.camps) minCamp = Math.min(minCamp, Math.hypot(a.x - c.x, a.z - c.z) - c.spread - (c.clearing ?? CAMPS.defaults.clearing));
    for (const b of NODES) if (a !== b) minGap = Math.min(minGap, Math.hypot(a.x - b.x, a.z - b.z));
  }
  ok(minRoad >= p.road && minVil >= p.village && minCamp >= p.camp && minGap >= p.spacing, `en yakın: yol kenarı ${minRoad.toFixed(1)} u, köy ${minVil.toFixed(1)}, kamp temizliği ${minCamp.toFixed(1)}, düğüm arası ${minGap.toFixed(1)}`);
  ok(new Set(NODES.map((x) => x.id)).size === NODES.length, 'kimlikler benzersiz');
}

// 3. Gathering.
function setup(seed = 3, mats: Record<string, number> = {}): { w: World; p: Entity; i: number } {
  const w = new World(seed);
  w.halfSize = w.walkHalf = 150;
  w.spawnNodes();
  const i = NODES.findIndex((x) => x.type === 'log');
  const nd = NODES[i];
  const p = w.spawnPlayer(DEFAULT_LOADOUT, nd.x + 1, nd.z, 0, { level: 1, xp: 0 }, [], mats);
  p.codex = newCodex();
  return { w, p, i };
}
const run = (w: World, ticks: number, cmds: Parameters<World['step']>[0] = []): SimEvent[] => {
  const evs: SimEvent[] = [];
  for (let t = 0; t < ticks; t++) {
    w.step(t === 0 ? cmds : []);
    evs.push(...w.events);
  }
  return evs;
};
const gatherTicks = Math.round(NODES_DATA.gatherSec * 30);
{
  const { w, p, i } = setup();
  ok(nearestNode(w, p.pos.x, p.pos.z) === i, 'menzildeki hazır düğüm bulunur');
  const evs = run(w, gatherTicks + 1, [{ type: 'Gather', entityId: p.id, node: i }]);
  const done = evs.find((e) => e.type === 'gather' && e.what === 'done') as Extract<SimEvent, { type: 'gather' }> | undefined;
  const [lo, hi] = NODES_DATA.types.log.yield;
  ok(!!done && (p.materials?.wood ?? 0) === done.count && done.count >= lo && done.count <= hi, `kütük -> Tahta ${p.materials?.wood} (${lo}-${hi}), ${NODES_DATA.gatherSec} sn`);
  ok(!nodeReady(w, i) && nearestNode(w, p.pos.x, p.pos.z) !== i, 'toplanan düğüm tükenir');
  ok(observedSources(p.codex, 'wood').includes('Kütük (toplama)'), 'codex: Tahta kaynağı "Kütük (toplama)"');
  ok(p.codex!.nodes.includes(NODES[i].id), 'codex: yakındaki düğüm keşfedildi');
  const again = run(w, 5, [{ type: 'Gather', entityId: p.id, node: i }]);
  ok(!again.some((e) => e.type === 'gather' && e.what === 'start'), 'tükenmiş düğüm toplanamaz');
  const regrowTicks = Math.round(NODES_DATA.respawnSec * 30);
  const evs2 = run(w, regrowTicks);
  ok(nodeReady(w, i) && evs2.some((e) => e.type === 'nodeRegrow' && e.node === i), `${NODES_DATA.respawnSec} sn sim zamanında yeniden oluşur`);
  // Snapshot: node timers + RNG + a gather under way survive serialize -> deserialize.
  run(w, 1, [{ type: 'Gather', entityId: p.id, node: i }]);
  const back = World.deserialize(JSON.parse(JSON.stringify(w.serialize())));
  const pb = back.get(p.id)!;
  run(w, gatherTicks);
  run(back, gatherTicks);
  ok(back.nodes.length === NODES.length && pb.materials?.wood === p.materials?.wood && !nodeReady(back, i), `anlık görüntü (v12) düğüm sayaçlarını ve toplamayı taşır (Tahta ${pb.materials?.wood})`);
}
// Seeded yield: same seed same yields, all in range, both ends reached.
{
  const yields = (seed: number) => {
    const { w, p, i } = setup(seed);
    const out: number[] = [];
    for (let k = 0; k < 40; k++) {
      w.nodeState[i].regrowAt = 0;
      p.materials = {}; // stay under the stack limit
      const before = 0;
      run(w, gatherTicks + 1, [{ type: 'Gather', entityId: p.id, node: i }]);
      out.push((p.materials?.wood ?? 0) - before);
    }
    return out;
  };
  const a = yields(11), b = yields(11), c = yields(12);
  const [lo, hi] = NODES_DATA.types.log.yield;
  ok(JSON.stringify(a) === JSON.stringify(b), 'verim seed\'li: aynı seed aynı verim dizisi');
  ok(JSON.stringify(a) !== JSON.stringify(c), 'farklı seed farklı dizi');
  ok(a.every((v) => v >= lo && v <= hi) && a.includes(lo) && a.includes(hi), `verim ${lo}-${hi} aralığında, uçlar görülüyor (ort ${(a.reduce((s, v) => s + v, 0) / a.length).toFixed(2)})`);
}
// Aşama 20: no stack limit; no free place for a NEW type -> "X dolu", nothing starts; a carried type keeps gathering.
{
  const full = (p: { inventory?: string[]; materials?: Record<string, number> }) => {
    const used = Object.values(p.materials ?? {}).filter((n) => n > 0).length;
    p.inventory = Array(LOOT.inventorySlots - used).fill('head_rare');
  };
  const { w, p, i } = setup(5, { stone: 3 });
  full(p);
  const evs = run(w, gatherTicks + 2, [{ type: 'Gather', entityId: p.id, node: i }]);
  ok(evs.some((e) => e.type === 'materialFull' && e.material === 'wood') && !evs.some((e) => e.type === 'gather') && nodeReady(w, i), 'envanter dolu, yeni tür: "Tahta dolu", toplama başlamaz, düğüm kalır');
  const s2 = setup(5, { wood: 5000, stone: 3 });
  full(s2.p);
  const evs2 = run(s2.w, gatherTicks + 2, [{ type: 'Gather', entityId: s2.p.id, node: s2.i }]);
  ok(s2.p.materials!.wood > 5000 && !evs2.some((e) => e.type === 'materialFull') && !nodeReady(s2.w, s2.i), 'taşınan tür: yığın sınırsız, envanter dolu olsa da toplanır');
}
// Cancel by moving; out of reach does not start.
{
  const { w, p, i } = setup(6);
  w.step([{ type: 'Gather', entityId: p.id, node: i }]);
  const evs = run(w, gatherTicks + 2, [{ type: 'MoveDir', entityId: p.id, x: 1, z: 0 }]);
  ok(evs.some((e) => e.type === 'gather' && e.what === 'cancel') && nodeReady(w, i) && !p.materials?.wood, 'hareket toplamayı iptal eder, düğüm kalır');
  p.pos.x = NODES[i].x + 6;
  const evs2 = run(w, 3, [{ type: 'Gather', entityId: p.id, node: i }]);
  ok(!evs2.some((e) => e.type === 'gather'), 'menzil dışında toplama başlamaz');
}

// 4. Hints and codex / save.
{
  ok(nodeSources('wood').join() === 'Kütük' && nodeSources('stone').join() === 'Kaya' && nodeSources('iron').join() === 'Demir Madeni', 'düğüm kaynakları: Tahta=Kütük, Taş=Kaya, Demir=Demir Madeni');
  ok(/; Kaya$/.test(sourceLine('stone', 0, 8)), `ipucu satırı: "${sourceLine('stone', 0, 8)}"`);
  const c = newCodex();
  c.nodes.push(NODES[0].id, 'n999');
  c.materials.stone = { sources: [{ kind: 'gather', id: 'rock' }, { kind: 'gather', id: 'nope' }] };
  const s = sanitizeCodex(JSON.parse(JSON.stringify(c)));
  ok(s.nodes.join() === NODES[0].id && s.materials.stone.sources.length === 1, 'codex temizliği: bilinmeyen düğüm/tür atılır');
  ok(sanitizeCodex({ enemies: {}, materials: {} }).nodes.length === 0, 'codex v1 -> v2: keşif boş');
  const save = makeSave({ level: 2, xp: 0, loadout: DEFAULT_LOADOUT, x: 1, z: 2 }, undefined, new Date(0), undefined, { codex: c });
  const back = parseSave(JSON.stringify(save))!;
  ok(SAVE_VERSION === 12 && back.version === 12 && back.codex.nodes.join() === NODES[0].id, 'kayıt v11: keşfedilen düğümler kayıtta');
  ok(!JSON.stringify(save).includes('regrowAt'), 'tükenme sayaçları kayda girmez');
  const v7 = { ...JSON.parse(JSON.stringify(save)), version: 7, codex: { v: 1, enemies: {}, materials: {} } };
  const m7 = parseSave(JSON.stringify(v7))!;
  ok(m7.version === 12 && m7.codex.nodes.length === 0, 'v7 kayıt -> v11 (keşif boş)');
}

// 5. Decor clearings (R6): no tree / bush / rock within a node clearing or a camp clearing; deterministic.
{
  const theme = (themes as unknown as Record<string, LayoutTheme>)[world.theme];
  const village = { x: world.village.x, z: world.village.z, r: world.village.r, layout: villageJson as unknown as VillageLayoutDef };
  const clearings = bakeClearings(campsJson, nodeClearings());
  const gen = () => generateLayout(theme, TERRAIN, { halfSize: world.halfSize, seed: 1337, mul: 1, uniformHalf: 0, clearings, village }).instances;
  const a = gen();
  const blocking = a.filter((t) => /tree|bush|stone_large|stump|log/.test(t.model));
  const inNode = blocking.filter((t) => NODES.some((x) => Math.hypot(t.x - x.x, t.z - x.z) < NODES_DATA.clearing)).length;
  const inCamp = blocking.filter((t) => CAMPS.camps.some((c) => Math.hypot(t.x - c.x, t.z - c.z) < c.spread + (c.clearing ?? CAMPS.defaults.clearing))).length;
  ok(inNode === 0 && inCamp === 0, `temizleme: düğüm (${NODES_DATA.clearing} u) içinde ${inNode}, kamp (spread + ${CAMPS.defaults.clearing} u) içinde ${inCamp} engel dekor`);
  ok(JSON.stringify(gen().slice(0, 200)) === JSON.stringify(a.slice(0, 200)) && gen().length === a.length, 'temizlemeli yerleşim deterministik');
}

console.log(`nodes: ${n - bad}/${n} checks`);
if (bad) process.exit(1);
