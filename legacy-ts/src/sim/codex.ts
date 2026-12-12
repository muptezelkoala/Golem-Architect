/**
 * Codex (Aşama 10, R8): what the player has OBSERVED, never what the data says.
 * Versioned plain JSON (goes into the save). Kept on the player entity like
 * the quest log; filled by `codexSystem` from sim events only:
 *  - a golem kills an enemy type -> that type is discovered (name, level), kill
 *    count, camp it belonged to, first tick;
 *  - a golem picks up a stack that dropped from an enemy type (`Pickup.src`) ->
 *    that drop row (material: amount, times) and the material's source.
 *  - v2 (Aşama 14, R5): a golem gathers a node -> the material's source
 *    ('gather', node type); a golem comes within discoverRadius of a node ->
 *    the node is discovered (map icon). Node depletion is never stored here.
 * NPC hints (hints.ts) are not written here. No DOM, no Date, no RNG.
 */
import { ENEMIES, MATERIALS_BY_ID } from './data';
import { NODES_BY_ID, NODES_DATA, nodeTypeName } from './nodes';
import type { World } from './World';

export const CODEX_VERSION = 2;

export interface CodexEnemy {
  /** Killed at least once by the golem: name + level are shown. */
  discovered: boolean;
  kills: number;
  /** Observed (picked-up) drops: material -> total amount, number of pickups. */
  drops: Record<string, { amount: number; times: number }>;
  /** Camp ids this type was killed in. */
  camps: string[];
  /** World tick of the first kill in the run it happened (sim time). */
  firstTick: number;
  /** ISO date of the first kill, stamped by the game when it saves (not sim state); '' until then. */
  first: string;
}

/** Where a material was observed coming from ('gather' reserved for gathering nodes, R5). */
export interface CodexSource {
  kind: 'enemy' | 'gather';
  id: string;
}

export interface Codex {
  v: number;
  enemies: Record<string, CodexEnemy>;
  materials: Record<string, { sources: CodexSource[] }>;
  /** Discovered gathering node ids (v2; nodes.ts NODES), discovery order. */
  nodes: string[];
}

export const newCodex = (): Codex => ({ v: CODEX_VERSION, enemies: {}, materials: {}, nodes: [] });
export const cloneCodex = (c: Codex): Codex => structuredClone(c);

const newEnemy = (tick: number): CodexEnemy => ({ discovered: false, kills: 0, drops: {}, camps: [], firstTick: tick, first: '' });

/** Record one kill of `enemy` (from a camp or not) by a golem. */
export function recordKill(c: Codex, enemy: string, camp: string | undefined, tick: number): void {
  if (!ENEMIES[enemy]) return;
  const e = (c.enemies[enemy] ??= newEnemy(tick));
  if (!e.discovered) e.firstTick = tick;
  e.discovered = true;
  e.kills++;
  if (camp && !e.camps.includes(camp)) e.camps.push(camp);
}

/** Record a picked-up stack of `material` that dropped from `enemy`. */
export function recordLoot(c: Codex, enemy: string, material: string, amount: number, tick: number): void {
  if (!ENEMIES[enemy] || !MATERIALS_BY_ID.has(material) || amount <= 0) return;
  const e = (c.enemies[enemy] ??= newEnemy(tick));
  const d = (e.drops[material] ??= { amount: 0, times: 0 });
  d.amount += amount;
  d.times++;
  const m = (c.materials[material] ??= { sources: [] });
  if (!m.sources.some((s) => s.kind === 'enemy' && s.id === enemy)) m.sources.push({ kind: 'enemy', id: enemy });
}

/** Record a gathered node of type `type` as a source of `material`. */
export function recordGather(c: Codex, type: string, material: string): void {
  if (!NODES_DATA.types[type] || !MATERIALS_BY_ID.has(material)) return;
  const m = (c.materials[material] ??= { sources: [] });
  if (!m.sources.some((s) => s.kind === 'gather' && s.id === type)) m.sources.push({ kind: 'gather', id: type });
}

/** Ticks between node discovery checks (cheap anyway: ~25 distances). */
const DISCOVER_EVERY = 10;

/** A type the golem killed: name and level shown (map card, codex list). */
export const isDiscovered = (c: Codex | undefined, enemy: string): boolean => !!c?.enemies[enemy]?.discovered;

/** Observed sources of a material (inventory: "nereden"), names resolved; empty when nothing was observed. */
export function observedSources(c: Codex | undefined, material: string): string[] {
  return (c?.materials[material]?.sources ?? []).map((s) => (s.kind === 'enemy' ? ENEMIES[s.id]?.name ?? s.id : `${nodeTypeName(s.id)} (toplama)`));
}

/** Codex events of this tick: kills by golems (death.by) and picked-up enemy drops (pickup.src). */
export function codexSystem(world: World): void {
  for (const ev of world.events) {
    if (ev.type === 'death' && ev.by !== undefined) {
      const killer = world.get(ev.by);
      const dead = world.get(ev.id);
      if (killer?.kind === 'player' && killer.codex && dead?.kind === 'enemy') recordKill(killer.codex, dead.defId, dead.camp?.id, world.tick);
    } else if (ev.type === 'pickup' && ev.src) {
      const p = world.get(ev.id);
      if (p?.codex) recordLoot(p.codex, ev.src, ev.material, ev.count, world.tick);
    } else if (ev.type === 'gather' && ev.what === 'done' && ev.nodeType) {
      const p = world.get(ev.id);
      if (p?.codex) recordGather(p.codex, ev.nodeType, ev.material);
    }
  }
  if (world.nodes.length && world.tick % DISCOVER_EVERY === 0) {
    const r2 = NODES_DATA.discoverRadius ** 2;
    for (const e of world.entities.values()) {
      if (e.kind !== 'player' || !e.codex || e.deadTicks > 0) continue;
      for (const n of world.nodes) {
        if ((e.pos.x - n.x) ** 2 + (e.pos.z - n.z) ** 2 > r2) continue;
        if (!e.codex.nodes.includes(n.id)) e.codex.nodes.push(n.id);
      }
    }
  }
}

/** Load-time cleanup: unknown types/materials dropped, numbers clamped; anything unusable -> empty codex. */
export function sanitizeCodex(raw: unknown): Codex {
  const c = newCodex();
  if (!raw || typeof raw !== 'object') return c;
  const o = raw as { enemies?: Record<string, Partial<CodexEnemy>>; materials?: Record<string, { sources?: CodexSource[] }>; nodes?: unknown };
  const n = (v: unknown) => (typeof v === 'number' && Number.isFinite(v) && v >= 0 ? Math.floor(v) : 0);
  for (const [id, e] of Object.entries(o.enemies ?? {})) {
    if (!ENEMIES[id] || !e || typeof e !== 'object') continue;
    const drops: CodexEnemy['drops'] = {};
    for (const [m, d] of Object.entries(e.drops ?? {})) if (MATERIALS_BY_ID.has(m) && d && n(d.amount) > 0) drops[m] = { amount: n(d.amount), times: Math.max(1, n(d.times)) };
    c.enemies[id] = {
      discovered: e.discovered === true,
      kills: n(e.kills),
      drops,
      camps: Array.isArray(e.camps) ? e.camps.filter((x): x is string => typeof x === 'string') : [],
      firstTick: n(e.firstTick),
      first: typeof e.first === 'string' ? e.first : '',
    };
  }
  for (const [m, v] of Object.entries(o.materials ?? {})) {
    if (!MATERIALS_BY_ID.has(m)) continue;
    const sources = (v?.sources ?? []).filter((s) => s && (s.kind === 'enemy' ? !!ENEMIES[s.id] : s.kind === 'gather' && !!NODES_DATA.types[s.id]));
    if (sources.length) c.materials[m] = { sources: sources.map((s) => ({ kind: s.kind, id: s.id })) };
  }
  // v1: no nodes -> none discovered. Unknown ids (node data changed) are dropped.
  if (Array.isArray(o.nodes)) c.nodes = [...new Set(o.nodes.filter((id): id is string => typeof id === 'string' && NODES_BY_ID.has(id)))];
  return c;
}
