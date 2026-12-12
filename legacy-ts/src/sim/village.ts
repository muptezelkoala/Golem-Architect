import { computeStats, DEFAULT_LOADOUT, INTERACTABLES, NPCS, VILLAGES, VILLAGES_BY_ID, VILLAGE_PROGRESS, WORLD, type CampDef, type NpcDef, type VillageDef, type VillageProgress } from './data';
import villageLayoutJson from '../data/village.json';
const VILLAGE_ITEMS = (villageLayoutJson as unknown as { items: { x: number; z: number }[] }).items;
import { DT, TICK_RATE } from './constants';
import { newQuestLog } from './quests';
import { npcInteractables, placeInteractables, type Blocker, type PlacedInteractable } from './interact';
import type { CampState, World } from './World';

/**
 * Village state machine (R2/R3, Aşama 15; parameters in villages.json):
 *
 *   invaded --(every raider dead)--> cleared --(Q2 reward)--> repairing --(repair.totalSec)--> repaired
 *
 * invaded: the raiders (a camp that spawns once and never refills) live inside
 * the village, its safe zone is off (enemies may enter and fight, the golem may
 * fight), the workshop refuses to craft and the elder waits outside.
 * cleared: the zone is on again, fires die down over extinguishSec, the
 * villagers stand outside their houses, the elder is near the center.
 * repairing: `repair.stages` stages over `repair.totalSec` of sim time; stage k
 * is done at k * total / stages (event `villageStage`). Sim state (ticks in the
 * state) is part of world snapshots and the save; the look follows it.
 */
export interface VillageSim {
  id: string;
  state: VillageProgress;
  /** Ticks spent in the current state. */
  t: number;
}

/** What the save keeps per village (save v9). */
export interface VillageSave {
  state: VillageProgress;
  /** Seconds in that state (fires, repair progress). */
  sec: number;
  /** Raider slots already killed (invaded only). */
  dead?: number[];
}

export const isProgress = (v: unknown): v is VillageProgress => VILLAGE_PROGRESS.includes(v as VillageProgress);

/** Id of a village's raider camp. */
export const raidCampId = (villageId: string): string => `raid_${villageId}`;

/** A village's raiders as a camp definition (world coordinates; null when the village has none). */
export function raidCampDef(v: VillageDef): (CampDef & { once: true }) | null {
  const r = v.raiders;
  if (!r || r.members.length === 0) return null;
  return {
    id: raidCampId(v.id),
    name: r.name,
    x: v.x,
    z: v.z,
    spread: 0,
    members: r.members,
    points: r.points.map(([x, z]) => [v.x + x, v.z + z] as [number, number]),
    once: true,
    // Aşama 16: never chase the golem farther than the village edge + margin (measured from the village center).
    ...(r.leashMargin !== undefined ? { leash: v.safeRadius + r.leashMargin, leashCenter: true } : {}),
  };
}

/** Number of raiders a village starts with. */
export const raiderTotal = (id: string): number => VILLAGES_BY_ID.get(id)?.raiders?.members.reduce((n, m) => n + m.count, 0) ?? 0;

/** Raiders of `camp` that are dead (killed entity or an empty slot). */
export function raidersKilled(world: World, camp: CampState): number {
  let n = 0;
  for (const s of camp.slots) {
    if (s.entityId) {
      const e = world.get(s.entityId);
      if (!e || !world.isAlive(e)) n++;
    } else if (!s.alive) n++;
  }
  return n;
}

/** Killed raiders of village `id` (all of them once the village is no longer invaded). */
export function villageKills(world: World, id: string): number {
  const v = world.villages.find((k) => k.id === id);
  const total = raiderTotal(id);
  if (!v) return 0;
  if (v.state !== 'invaded') return total;
  const camp = world.camps.find((c) => c.id === raidCampId(id));
  return camp ? Math.min(total, raidersKilled(world, camp)) : total;
}

/** Saved / default state of every village of villages.json. */
export function villageSaves(given?: unknown): Record<string, VillageSave> {
  const g = (given && typeof given === 'object' ? given : {}) as Record<string, unknown>;
  const out: Record<string, VillageSave> = {};
  for (const v of VILLAGES) {
    const e = g[v.id] as Partial<VillageSave> | undefined;
    if (e && isProgress(e.state)) {
      const sec = typeof e.sec === 'number' && Number.isFinite(e.sec) && e.sec > 0 ? Math.round(e.sec * 10) / 10 : 0;
      const dead = e.state === 'invaded' && Array.isArray(e.dead) ? [...new Set(e.dead.filter((i): i is number => Number.isInteger(i) && i >= 0 && i < raiderTotal(v.id)))].sort((a, b) => a - b) : undefined;
      out[v.id] = dead?.length ? { state: e.state, sec, dead } : { state: e.state, sec };
    } else out[v.id] = { state: v.defaultState, sec: 0 };
  }
  return out;
}

/** Old saves (v4-v8): the look 'ruined' -> invaded, 'clean' -> repaired. */
export function migrateVillageLooks(given: unknown): Record<string, VillageSave> {
  const g = (given && typeof given === 'object' ? given : {}) as Record<string, unknown>;
  const mapped: Record<string, VillageSave> = {};
  for (const [id, look] of Object.entries(g)) if (look === 'ruined' || look === 'clean') mapped[id] = { state: look === 'ruined' ? 'invaded' : 'repaired', sec: 0 };
  return villageSaves(mapped);
}

/** Current state of the world's villages for the save. */
export function saveVillages(world: World): Record<string, VillageSave> {
  const out: Record<string, VillageSave> = {};
  for (const v of world.villages) {
    const e: VillageSave = { state: v.state, sec: Math.round((v.t / TICK_RATE) * 10) / 10 };
    if (v.state === 'invaded') {
      const camp = world.camps.find((c) => c.id === raidCampId(v.id));
      const dead: number[] = [];
      camp?.slots.forEach((s, i) => {
        const en = s.entityId ? world.get(s.entityId) : undefined;
        if (s.entityId ? !en || !world.isAlive(en) : !s.alive) dead.push(i);
      });
      if (dead.length) e.dead = dead;
    }
    out[v.id] = e;
  }
  return villageSaves(out);
}

/**
 * Put the villages into a fresh world (after safeZones are set): their states,
 * the raiders of the invaded ones (killed slots stay dead), zones, NPC places.
 */
export function spawnVillages(world: World, saved: Record<string, VillageSave> = villageSaves()): void {
  world.villages = [];
  const raids: CampDef[] = [];
  for (const def of VILLAGES) {
    const s = saved[def.id] ?? { state: def.defaultState, sec: 0 };
    world.villages.push({ id: def.id, state: s.state, t: Math.round(s.sec * TICK_RATE) });
    if (s.state === 'invaded') {
      const c = raidCampDef(def);
      if (c) raids.push(c);
    }
  }
  if (raids.length) {
    // Killed slots are marked dead before the camps stream in (they never refill).
    world.spawnCamps(raids, (camp) => {
      const id = camp.id.replace(/^raid_/, '');
      for (const i of saved[id]?.dead ?? []) if (camp.slots[i]) camp.slots[i].alive = false;
    });
  }
  syncVillages(world);
}

/** Zones, interactables and NPC bodies for the current states (call after any state change / repair stage / deserialize). */
export function syncVillages(world: World): void {
  if (world.villages.length === 0) return;
  const st = villageStateMap(world);
  for (const z of world.safeZones) {
    const def = z.village ? VILLAGES_BY_ID.get(z.village) : undefined;
    if (z.village) z.off = def ? !safeZoneOn(def, st[z.village]) : st[z.village] === 'invaded';
  }
  const sims = villageSimMap(world);
  world.interactables = placeVillageInteractables(st, sims);
  world.npcBlockers = villageBlockers(st, sims);
  syncEscort(world); // Aşama 18: the elder on the road while his escort runs
}

export const villageStateMap = (world: World): Record<string, VillageProgress> => Object.fromEntries(world.villages.map((v) => [v.id, v.state]));
/** Aşama 16: state + ticks in it per village (NPC unlocks need the repair stage). */
export const villageSimMap = (world: World): Record<string, Pick<VillageSim, 'state' | 't'>> => Object.fromEntries(world.villages.map((v) => [v.id, { state: v.state, t: v.t }]));

const stateOf = (st: Readonly<Record<string, VillageProgress>>, id: string): VillageProgress => st[id] ?? VILLAGES_BY_ID.get(id)?.defaultState ?? 'repaired';

const progressIdx = (s: VillageProgress): number => VILLAGE_PROGRESS.indexOf(s);

/**
 * Aşama 16: is NPC `n` there for its village in `v` (state + ticks in it)?
 * Unlocked from npcs.json unlock.state on (later states too); unlock.stage:
 * that many repair stages done while repairing. No unlock = always (elder).
 */
export function npcUnlocked(n: NpcDef, v: Pick<VillageSim, 'state' | 't'>): boolean {
  const need = n.unlock;
  if (!need) return true;
  const si = progressIdx(v.state), ni = progressIdx(need.state);
  if (si !== ni) return si > ni;
  if (v.state !== 'repairing' || !need.stage) return true;
  const def = VILLAGES_BY_ID.get(n.village);
  return !!def && repairStage(def, v.t) >= need.stage;
}

/** Seconds since NPC `n` was unlocked within the current state (Infinity: unlocked in an earlier state; -1: locked). */
export function npcUnlockSec(n: NpcDef, v: Pick<VillageSim, 'state' | 't'>): number {
  if (!npcUnlocked(n, v)) return -1;
  const need = n.unlock;
  if (!need || need.state !== v.state) return Infinity;
  const sec = v.t / TICK_RATE;
  const def = VILLAGES_BY_ID.get(n.village);
  if (v.state === 'repairing' && need.stage && def?.repair) return sec - (need.stage * def.repair.totalSec) / def.repair.stages;
  return sec;
}

const simOf = (st: Readonly<Record<string, VillageProgress>>, sims: Readonly<Record<string, Pick<VillageSim, 'state' | 't'>>> | undefined, id: string): Pick<VillageSim, 'state' | 't'> =>
  sims?.[id] ?? { state: stateOf(st, id), t: 0x3fffffff };

/** Where an NPC stands for its village's state (relative to the village; outside while invaded). */
export function npcSpot(n: NpcDef, state: VillageProgress): { x: number; z: number; rot: number } {
  return state === 'invaded' && n.outside ? n.outside : { x: n.x, z: n.z, rot: n.rot };
}

/** NPCs present for the village states (sims: state + ticks; missing = long in that state). */
export function presentNpcs(st: Readonly<Record<string, VillageProgress>>, sims?: Readonly<Record<string, Pick<VillageSim, 'state' | 't'>>>): NpcDef[] {
  return NPCS.filter((n) => npcUnlocked(n, simOf(st, sims, n.village)));
}

/** Interactables (craft stations + NPC talk) placed for the village states. */
export function placeVillageInteractables(st: Readonly<Record<string, VillageProgress>>, sims?: Readonly<Record<string, Pick<VillageSim, 'state' | 't'>>>): PlacedInteractable[] {
  const npcs = presentNpcs(st, sims).map((n) => ({ ...n, ...npcSpot(n, stateOf(st, n.village)) }));
  return placeInteractables([...INTERACTABLES, ...npcInteractables(npcs)]);
}

/** Golem-only circles: NPC bodies where they stand, villagers once they are out of their houses. */
export function villageBlockers(st: Readonly<Record<string, VillageProgress>>, sims?: Readonly<Record<string, Pick<VillageSim, 'state' | 't'>>>): Blocker[] {
  const out: Blocker[] = [];
  for (const n of presentNpcs(st, sims)) {
    const v = VILLAGES_BY_ID.get(n.village);
    if (!v || !(n.radius ?? 0)) continue;
    const p = npcSpot(n, stateOf(st, n.village));
    out.push({ x: v.x + p.x, z: v.z + p.z, r: n.radius! });
  }
  for (const v of VILLAGES) {
    if (!v.villagers || stateOf(st, v.id) === 'invaded') continue;
    for (const vl of v.villagers.list) out.push({ x: v.x + vl.spot[0], z: v.z + vl.spot[1], r: v.villagers.radius });
  }
  return out;
}

/** Repair stages finished after `t` ticks of repairing (0..stages). */
export function repairStage(def: VillageDef, t: number): number {
  const r = def.repair;
  if (!r || r.stages <= 0) return 0;
  const total = Math.max(1, Math.round(r.totalSec * TICK_RATE));
  return Math.max(0, Math.min(r.stages, Math.floor((t * r.stages) / total)));
}

/** Stages shown as repaired for a village state (invaded / cleared: 0, repaired: all). */
export function stagesDone(def: VillageDef, v: Pick<VillageSim, 'state' | 't'>): number {
  if (v.state === 'repaired') return def.repair?.stages ?? 1;
  if (v.state === 'repairing') return repairStage(def, v.t);
  return 0;
}

/** Fire strength 0..1: full while invaded, dying down over extinguishSec once cleared, then out. */
export function fireLevel(def: VillageDef, v: Pick<VillageSim, 'state' | 't'>): number {
  if (v.state === 'invaded') return 1;
  if (v.state !== 'cleared') return 0;
  const T = Math.max(1, (def.extinguishSec ?? 90) * TICK_RATE);
  return Math.max(0, 1 - v.t / T);
}

/**
 * Spawn point (Aşama 17; new game and after death): the village the world
 * spawn belongs to decides — repaired: insideSpawn (by the well), any other
 * state: outsideSpawn (by the elder's outside spot, on the road in). Other
 * worlds: WORLD.respawn.
 */
export function respawnPoint(states: Readonly<Record<string, VillageProgress>>): { x: number; z: number } {
  for (const v of VILLAGES) {
    if (Math.hypot(WORLD.respawn.x - v.x, WORLD.respawn.z - v.z) >= v.safeRadius + v.exitMargin) continue;
    const at = stateOf(states, v.id) === 'repaired' ? v.insideSpawn : v.outsideSpawn;
    if (at) return { x: v.x + at.x, z: v.z + at.z };
  }
  return WORLD.respawn;
}

/** State `s` is `from` or later (invaded < cleared < repairing < repaired). */
export const stateAtLeast = (s: VillageProgress, from: VillageProgress): boolean => VILLAGE_PROGRESS.indexOf(s) >= VILLAGE_PROGRESS.indexOf(from);
/** Safe zone of a village in state `s` is on (villages.json safeZoneFrom, default cleared). */
export const safeZoneOn = (def: Pick<VillageDef, 'safeZoneFrom'>, s: VillageProgress): boolean => stateAtLeast(s, def.safeZoneFrom ?? 'cleared');

/** Well healing rate (HP / s, absolute): max HP of a level-1 golem with the starting limbs / well.fullSec. */
export function wellHealPerSec(def: Pick<VillageDef, 'well'>): number {
  return def.well ? computeStats(DEFAULT_LOADOUT, 1).maxHp / def.well.fullSec : 0;
}

/**
 * Well healing (Aşama 17): a living player within well.radius of the well of a
 * village at healFrom or later heals wellHealPerSec; whole HP are added once
 * per tickSec (one 'heal' event each). Taking damage pauses it hurtPauseSec.
 */
export function wellSystem(world: World): void {
  for (const v of world.villages) {
    const def = VILLAGES_BY_ID.get(v.id);
    const w = def?.well;
    if (!def || !w || !stateAtLeast(v.state, w.healFrom)) continue;
    const wx = def.x + w.x, wz = def.z + w.z;
    const step = Math.max(1, Math.round(w.tickSec * TICK_RATE));
    const pause = Math.round(w.hurtPauseSec * TICK_RATE);
    const perTick = wellHealPerSec(def) / TICK_RATE;
    for (const e of world.entities.values()) {
      if (e.kind !== 'player' || e.deadTicks > 0) continue;
      const inside = Math.hypot(e.pos.x - wx, e.pos.z - wz) <= w.radius;
      if (!inside || e.hp >= e.maxHp || (e.hurtTick !== undefined && world.tick - e.hurtTick < pause)) {
        if (e.healAcc) e.healAcc = 0;
        continue;
      }
      e.healAcc = (e.healAcc ?? 0) + perTick;
      if (world.tick % step !== 0) continue;
      const add = Math.min(e.maxHp - e.hp, Math.floor(e.healAcc + 1e-6));
      if (add <= 0) continue;
      e.healAcc -= add;
      e.hp += add;
      world.events.push({ type: 'heal', id: e.id, amount: add, x: e.pos.x, z: e.pos.z });
    }
  }
}

/** Can a golem craft at stations of village `id` (not while it is invaded). */
export const stationOpen = (world: World, id: string): boolean => world.villages.find((v) => v.id === id)?.state !== 'invaded';

function setState(world: World, v: VillageSim, state: VillageProgress): void {
  v.state = state;
  v.t = 0;
  world.events.push({ type: 'villageState', village: v.id, state });
  syncVillages(world);
}

/** Q2 reward: start the repair of a cleared village. Returns false when it isn't cleared. */
export function startRepair(world: World, id: string): boolean {
  const v = world.villages.find((k) => k.id === id);
  if (!v || v.state !== 'cleared') return false;
  setState(world, v, 'repairing');
  return true;
}

/** Every tick: invaded -> cleared when the raiders are dead; repair stages; repairing -> repaired. */
export function villageSystem(world: World): void {
  for (const v of world.villages) {
    const def = VILLAGES_BY_ID.get(v.id);
    if (!def) continue;
    if (v.state === 'invaded') {
      const camp = world.camps.find((c) => c.id === raidCampId(v.id));
      if (!camp || raidersKilled(world, camp) >= camp.slots.length) {
        setState(world, v, 'cleared');
        continue;
      }
      v.t++;
    } else if (v.state === 'cleared') {
      if (v.t < 0x3fffffff) v.t++;
    } else if (v.state === 'repairing') {
      const before = repairStage(def, v.t);
      v.t++;
      const after = repairStage(def, v.t);
      if (after > before) {
        world.events.push({ type: 'villageStage', village: v.id, stage: after });
        syncVillages(world); // Aşama 16: NPCs unlocked by this stage
      }
      if (after >= (def.repair?.stages ?? 0)) setState(world, v, 'repaired');
    }
  }
}

/**
 * Repair stage of every village.json item (Aşama 15): the listed buildings
 * carry their own; every other item (fences, stalls, rubble...) joins the
 * nearest listed building.
 */
export function itemStages(def: VillageDef, items: readonly { x: number; z: number }[] = VILLAGE_ITEMS): number[] {
  const b = def.buildings ?? [];
  return items.map((it, i) => {
    const own = b.find((k) => k.item === i);
    if (own) return own.stage;
    let best = def.repair?.stages ?? 1, bd = Infinity;
    for (const k of b) {
      const h = items[k.item];
      if (!h) continue;
      const d = Math.hypot(h.x - it.x, h.z - it.z);
      if (d < bd) (bd = d), (best = k.stage);
    }
    return best;
  });
}

/** Item -> shown repaired? for a village state (look of the staged repair). */
export function repairedItems(def: VillageDef, v: Pick<VillageSim, 'state' | 't'>): (item: number) => boolean {
  const done = stagesDone(def, v);
  const st = itemStages(def);
  return (item) => (st[item] ?? Infinity) <= done;
}

/**
 * Dev / test / bench only (golemDev, `?village=`): put village `id` into
 * `state` now. Leaving invaded removes its raiders (as if killed, no loot).
 */
export function forceVillageState(world: World, id: string, state: VillageProgress): void {
  const v = world.villages.find((k) => k.id === id);
  if (!v || v.state === state) return;
  if (v.state === 'invaded') {
    const camp = world.camps.find((c) => c.id === raidCampId(id));
    for (const s of camp?.slots ?? []) {
      if (s.entityId) world.despawn(s.entityId);
      s.entityId = 0;
      s.alive = false;
    }
  }
  setState(world, v, state);
}

/** Aşama 18: the elder's escort walk (new game). World coordinates; not saved (a loaded game starts with the elder at the welcome point). */
export interface EscortState {
  phase: 'talk' | 'walk' | 'done';
  x: number;
  z: number;
  rot: number;
  walking: boolean;
  /** Route index of the next point. */
  wp: number;
  /** Waiting for the golem to catch up. */
  held: boolean;
}

/** Start the escort for `village` (the golem `p` was just spawned at the bridge): elder next to it, waiting for the short dialog. */
export function escortBegin(world: World, p: { quests?: { flags: string[] } }, village = VILLAGES[0]): boolean {
  const e = village.escort;
  if (!e) return false;
  world.escort = { phase: 'talk', x: village.x + e.start.x, z: village.z + e.start.z, rot: 0, walking: false, wp: 1, held: false };
  const flags = (p.quests ??= newQuestLog()).flags;
  if (!flags.includes('escort_pending')) flags.push('escort_pending');
  syncEscort(world);
  return true;
}

/** Put the elder's interactable where the escort has him. */
export function syncEscort(world: World): void {
  const es = world.escort;
  if (!es || es.phase === 'done') return;
  const it = world.interactables.find((i) => i.npc === 'elder');
  if (it) {
    it.wx = es.x;
    it.wz = es.z;
  }
}

/** Every tick: talk -> walk (flag escort_go) -> wait / walk along the route -> done (flag escort_done, elder at the welcome point). */
export function escortSystem(world: World): void {
  const es = world.escort;
  if (!es || es.phase === 'done') return;
  const def = VILLAGES[0];
  const cfg = def.escort;
  const p = [...world.entities.values()].find((e) => e.kind === 'player' && e.deadTicks === 0);
  if (!cfg || !p) return;
  const flags = (p.quests ??= newQuestLog()).flags;
  const d = Math.hypot(p.pos.x - es.x, p.pos.z - es.z);
  es.walking = false;
  if (es.phase === 'talk') {
    es.rot = Math.atan2(p.pos.x - es.x, p.pos.z - es.z);
    if (flags.includes('escort_go')) es.phase = 'walk';
  }
  if (es.phase === 'walk') {
    if (d > cfg.waitDist) es.held = true;
    else if (d <= cfg.resumeDist) es.held = false;
    if (es.held) es.rot = Math.atan2(p.pos.x - es.x, p.pos.z - es.z);
    else {
      let step = p.moveSpeed * cfg.speedFactor * DT;
      while (step > 0 && es.wp < cfg.route.length) {
        const tx = def.x + cfg.route[es.wp][0], tz = def.z + cfg.route[es.wp][1];
        const dx = tx - es.x, dz = tz - es.z, len = Math.hypot(dx, dz);
        es.rot = Math.atan2(dx, dz);
        es.walking = true;
        if (len <= step) {
          es.x = tx;
          es.z = tz;
          step -= len;
          es.wp++;
        } else {
          es.x += (dx / len) * step;
          es.z += (dz / len) * step;
          step = 0;
        }
      }
      if (es.wp >= cfg.route.length) {
        es.phase = 'done';
        es.walking = false;
        if (!flags.includes('escort_done')) flags.push('escort_done');
        world.events.push({ type: 'escortDone' });
        syncVillages(world); // the elder's interactable goes to his outside spot = the welcome point
        return;
      }
    }
  }
  syncEscort(world);
}
