/**
 * Gathering nodes (R5, Aşama 14; parameters src/data/nodes.json). Logs give
 * Tahta, rocks give Taş, iron mines (Aşama 17) Demir Hurdası (no new material). Placement is a pure, seeded
 * function of the data (terrain roads/water, village, camps, hand placements),
 * shared by the world bake (decor clearing around each node) and the sim.
 * Sim side: a 'Gather' command starts a short gather (moving / attacking /
 * dodging cancels it), the yield is rolled on `world.nodeRng`, the node is
 * depleted and grows back after respawnSec of sim time. Discovery (golem
 * within discoverRadius) goes into the codex (save); depletion timers do not.
 */
import nodesJson from '../data/nodes.json';
import themesJson from '../data/themes.json';
import { CAMPS, MATERIALS_BY_ID, TERRAIN, VILLAGES, WORLD, type CampDef, type VillageDef } from './data';
import { TICK_RATE } from './constants';
import type { Entity } from './entity';
import { addMaterial } from './inventory';
import { Rng } from './rng';
import type { Terrain } from '../world/terrain';
import type { World } from './World';

export interface NodeTypeDef {
  name: string;
  material: string;
  yield: [number, number];
  model: string;
  scale: number;
  tint: string;
  mapColor: string;
  /** Aşama 17: per-type gather / regrow time (else the shared gatherSec / respawnSec). */
  gatherSec?: number;
  respawnSec?: number;
  /** Render only: metallic speckles (iron mine), color + share of the surface. */
  speckle?: { color: string; amount: number; scale: number };
}
export interface NodePlacementDef {
  seed: number;
  count: number;
  mix: Record<string, number>;
  minR: number;
  maxR: number;
  spacing: number;
  road: number;
  village: number;
  camp: number;
  water: number;
  placementPad: number;
  /**
   * Aşama 17: more groups placed after this one (ids continue, so the first
   * group's ids never change). Each group overrides seed / count / mix /
   * minR / maxR (and optionally any other field); around 'camps': the ring is
   * measured from a camp center (camps taken in turn) instead of (0, 0).
   */
  extra?: (Partial<Omit<NodePlacementDef, 'extra'>> & { id: string; seed: number; count: number; mix: Record<string, number>; around?: 'camps' })[];
}
export interface NodesData {
  types: Record<string, NodeTypeDef>;
  gatherSec: number;
  respawnSec: number;
  range: number;
  discoverRadius: number;
  renderRadius: number;
  markNearest: number;
  markRadius: number;
  /** Aşama 17: a node's mark shows only while the node and its mark are within this NDC share of the frame (render). */
  markEdge: number;
  clearing: number;
  placement: NodePlacementDef;
}
export const NODES_DATA = nodesJson as unknown as NodesData;

/** A placed node (static data, same every run). */
export interface NodeDef {
  /** Stable id ("n0".."n24"): codex / save key. */
  id: string;
  type: string;
  x: number;
  z: number;
  rot: number;
}

/** Runtime state of a node (part of snapshots). */
export interface NodeState {
  /** Tick it grows back; 0 = ready to gather. */
  regrowAt: number;
}

/** A gather under way (players; part of the entity, so of snapshots). */
export interface GatherState {
  node: number;
  ticks: number;
  total: number;
}

export interface PlacementCtx {
  terrain: Pick<Terrain, 'roadDistance' | 'nearWater'>;
  villages: readonly Pick<VillageDef, 'x' | 'z' | 'safeRadius'>[];
  camps: readonly Pick<CampDef, 'x' | 'z' | 'spread' | 'clearing'>[];
  campClearing: number;
  /** Hand-placed decor / gate points to keep away from. */
  avoid: readonly { x: number; z: number }[];
}

const r2 = (v: number) => Math.round(v * 100) / 100;

/** Why (x, z) can't hold a node, or '' when it can (tests reuse this). */
export function nodeSiteProblem(x: number, z: number, p: NodePlacementDef, ctx: PlacementCtx): string {
  const r = ctx.terrain.roadDistance(x, z);
  if (r.d < r.halfW + p.road) return 'road';
  if (ctx.terrain.nearWater(x, z, p.water)) return 'water';
  for (const v of ctx.villages) if (Math.hypot(x - v.x, z - v.z) < v.safeRadius + p.village) return 'village';
  for (const c of ctx.camps) if (Math.hypot(x - c.x, z - c.z) < c.spread + (c.clearing ?? ctx.campClearing) + p.camp) return 'camp';
  for (const a of ctx.avoid) if (Math.hypot(x - a.x, z - a.z) < p.placementPad) return 'placement';
  return '';
}

/**
 * Seeded node placement: types in `mix` proportion (interleaved), each node at a
 * random spot in the minR..maxR ring that passes nodeSiteProblem and keeps
 * `spacing` from the others. Deterministic for the same data.
 */
export function placeNodes(data: NodesData, ctx: PlacementCtx, walkHalf = Infinity): NodeDef[] {
  const base = data.placement;
  const out: NodeDef[] = [];
  const groups = [base, ...(base.extra ?? []).map((g) => ({ ...base, ...g }))];
  for (const p of groups) placeGroup(data, ctx, p, (p as { around?: string }).around === 'camps', walkHalf, out);
  return out;
}

/** One placement group (types interleaved by `mix`), appended to `out` (spacing checked against every node so far). */
function placeGroup(data: NodesData, ctx: PlacementCtx, p: NodePlacementDef, aroundCamps: boolean, walkHalf: number, out: NodeDef[]): void {
  const rng = new Rng(p.seed);
  const types = Object.keys(p.mix).filter((t) => data.types[t] && p.mix[t] > 0);
  const total = types.reduce((s, t) => s + p.mix[t], 0);
  // Type order: spread each type evenly over the sequence (largest remainder).
  const order: string[] = [];
  const done: Record<string, number> = {};
  for (let i = 0; i < p.count; i++) {
    let best = types[0], bs = -Infinity;
    for (const t of types) {
      const want = ((i + 1) * p.mix[t]) / total - (done[t] ?? 0);
      if (want > bs) (bs = want), (best = t);
    }
    done[best] = (done[best] ?? 0) + 1;
    order.push(best);
  }
  for (let k = 0; k < order.length; k++) {
    const type = order[k];
    const c = aroundCamps && ctx.camps.length ? ctx.camps[k % ctx.camps.length] : { x: 0, z: 0 };
    for (let tries = 0; tries < 400; tries++) {
      const a = rng.range(0, Math.PI * 2);
      const rr = Math.sqrt(rng.range(p.minR * p.minR, p.maxR * p.maxR));
      const x = r2(c.x + Math.cos(a) * rr), z = r2(c.z + Math.sin(a) * rr);
      const rot = r2(rng.range(0, Math.PI * 2));
      if (Math.abs(x) > walkHalf - 4 || Math.abs(z) > walkHalf - 4) continue;
      if (nodeSiteProblem(x, z, p, ctx)) continue;
      if (out.some((n) => Math.hypot(n.x - x, n.z - z) < p.spacing)) continue;
      out.push({ id: `n${out.length}`, type, x, z, rot });
      break;
    }
  }
}

/** The starting map's context (data only). */
export function defaultPlacementCtx(): PlacementCtx {
  const theme = (themesJson as unknown as Record<string, { placements?: { x: number; z: number }[] }>)[WORLD.theme];
  return {
    terrain: TERRAIN,
    villages: VILLAGES,
    camps: CAMPS.camps,
    campClearing: CAMPS.defaults.clearing,
    avoid: (theme?.placements ?? []).map((q) => ({ x: q.x, z: q.z })),
  };
}

/** The starting map's nodes. */
export const NODES: readonly NodeDef[] = placeNodes(NODES_DATA, defaultPlacementCtx(), WORLD.walkHalf ?? WORLD.halfSize);
export const NODES_BY_ID = new Map(NODES.map((n, i) => [n.id, i]));

/** Bake: decor-free circles around the nodes. */
export const nodeClearings = (nodes: readonly NodeDef[] = NODES, r = NODES_DATA.clearing) => nodes.map((n) => ({ x: n.x, z: n.z, r }));

export const nodeMaterial = (type: string): string => NODES_DATA.types[type]?.material ?? '';
export const nodeTypeName = (type: string): string => NODES_DATA.types[type]?.name ?? type;
/** Gather / regrow ticks of a node type (per-type override, else the shared value). */
export const gatherTicks = (type: string) => Math.max(1, Math.round((NODES_DATA.types[type]?.gatherSec ?? NODES_DATA.gatherSec) * TICK_RATE));
export const respawnTicks = (type: string) => Math.max(1, Math.round((NODES_DATA.types[type]?.respawnSec ?? NODES_DATA.respawnSec) * TICK_RATE));

export const nodeReady = (world: World, i: number): boolean => (world.nodeState[i]?.regrowAt ?? 1) === 0;

/** Nearest ready node within reach of (x, z) (range + pad), index or -1. */
export function nearestNode(world: World, x: number, z: number, pad = 0): number {
  let best = -1, bd = Infinity;
  const reach = NODES_DATA.range + pad;
  for (let i = 0; i < world.nodes.length; i++) {
    if (!nodeReady(world, i)) continue;
    const n = world.nodes[i];
    const d = Math.hypot(x - n.x, z - n.z);
    if (d <= reach && d < bd) (bd = d), (best = i);
  }
  return best;
}

/** 'Gather' command: start gathering node `i` (in reach, ready, room in the stack). */
export function startGather(world: World, e: Entity, i: number): void {
  if (e.kind !== 'player' || e.gather) return;
  const n = world.nodes[i];
  if (!n || !nodeReady(world, i) || Math.hypot(e.pos.x - n.x, e.pos.z - n.z) > NODES_DATA.range + 0.5) return;
  const mat = nodeMaterial(n.type);
  const def = MATERIALS_BY_ID.get(mat);
  if (!def) return;
  if ((e.materials?.[mat] ?? 0) >= def.stack) {
    // Same as walking onto a stack while full: "X dolu", nothing starts.
    world.events.push({ type: 'materialFull', id: e.id, material: mat, x: n.x, z: n.z });
    return;
  }
  const t = gatherTicks(n.type);
  e.gather = { node: i, ticks: t, total: t };
  e.move.active = false;
  e.move.dir.x = e.move.dir.z = 0;
  e.facing = Math.atan2(n.x - e.pos.x, n.z - e.pos.z);
  world.events.push({ type: 'gather', id: e.id, node: i, what: 'start', material: mat, count: 0, x: n.x, z: n.z });
}

/** Stop a gather under way (moving, attacking, dodging, dying). */
export function cancelGather(world: World, e: Entity): void {
  if (!e.gather) return;
  const n = world.nodes[e.gather.node];
  world.events.push({ type: 'gather', id: e.id, node: e.gather.node, what: 'cancel', material: n ? nodeMaterial(n.type) : '', count: 0, x: n?.x ?? e.pos.x, z: n?.z ?? e.pos.z });
  delete e.gather;
}

/** Every tick: gathers count down (and finish), depleted nodes grow back. */
export function nodeSystem(world: World): void {
  for (let i = 0; i < world.nodeState.length; i++) {
    const s = world.nodeState[i];
    if (s.regrowAt > 0 && world.tick >= s.regrowAt) {
      s.regrowAt = 0;
      const n = world.nodes[i];
      world.events.push({ type: 'nodeRegrow', node: i, x: n.x, z: n.z });
    }
  }
  for (const e of world.entities.values()) {
    const g = e.gather;
    if (!g) continue;
    if (e.deadTicks > 0 || !nodeReady(world, g.node)) {
      cancelGather(world, e);
      continue;
    }
    if (--g.ticks > 0) continue;
    const n = world.nodes[g.node];
    const def = NODES_DATA.types[n.type];
    const [lo, hi] = def.yield;
    const count = lo + Math.floor(world.nodeRng.next() * (hi - lo + 1));
    const got = addMaterial((e.materials ??= {}), def.material, count);
    world.nodeState[g.node].regrowAt = world.tick + respawnTicks(n.type);
    delete e.gather;
    world.events.push({ type: 'gather', id: e.id, node: g.node, what: 'done', material: def.material, count: got, x: n.x, z: n.z, nodeType: n.type });
    if (got < count) world.events.push({ type: 'materialFull', id: e.id, material: def.material, x: n.x, z: n.z });
  }
}
