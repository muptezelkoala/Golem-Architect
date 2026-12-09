/**
 * Minimap / full map data (5h), pure (no DOM): markers built from the
 * existing JSON (villages + their NPCs, camps with their enemy types, extra
 * markers in minimap.json) and the screen rotation of the isometric camera.
 */
import { CAMPS, ENEMIES, MINIMAP, NPCS, VILLAGES, VILLAGES_BY_ID, WORLD } from '../sim/data';

export type MarkerKind = 'village' | 'npc' | 'camp' | string;
export interface MapMarker {
  kind: MarkerKind;
  /** Source id (village / npc / camp id; extra markers: "marker<i>"). */
  id: string;
  x: number;
  z: number;
  label: string;
  /** Full map only: e.g. a camp's enemy types. */
  detail?: string;
}

export function mapMarkers(): MapMarker[] {
  const out: MapMarker[] = [];
  for (const v of VILLAGES) out.push({ kind: 'village', id: v.id, x: v.x, z: v.z, label: v.name });
  for (const n of NPCS) {
    const v = VILLAGES_BY_ID.get(n.village);
    if (v) out.push({ kind: 'npc', id: n.id, x: v.x + n.x, z: v.z + n.z, label: n.name });
  }
  for (const c of CAMPS.camps)
    out.push({ kind: 'camp', id: c.id, x: c.x, z: c.z, label: c.name, detail: c.members.map((m) => `${ENEMIES[m.enemy]?.name ?? m.enemy} ×${m.count}`).join(', ') });
  MINIMAP.markers.forEach((m, i) => out.push({ kind: m.icon, id: `marker${i}`, x: m.x, z: m.z, label: m.label ?? '' }));
  return out;
}

/** Problems in the map data (empty = valid): unknown icons, markers outside the walkable world, duplicate ids. */
export function checkMapData(markers: readonly MapMarker[] = mapMarkers()): string[] {
  const bad: string[] = [];
  const icons = MINIMAP.icons as Record<string, unknown>;
  const half = WORLD.walkHalf ?? WORLD.halfSize;
  const seen = new Set<string>();
  for (const m of markers) {
    if (!icons[m.kind]) bad.push(`${m.id}: no icon "${m.kind}"`);
    if (!Number.isFinite(m.x) || !Number.isFinite(m.z) || Math.abs(m.x) > half || Math.abs(m.z) > half) bad.push(`${m.id}: outside the world (${m.x}, ${m.z})`);
    const key = `${m.kind}:${m.id}`;
    if (seen.has(key)) bad.push(`${key}: duplicate`);
    seen.add(key);
  }
  for (const k of ['golem', 'village', 'npc', 'camp', 'target'] as const) {
    const ic = MINIMAP.icons[k];
    if (!ic || !['arrow', 'house', 'dot', 'camp', 'ring'].includes(ic.shape) || !(ic.size > 0)) bad.push(`icon ${k}: bad`);
  }
  if (!(MINIMAP.radius > 0) || !(MINIMAP.sizePx >= 60) || !(MINIMAP.fps > 0)) bad.push('minimap radius / sizePx / fps');
  return bad;
}

/** World offset -> screen offset (same turn as the isometric camera: screen down = world (+1, +1)). */
export function toScreen(dx: number, dz: number): [number, number] {
  return [(dx - dz) * Math.SQRT1_2, (dx + dz) * Math.SQRT1_2];
}
