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
 * THE source of the map's enemy dots (Aşama 11: from the camp state). Active
 * camps: their living members where they stand; dormant camps: every alive slot
 * at its home spot (no enemy object exists). Dead / waiting slots are not shown,
 * a respawned one comes back. Enemies outside camps (stress test) as they are.
 * Dormant dots get a stable negative id (camp index, slot).
 */
export function getMapEnemies(world: World): MapEnemy[] {
  const out: MapEnemy[] = [];
  const inCamp = new Set<number>();
  world.camps.forEach((c, ci) =>
    c.slots.forEach((s, si) => {
      if (s.entityId) {
        inCamp.add(s.entityId);
        const e = world.get(s.entityId);
        if (e && world.isAlive(e)) out.push({ id: e.id, defId: e.defId, x: e.pos.x, z: e.pos.z, level: e.level });
      } else if (s.alive && !c.active) out.push({ id: -(ci * 1024 + si + 1), defId: s.enemy, x: s.x, z: s.z, level: ENEMIES[s.enemy]?.level ?? 1 });
    }),
  );
  for (const e of world.entities.values()) if (e.kind === 'enemy' && !inCamp.has(e.id) && world.isAlive(e)) out.push({ id: e.id, defId: e.defId, x: e.pos.x, z: e.pos.z, level: e.level });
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
