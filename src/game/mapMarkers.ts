/**
 * Map data (Aşama 10), pure (no DOM): markers from the existing JSON (villages
 * + their NPCs, craft stations, camps with their enemy types, extra markers in
 * map.json), the enemies shown as red dots (`getMapEnemies`), the enemy card
 * text (codex: unknown until discovered) and the isometric screen turn.
 */
import { CAMPS, ENEMIES, MAP, MATERIALS_BY_ID, NPCS, VILLAGES, VILLAGES_BY_ID, WORLD } from '../sim/data';
import { isDiscovered, type Codex } from '../sim/codex';
import { PLACED } from '../sim/interact';
import type { World } from '../sim/World';

export type MarkerKind = 'village' | 'npc' | 'camp' | 'station' | string;
export interface MapMarker {
  kind: MarkerKind;
  /** Source id (village / npc / camp / interactable id; extra markers: "marker<i>"). */
  id: string;
  x: number;
  z: number;
  label: string;
  /** e.g. a camp's enemy types. */
  detail?: string;
}

export function mapMarkers(): MapMarker[] {
  const out: MapMarker[] = [];
  for (const v of VILLAGES) out.push({ kind: 'village', id: v.id, x: v.x, z: v.z, label: v.name });
  for (const n of NPCS) {
    const v = VILLAGES_BY_ID.get(n.village);
    if (v) out.push({ kind: 'npc', id: n.id, x: v.x + n.x, z: v.z + n.z, label: n.name });
  }
  for (const it of PLACED) if (it.action === 'openCraft') out.push({ kind: 'station', id: it.id, x: it.wx, z: it.wz, label: it.label });
  for (const c of CAMPS.camps) out.push({ kind: 'camp', id: c.id, x: c.x, z: c.z, label: c.name, detail: c.members.map((m) => `${ENEMIES[m.enemy]?.name ?? m.enemy} ×${m.count}`).join(', ') });
  MAP.markers.forEach((m, i) => out.push({ kind: m.icon, id: `marker${i}`, x: m.x, z: m.z, label: m.label ?? '' }));
  return out;
}

/** One enemy on the map (red dot). */
export interface MapEnemy {
  id: number;
  defId: string;
  x: number;
  z: number;
  level: number;
}

/**
 * THE source of the map's enemy dots. Now: the enemies loaded in the world
 * (alive, awake or asleep in their camp). Aşama 11 feeds it from the camp state
 * instead; callers do not change.
 */
export function getMapEnemies(world: World): MapEnemy[] {
  const out: MapEnemy[] = [];
  const add = (e: { id: number; defId: string; pos: { x: number; z: number }; level: number }) => out.push({ id: e.id, defId: e.defId, x: e.pos.x, z: e.pos.z, level: e.level });
  for (const e of world.entities.values()) if (e.kind === 'enemy' && world.isAlive(e)) add(e);
  for (const c of world.camps) for (const e of c.asleep) if (world.isAlive(e)) add(e);
  return out;
}

/** Card for a tapped enemy dot: nothing but "Bilinmeyen yaratık" until the codex knows the type. */
export function enemyCard(codex: Codex | undefined, e: Pick<MapEnemy, 'defId' | 'level'>): { title: string; lines: string[] } {
  if (!isDiscovered(codex, e.defId)) return { title: 'Bilinmeyen yaratık', lines: ['Öldürüp ganimetini toplayınca codex\'e girer.'] };
  const c = codex!.enemies[e.defId];
  const loot = Object.entries(c.drops).map(([m, d]) => `${MATERIALS_BY_ID.get(m)?.name ?? m} (${d.amount} toplandı)`);
  return { title: ENEMIES[e.defId]?.name ?? e.defId, lines: [`Seviye ${e.level}`, loot.length ? `Gözlenen loot: ${loot.join(', ')}` : 'Gözlenen loot: henüz yok'] };
}

/** Problems in the map data (empty = valid): unknown icons, markers outside the walkable world, duplicate ids. */
export function checkMapData(markers: readonly MapMarker[] = mapMarkers()): string[] {
  const bad: string[] = [];
  const icons = MAP.icons as Record<string, unknown>;
  const half = WORLD.walkHalf ?? WORLD.halfSize;
  const seen = new Set<string>();
  for (const m of markers) {
    if (!icons[m.kind]) bad.push(`${m.id}: no icon "${m.kind}"`);
    if (!Number.isFinite(m.x) || !Number.isFinite(m.z) || Math.abs(m.x) > half || Math.abs(m.z) > half) bad.push(`${m.id}: outside the world (${m.x}, ${m.z})`);
    const key = `${m.kind}:${m.id}`;
    if (seen.has(key)) bad.push(`${key}: duplicate`);
    seen.add(key);
  }
  for (const k of ['golem', 'village', 'npc', 'camp', 'station', 'target'] as const) {
    const ic = MAP.icons[k];
    if (!ic || !['arrow', 'house', 'dot', 'camp', 'ring', 'anvil'].includes(ic.shape) || !(ic.size > 0)) bad.push(`icon ${k}: bad`);
  }
  if (!(MAP.pxPerUnit > 0 && MAP.pxPerUnit <= 4) || !(MAP.zoom.min > 0 && MAP.zoom.max > MAP.zoom.min) || !(MAP.tapPx >= 16)) bad.push('map pxPerUnit / zoom / tapPx');
  return bad;
}

/** World offset -> screen offset (same turn as the isometric camera: screen down = world (+1, +1)). */
export function toScreen(dx: number, dz: number): [number, number] {
  return [(dx - dz) * Math.SQRT1_2, (dx + dz) * Math.SQRT1_2];
}

/** Inverse of toScreen. */
export function fromScreen(sx: number, sy: number): [number, number] {
  return [(sx + sy) * Math.SQRT1_2, (sy - sx) * Math.SQRT1_2];
}
