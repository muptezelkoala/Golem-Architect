/**
 * Villager placement (R2/R3, Aşama 15), pure: where the elder and the villagers
 * of a village stand / walk for its state and the seconds spent in it. The
 * render reads the result (VillagerViews), the bubbles pick speakers from it.
 *
 * invaded: the elder waits outside (npc.outside), the villagers are inside
 * their houses (hidden). cleared: the elder walks to his spot near the center,
 * the villagers step out of their doors one after the other and walk to their
 * spots. Later states: everyone at their spot.
 */
import { NPCS, VILLAGER_LOOK, type NpcDef, type VillageDef, type VillageProgress } from '../sim/data';
import { npcSpot } from '../sim/village';

export interface Placed {
  /** 'npc:<id>' or 'villager:<index>'. */
  key: string;
  x: number;
  z: number;
  /** Facing (radians, 0 = +z). */
  rot: number;
  walking: boolean;
  visible: boolean;
  color: string;
  scale: number;
}

/** Seconds between two villagers leaving their houses. */
export const EXIT_STAGGER = 0.9;

function walkPath(ax: number, az: number, bx: number, bz: number, t: number, speed: number, restRot: number): { x: number; z: number; rot: number; walking: boolean } {
  const d = Math.hypot(bx - ax, bz - az);
  const s = Math.max(0, t) * speed;
  if (t < 0) return { x: ax, z: az, rot: Math.atan2(bx - ax, bz - az), walking: false };
  if (s >= d || d < 1e-6) return { x: bx, z: bz, rot: restRot, walking: false };
  const k = s / d;
  return { x: ax + (bx - ax) * k, z: az + (bz - az) * k, rot: Math.atan2(bx - ax, bz - az), walking: true };
}

/**
 * Everyone of village `v` for `state` after `sec` seconds in it. `forceOut`
 * (bench `?village=ruined`): villagers drawn at their spots even while invaded.
 */
export function villagePeople(v: VillageDef, state: VillageProgress, sec: number, forceOut = false, npcs: readonly NpcDef[] = NPCS): Placed[] {
  const out: Placed[] = [];
  const speed = VILLAGER_LOOK.walkSpeed;
  for (const n of npcs) {
    if (n.village !== v.id) continue;
    const home = npcSpot(n, 'repaired'), rest = (home.rot * Math.PI) / 180;
    let p = { x: home.x, z: home.z, rot: rest, walking: false };
    if (state === 'invaded' && n.outside) p = { x: n.outside.x, z: n.outside.z, rot: (n.outside.rot * Math.PI) / 180, walking: false };
    else if (state === 'cleared' && n.outside) p = walkPath(n.outside.x, n.outside.z, home.x, home.z, sec, speed, rest);
    out.push({ key: `npc:${n.id}`, x: v.x + p.x, z: v.z + p.z, rot: p.rot, walking: p.walking, visible: true, color: n.color ?? '#c9a46a', scale: n.scale ?? 1 });
  }
  const list = v.villagers?.list ?? [];
  list.forEach((vl, i) => {
    const b = v.buildings?.[vl.house];
    const door = b?.door ?? vl.spot;
    const restRot = Math.atan2(-vl.spot[0], -vl.spot[1]); // face the village center
    let p = { x: vl.spot[0], z: vl.spot[1], rot: restRot, walking: false };
    let visible = state !== 'invaded' || forceOut;
    if (state === 'cleared') {
      const t = sec - i * EXIT_STAGGER;
      visible = t >= 0;
      p = walkPath(door[0], door[1], vl.spot[0], vl.spot[1], t, speed, restRot);
    }
    out.push({ key: `villager:${i}`, x: v.x + p.x, z: v.z + p.z, rot: p.rot, walking: p.walking, visible, color: vl.color, scale: vl.scale });
  });
  return out;
}

/** Fire points of a village in world space ([x, height above the ground, z]; the render adds the ground height). */
export function firePoints(v: VillageDef, items: readonly { x: number; z: number }[]): [number, number, number][] {
  const out: [number, number, number][] = [];
  for (const b of v.buildings ?? []) {
    const it = items[b.item];
    if (!it) continue;
    for (const [dx, dy, dz] of b.fires) out.push([v.x + it.x + dx, dy, v.z + it.z + dz]);
  }
  return out;
}
