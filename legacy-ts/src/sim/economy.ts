import { ECONOMY, GOLD_ID, LOOT, MATERIALS_BY_ID, NPCS_BY_ID, SKILLS, SKILLS_BY_ID, type NpcOpen } from './data';
import { TICK_RATE } from './constants';
import type { Entity } from './entity';
import { addMaterial, canTakeMaterial } from './inventory';
import { skillCooldownTicks } from './golemStats';
import { addGold, spawnPickup } from './systems/loot';
export { addGold };
import type { World } from './World';

/**
 * Economy (R4 / R13, Aşama 16; parameters economy.json, loot.json gold,
 * skills.json ranks[].cost). Gold lives on the golem (`gold`, capped at
 * ECONOMY.goldCap), drops from every kill as a ground stack (pickup id 'gold'),
 * pays quests and comes from selling materials to the trader. Trades and rank
 * upgrades are commands (Trade, RankUp) checked here; the trader's stock is sim
 * state (`world.shops`, in snapshots, not in the save: full on a new run).
 */

/** Trader stock of one NPC: material -> left, and the tick of the next full refill. */
export interface ShopState {
  stock: Record<string, number>;
  restockAt: number;
}

export const goldCap = (): number => ECONOMY.goldCap;


/** Clean gold from a save / snapshot: whole number in 0..goldCap. */
export const sanitizeGold = (v: unknown): number => (typeof v === 'number' && Number.isFinite(v) ? Math.max(0, Math.min(ECONOMY.goldCap, Math.floor(v))) : 0);

/** Integer hash (deterministic, no RNG state: gold must not shift the loot stream). */
function hash(a: number, b: number): number {
  let h = Math.imul(a ^ 0x2c1b3c6d, 0x297a2d39) ^ Math.imul(b + 0x6b43a9b5, 0x85ebca6b);
  h ^= h >>> 15;
  h = Math.imul(h, 0xc2b2ae35);
  h ^= h >>> 13;
  return h >>> 0;
}

/** Gold of one kill: loot.json gold.drops[enemy] = [min, max], picked by a hash of the entity id and tick. */
export function goldFor(enemyDef: string, entityId: number, tick: number): number {
  const r = LOOT.gold?.drops[enemyDef];
  if (!r) return 0;
  const [lo, hi] = r;
  return lo + (hash(entityId, tick) % (Math.max(0, hi - lo) + 1));
}

/** Every kill drops its gold stack next to the material drops (pickup id 'gold'). */
export function dropGold(world: World, enemy: Entity): void {
  const n = goldFor(enemy.defId, enemy.id, world.tick);
  if (n <= 0) return;
  const s = LOOT.pickup.scatter;
  const h = hash(enemy.id * 7 + 3, world.tick);
  const ox = ((h & 0xffff) / 0xffff - 0.5) * s, oz = ((h >>> 16) / 0xffff - 0.5) * s;
  spawnPickup(world, GOLD_ID, n, enemy.pos.x + ox, enemy.pos.z + oz, enemy.defId);
}

/** Trader prices (gold per unit): the golem sells for `sell`, buys for ceil(sell × buyMult). */
export const sellPrice = (mat: string): number => ECONOMY.sell[mat] ?? 0;
export const buyPrice = (mat: string): number => Math.ceil(sellPrice(mat) * ECONOMY.buyMult);
export const TRADE_MATERIALS = (): string[] => Object.keys(ECONOMY.sell).filter((m) => MATERIALS_BY_ID.has(m));

/** Trader `npc`'s stock now (created full on first use, refilled every restockSec). */
export function shopOf(world: World, npc: string): ShopState {
  let s = world.shops[npc];
  if (!s || world.tick >= s.restockAt) {
    s = { stock: { ...ECONOMY.stock }, restockAt: world.tick + Math.max(1, Math.round(ECONOMY.restockSec * TICK_RATE)) };
    world.shops[npc] = s;
  }
  return s;
}

/** Seconds until the trader's stock refills (UI). */
export const restockIn = (world: World, npc: string): number => Math.max(0, (shopOf(world, npc).restockAt - world.tick) / TICK_RATE);

export type TradeResult = 'ok' | 'unknown' | 'count' | 'gold' | 'stock' | 'full' | 'materials' | 'goldCap';

/**
 * One trade with trader `npc` (reach checked by the caller): buy `count` of
 * `mat` (gold -> material, from the stock, within the material stack) or sell
 * (material -> gold, within the gold cap). All or nothing.
 */
export function trade(world: World, e: Entity, npc: string, mat: string, count: number, buy: boolean): TradeResult {
  const def = MATERIALS_BY_ID.get(mat);
  if (!def || !(mat in ECONOMY.sell)) return 'unknown';
  const n = Math.floor(count);
  if (!(n > 0) || n > 999) return 'count';
  const mats = (e.materials ??= {});
  if (buy) {
    const shop = shopOf(world, npc);
    const cost = buyPrice(mat) * n;
    if ((shop.stock[mat] ?? 0) < n) return 'stock';
    if ((e.gold ?? 0) < cost) return 'gold';
    if (!canTakeMaterial(e.inventory ?? [], mats, mat)) return 'full';
    e.gold = (e.gold ?? 0) - cost;
    addMaterial(mats, mat, n, e.inventory ?? []);
    shop.stock[mat] -= n;
    world.events.push({ type: 'trade', id: e.id, npc, material: mat, count: n, buy, gold: -cost });
    return 'ok';
  }
  if ((mats[mat] ?? 0) < n) return 'materials';
  const pay = sellPrice(mat) * n;
  if ((e.gold ?? 0) + pay > ECONOMY.goldCap) return 'goldCap';
  const left = (mats[mat] ?? 0) - n;
  if (left > 0) mats[mat] = left;
  else delete mats[mat];
  addGold(e, pay);
  world.events.push({ type: 'trade', id: e.id, npc, material: mat, count: n, buy, gold: pay });
  return 'ok';
}

export type RankUpResult = 'ok' | 'unknown' | 'max' | 'locked' | 'level' | 'gold' | 'materials';

/** Next rank of `skill` for golem `e`: its cost and level need (null at the top rank). */
export function nextRank(e: Pick<Entity, 'skillRanks'>, skill: string): { rank: number; level: number; gold: number; materials: Record<string, number> } | null {
  const def = SKILLS_BY_ID.get(skill);
  if (!def) return null;
  const cur = e.skillRanks?.[skill] ?? 1;
  const r = def.ranks[cur]; // ranks[cur] = rank cur + 1
  if (!r) return null;
  return { rank: cur + 1, level: r.unlock.level, gold: r.cost?.gold ?? 0, materials: { ...(r.cost?.materials ?? {}) } };
}

/** Why `skill` can't be upgraded now ('ok' = it can). */
export function rankUpCheck(e: Entity, skill: string): RankUpResult {
  const def = SKILLS_BY_ID.get(skill);
  if (!def) return 'unknown';
  const nx = nextRank(e, skill);
  if (!nx) return 'max';
  if (e.level < def.unlockLevel) return 'locked';
  if (e.level < nx.level) return 'level';
  if ((e.gold ?? 0) < nx.gold) return 'gold';
  for (const [m, n] of Object.entries(nx.materials)) if ((e.materials?.[m] ?? 0) < n) return 'materials';
  return 'ok';
}

/** Upgrade `skill` one rank: pay, raise the rank, refresh the skill cooldowns. */
export function rankUp(world: World, e: Entity, skill: string): RankUpResult {
  const why = rankUpCheck(e, skill);
  if (why !== 'ok') {
    world.events.push({ type: 'rankUp', id: e.id, skill, rank: e.skillRanks?.[skill] ?? 1, result: why });
    return why;
  }
  const nx = nextRank(e, skill)!;
  e.gold = (e.gold ?? 0) - nx.gold;
  const mats = (e.materials ??= {});
  for (const [m, n] of Object.entries(nx.materials)) {
    const left = (mats[m] ?? 0) - n;
    if (left > 0) mats[m] = left;
    else delete mats[m];
  }
  (e.skillRanks ??= {})[skill] = nx.rank;
  for (const sk of e.skills) {
    const d = SKILLS_BY_ID.get(sk.id);
    if (d) sk.cooldownTotal = skillCooldownTicks(e, d);
  }
  world.events.push({ type: 'rankUp', id: e.id, skill, rank: nx.rank, result: 'ok' });
  return 'ok';
}

/** The NPC a command names, if it is present within reach of `e` and opens `open`. */
export function npcInReach(world: World, e: Entity, npc: string, open: NpcOpen): boolean {
  if (NPCS_BY_ID.get(npc)?.open !== open) return false;
  const it = world.interactables.find((i) => i.npc === npc);
  return !!it && Math.hypot(e.pos.x - it.wx, e.pos.z - it.wz) <= it.range + 1;
}

/** Skills in button order with their current rank (UI helper, read only). */
export const skillRanksOf = (e: Pick<Entity, 'skillRanks'>): { id: string; rank: number; max: number }[] =>
  SKILLS.map((s) => ({ id: s.id, rank: e.skillRanks?.[s.id] ?? 1, max: s.ranks.length }));
