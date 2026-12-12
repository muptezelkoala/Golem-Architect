import { LEVELS, LIMBS_BY_ID, MATERIALS_BY_ID, QUESTS, QUESTS_BY_ID, VILLAGES_BY_ID, type DialogAction, type Objective, type QuestDef } from './data';
import type { Entity } from './entity';
import { addMaterial, type Materials } from './inventory';
import { addGold } from './systems/loot';
import { TICK_RATE } from './constants';
import { addXp } from './systems/xp';
import { raiderTotal, startRepair, villageKills } from './village';
import type { World } from './World';

/**
 * Quests (5e). The log lives on the player entity (sim state, saved), so kill /
 * craft / reach progress is counted deterministically inside the tick and the
 * dialog actions (start, deliver, complete) are commands like everything else.
 * Generic over villages / NPCs / quests: everything comes from quests.json.
 */

export interface QuestEntry {
  /** active or done (missing from the log = not started). */
  s: 'active' | 'done';
  /** Per objective: counter (kill / craft) or 0/1 (deliver / reach); collect is read live from the materials. */
  p: number[];
}
export interface QuestLog {
  q: Record<string, QuestEntry>;
  /** Dialog flags that are set (no order meaning). */
  flags: string[];
  /** Aşama 16: repeatable quests done and cooling down: quest id -> ticks left (0 / gone = can be taken again). */
  cd?: Record<string, number>;
}
export type QuestStatus = 'none' | 'active' | 'ready' | 'done';

export const newQuestLog = (): QuestLog => ({ q: {}, flags: [] });

/** [have, need] of one objective. */
export function objectiveProgress(o: Objective, p: number, mats: Readonly<Materials>): [number, number] {
  switch (o.type) {
    case 'kill':
    case 'craft':
      return [Math.min(p, o.count), o.count];
    case 'collect':
      return [Math.min(mats[o.material] ?? 0, o.count), o.count];
    case 'deliver':
    case 'reach':
      return [p > 0 ? 1 : 0, 1];
    case 'clear': {
      const n = raiderTotal(o.village);
      return [Math.min(p, n), n];
    }
  }
}

export const objectiveDone = (o: Objective, p: number, mats: Readonly<Materials>): boolean => {
  const [h, n] = objectiveProgress(o, p, mats);
  return h >= n;
};

export function questStatus(log: QuestLog | undefined, id: string, mats: Readonly<Materials> = {}): QuestStatus {
  const e = log?.q[id];
  const def = QUESTS_BY_ID.get(id);
  if (!e || !def) return 'none';
  if (e.s === 'done') return 'done';
  return def.objectives.every((o, i) => objectiveDone(o, e.p[i] ?? 0, mats)) ? 'ready' : 'active';
}

/** Materials of a quest's deliver objectives (summed). */
export function deliveryOf(def: QuestDef): Record<string, number> {
  const out: Record<string, number> = {};
  for (const o of def.objectives) if (o.type === 'deliver') for (const [id, n] of Object.entries(o.materials)) out[id] = (out[id] ?? 0) + n;
  return out;
}

export const hasMaterials = (mats: Readonly<Materials>, need: Readonly<Record<string, number>>): boolean =>
  Object.entries(need).every(([id, n]) => (mats[id] ?? 0) >= n);

/** Active quest whose deliver objective is still open and whose materials are carried. */
export function canDeliver(log: QuestLog | undefined, id: string, mats: Readonly<Materials>): boolean {
  const e = log?.q[id];
  const def = QUESTS_BY_ID.get(id);
  if (!e || e.s !== 'active' || !def) return false;
  const open = def.objectives.some((o, i) => o.type === 'deliver' && !(e.p[i] > 0));
  return open && hasMaterials(mats, deliveryOf(def));
}

export type QuestActionResult = 'ok' | 'unknown' | 'notGiver' | 'state' | 'materials';

/**
 * One dialog action for golem `p` talking to NPC `npc` (validated: the quest's
 * giver / turn-in NPC, its state, the materials). Rewards are paid here.
 */
export function applyDialogAction(world: World, p: Entity, npc: string, a: DialogAction): QuestActionResult {
  const log = (p.quests ??= newQuestLog());
  const mats = (p.materials ??= {});
  if ('setFlag' in a) {
    if (!log.flags.includes(a.setFlag)) log.flags.push(a.setFlag);
    return 'ok';
  }
  if ('open' in a) return 'ok'; // Aşama 16: opens a window in the game, nothing in the sim
  const id = 'startQuest' in a ? a.startQuest : 'completeQuest' in a ? a.completeQuest : a.deliver;
  const def = QUESTS_BY_ID.get(id);
  if (!def) return 'unknown';
  if ('startQuest' in a) {
    if (def.giver && def.giver !== npc) return 'notGiver';
    if (log.q[id]) return 'state';
    log.q[id] = { s: 'active', p: def.objectives.map(() => 0) };
    world.events.push({ type: 'quest', id: p.id, quest: id, what: 'start' });
    return 'ok';
  }
  if (def.turnIn && def.turnIn !== npc) return 'notGiver';
  if ('deliver' in a) {
    if (!canDeliver(log, id, mats)) return log.q[id]?.s === 'active' ? 'materials' : 'state';
    const e = log.q[id];
    for (const [mid, n] of Object.entries(deliveryOf(def))) {
      const left = (mats[mid] ?? 0) - n;
      if (left > 0) mats[mid] = left;
      else delete mats[mid];
    }
    def.objectives.forEach((o, i) => {
      if (o.type === 'deliver') e.p[i] = 1;
    });
    world.events.push({ type: 'quest', id: p.id, quest: id, what: 'deliver' });
    return 'ok';
  }
  if (questStatus(log, id, mats) !== 'ready') return 'state';
  completeQuest(world, p, def);
  return 'ok';
}

/** Mark done and pay the rewards (XP, materials, village look). */
function completeQuest(world: World, p: Entity, def: QuestDef): void {
  const log = p.quests!;
  log.q[def.id] = { s: 'done', p: log.q[def.id]?.p ?? [] };
  world.events.push({ type: 'quest', id: p.id, quest: def.id, what: 'done' });
  const r = def.rewards;
  if (r.xp) addXp(world, p, r.xp);
  if (r.gold) addGold(p, r.gold);
  // Aşama 16: a repeatable quest cools down, then leaves the log (can be taken again).
  if (def.repeatable) (log.cd ??= {})[def.id] = Math.max(1, Math.round((def.cooldownSec ?? 0) * TICK_RATE));
  if (r.materials) for (const [id, n] of Object.entries(r.materials)) addMaterial((p.materials ??= {}), id, n, p.inventory ?? []);
  if (r.village?.action === 'repair') startRepair(world, r.village.id);
}

/**
 * End of every tick: count kills (same share range as XP) and crafts from this
 * tick's events, check reach objectives, report newly ready quests and finish
 * quests without a turn-in NPC.
 */
export function questSystem(world: World): void {
  cooldownSystem(world);
  let any = false;
  for (const p of world.entities.values()) if (p.kind === 'player' && p.quests && hasActive(p.quests)) any = true;
  if (!any) return;
  const r2 = LEVELS.shareRange * LEVELS.shareRange;
  const n = world.events.length; // events pushed below are not re-read
  for (const p of world.entities.values()) {
    if (p.kind !== 'player' || !p.quests || !hasActive(p.quests)) continue;
    const log = p.quests;
    const mats = p.materials ?? {};
    const was = new Map<string, QuestStatus>();
    for (const id in log.q) if (log.q[id].s === 'active') was.set(id, questStatus(log, id, mats));
    for (let k = 0; k < n; k++) {
      const ev = world.events[k];
      if (ev.type === 'death') {
        const e = world.get(ev.id);
        if (!e || e.kind !== 'enemy' || !world.isAlive(p)) continue;
        const dx = p.pos.x - ev.x, dz = p.pos.z - ev.z;
        if (dx * dx + dz * dz > r2) continue;
        bump(world, p, (o) => o.type === 'kill' && (o.enemy === null || o.enemy === e.defId));
      } else if (ev.type === 'crafted' && ev.id === p.id && ev.result === 'ok') {
        bump(world, p, (o) => o.type === 'craft' && (o.limb === null || o.limb === ev.limb));
      }
    }
    for (const id of was.keys()) {
      const def = QUESTS_BY_ID.get(id)!;
      const e = log.q[id];
      def.objectives.forEach((o, i) => {
        if (o.type !== 'reach' || e.p[i] > 0) return;
        const v = o.village ? VILLAGES_BY_ID.get(o.village) : undefined;
        const x = v ? v.x : o.x ?? 0, z = v ? v.z : o.z ?? 0;
        if (Math.hypot(p.pos.x - x, p.pos.z - z) <= o.r) {
          e.p[i] = 1;
          world.events.push({ type: 'quest', id: p.id, quest: id, what: 'progress' });
        }
      });
      // Aşama 15: clear objectives follow the village's dead raiders (all of them once it is no longer invaded).
      def.objectives.forEach((o, i) => {
        if (o.type !== 'clear') return;
        const k = villageKills(world, o.village);
        if (k !== (e.p[i] ?? 0)) {
          e.p[i] = k;
          world.events.push({ type: 'quest', id: p.id, quest: id, what: 'progress' });
        }
      });
      const now = questStatus(log, id, mats);
      if (now === 'ready' && was.get(id) !== 'ready') {
        if (!def.turnIn) completeQuest(world, p, def);
        else world.events.push({ type: 'quest', id: p.id, quest: id, what: 'ready' });
      }
    }
  }
}

/** Repeatable quest cooldowns (Aşama 16): count down; at 0 the quest leaves the log (status none again). */
function cooldownSystem(world: World): void {
  for (const p of world.entities.values()) {
    const cd = p.kind === 'player' ? p.quests?.cd : undefined;
    if (!cd) continue;
    for (const id in cd) {
      if (--cd[id] > 0) continue;
      delete cd[id];
      if (p.quests!.q[id]?.s === 'done') delete p.quests!.q[id];
    }
  }
}

/** Seconds left of a repeatable quest's cooldown (0 = none). */
export const questCooldownSec = (log: QuestLog | undefined, id: string): number => Math.max(0, (log?.cd?.[id] ?? 0) / TICK_RATE);

const hasActive = (log: QuestLog): boolean => {
  for (const id in log.q) if (log.q[id].s === 'active') return true;
  return false;
};

function bump(world: World, p: Entity, match: (o: Objective) => boolean): void {
  const log = p.quests!;
  for (const id in log.q) {
    const e = log.q[id];
    if (e.s !== 'active') continue;
    const def = QUESTS_BY_ID.get(id);
    if (!def) continue;
    def.objectives.forEach((o, i) => {
      if (!match(o) || !('count' in o) || (e.p[i] ?? 0) >= o.count) return;
      e.p[i] = (e.p[i] ?? 0) + 1;
      world.events.push({ type: 'quest', id: p.id, quest: id, what: 'progress' });
    });
  }
}

/** HUD line for the first active quest ("Name · 3/8 Yaratık öldür"), null when none. */
export function questSummary(log: QuestLog | undefined, mats: Readonly<Materials>, npcName: (id: string) => string): string | null {
  if (!log) return null;
  for (const id in log.q) {
    const e = log.q[id];
    const def = QUESTS_BY_ID.get(id);
    if (e.s !== 'active' || !def) continue;
    if (questStatus(log, id, mats) === 'ready') return `${def.name} · ${def.turnIn ? `${npcName(def.turnIn)} ile konuş` : 'tamam'}`;
    const i = def.objectives.findIndex((o, k) => !objectiveDone(o, e.p[k] ?? 0, mats));
    const o = def.objectives[i];
    if (o.type === 'deliver') {
      // 5h: "Tahta 7/10, Taş 0/8, Demir Hurdası 2/5" (name first, like the dialog hint).
      const parts = Object.entries(o.materials).map(([m, n]) => `${MATERIALS_BY_ID.get(m)?.name ?? m} ${Math.min(mats[m] ?? 0, n)}/${n}`);
      return `${def.name} · ${parts.join(', ')}`;
    }
    const [h, n] = objectiveProgress(o, e.p[i] ?? 0, mats);
    const what = o.label ?? (o.type === 'craft' && o.limb ? LIMBS_BY_ID.get(o.limb)?.name ?? o.limb : o.type);
    return `${def.name} · ${what} ${h}/${n}`;
  }
  return null;
}

/** Plain copy of a quest log (save). */
export const cloneQuestLog = (l: QuestLog): QuestLog => ({ q: Object.fromEntries(Object.entries(l.q).map(([k, v]) => [k, { s: v.s, p: [...v.p] }])), flags: [...l.flags], ...(l.cd && Object.keys(l.cd).length ? { cd: { ...l.cd } } : {}) });

/** Quest that leads to `id` (its `next`), undefined for a chain start. */
const prevOf = (id: string): QuestDef | undefined => QUESTS.find((q) => q.next === id);

/** Can `id` be offered now: not started and the quest before it in its chain is done. */
export function questAvailable(log: QuestLog | undefined, id: string): boolean {
  if (questStatus(log, id) !== 'none') return false;
  const prev = prevOf(id);
  return !prev || questStatus(log, prev.id) === 'done';
}

export type NpcMarker = '!' | '?' | null;

/**
 * Marker over an NPC (5f): '?' when something can be handed in (a ready quest
 * it takes, or materials for its open delivery), else '!' when it has a quest to
 * give, else none.
 */
export function npcMarker(npc: string, log: QuestLog | undefined, mats: Readonly<Materials>): NpcMarker {
  let give = false;
  for (const q of QUESTS) {
    if (q.turnIn === npc && log?.q[q.id]?.s === 'active' && (questStatus(log, q.id, mats) === 'ready' || canDeliver(log, q.id, mats))) return '?';
    if (q.giver === npc && questAvailable(log, q.id)) give = true;
  }
  return give ? '!' : null;
}

export interface QuestObjectiveView {
  label: string;
  have: number;
  need: number;
  done: boolean;
}
export interface QuestView {
  id: string;
  name: string;
  desc: string;
  status: QuestStatus;
  /** NPC to talk to (turn-in), null when none. */
  turnIn: string | null;
  objectives: QuestObjectiveView[];
}

/** Label of one objective ("Yaratık öldür", "Tahta teslim et"...). */
function objectiveLabel(o: Objective): string {
  if (o.label) return o.label;
  switch (o.type) {
    case 'kill':
      return o.enemy ? `${o.enemy} öldür` : 'Yaratık öldür';
    case 'collect':
      return `${MATERIALS_BY_ID.get(o.material)?.name ?? o.material} topla`;
    case 'deliver':
      return 'Teslim et';
    case 'craft':
      return o.limb ? `${LIMBS_BY_ID.get(o.limb)?.name ?? o.limb} üret` : 'Uzuv üret';
    case 'reach':
      return 'Hedefe git';
    case 'clear':
      return 'Köy yağmacıları';
  }
}

/**
 * Quests screen data (5f): active quests (log order) with each objective's
 * progress, then done ones. Deliveries list each material (carried / needed).
 */
export function questList(log: QuestLog | undefined, mats: Readonly<Materials>): { active: QuestView[]; done: QuestView[] } {
  const active: QuestView[] = [], done: QuestView[] = [];
  for (const id in log?.q ?? {}) {
    const def = QUESTS_BY_ID.get(id);
    const e = log!.q[id];
    if (!def) continue;
    const status = questStatus(log, id, mats);
    const objectives: QuestObjectiveView[] = [];
    def.objectives.forEach((o, i) => {
      const p = e.p[i] ?? 0;
      if (o.type === 'deliver' && !(p > 0) && e.s !== 'done') {
        for (const [m, n] of Object.entries(o.materials)) {
          const have = Math.min(mats[m] ?? 0, n);
          objectives.push({ label: `${MATERIALS_BY_ID.get(m)?.name ?? m} (teslim)`, have, need: n, done: have >= n });
        }
        return;
      }
      const [have, need] = e.s === 'done' ? (o.type === 'kill' || o.type === 'craft' || o.type === 'collect' ? [o.count, o.count] : o.type === 'clear' ? [raiderTotal(o.village), raiderTotal(o.village)] : [1, 1]) : objectiveProgress(o, p, mats);
      objectives.push({ label: objectiveLabel(o), have, need, done: have >= need });
    });
    (e.s === 'done' ? done : active).push({ id, name: def.name, desc: def.desc, status, turnIn: def.turnIn, objectives });
  }
  return { active, done };
}
