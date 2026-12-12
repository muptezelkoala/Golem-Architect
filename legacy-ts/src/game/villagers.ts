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
import { npcUnlockSec } from '../sim/village';
import { TICK_RATE } from '../sim/constants';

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

/** Walk along `pts` (village-relative) at `speed` for `t` seconds (t < 0: waiting at the start; past the end: resting). */
export function walkRoute(pts: readonly (readonly [number, number])[], t: number, speed: number, restRot: number): { x: number; z: number; rot: number; walking: boolean } {
  const [ax, az] = pts[0];
  if (pts.length < 2) return { x: ax, z: az, rot: restRot, walking: false };
  if (t < 0) return { x: ax, z: az, rot: Math.atan2(pts[1][0] - ax, pts[1][1] - az), walking: false };
  let s = t * speed;
  for (let i = 0; i + 1 < pts.length; i++) {
    const [px, pz] = pts[i], [qx, qz] = pts[i + 1];
    const d = Math.hypot(qx - px, qz - pz);
    if (s < d && d > 1e-6) {
      const k = s / d;
      return { x: px + (qx - px) * k, z: pz + (qz - pz) * k, rot: Math.atan2(qx - px, qz - pz), walking: true };
    }
    s -= d;
  }
  const [bx, bz] = pts[pts.length - 1];
  return { x: bx, z: bz, rot: restRot, walking: false };
}

/** Walk of NPC `n` once it shows up (village-relative points: start, waypoints, spot). */
export function npcRoute(v: VillageDef, n: NpcDef): [number, number][] {
  const start = n.from ? v.buildings?.[n.from.house]?.door : n.outside ? ([n.outside.x, n.outside.z] as [number, number]) : undefined;
  return start ? [start, ...(n.path ?? []), [n.x, n.z]] : [[n.x, n.z]];
}

/** Walk of villager `i` out of its house (door, waypoints, spot). */
export function villagerRoute(v: VillageDef, i: number): [number, number][] {
  const vl = v.villagers!.list[i];
  const door = v.buildings?.[vl.house]?.door ?? vl.spot;
  return [door, ...(vl.path ?? []), vl.spot];
}

/**
 * Everyone of village `v` for `state` after `sec` seconds in it. `forceOut`
 * (bench `?village=ruined`): villagers and every NPC drawn at their spots even while invaded / locked.
 * Aşama 16: NPCs show up when unlocked (npcs.json unlock) and walk in along their path.
 */
export function villagePeople(v: VillageDef, state: VillageProgress, sec: number, forceOut = false, npcs: readonly NpcDef[] = NPCS): Placed[] {
  const out: Placed[] = [];
  const speed = VILLAGER_LOOK.walkSpeed;
  const sim = { state, t: Math.round(sec * TICK_RATE) };
  for (const n of npcs) {
    if (n.village !== v.id) continue;
    const rest = (n.rot * Math.PI) / 180;
    let p = { x: n.x, z: n.z, rot: rest, walking: false };
    let visible = true;
    if (state === 'invaded' && n.outside) p = { x: n.outside.x, z: n.outside.z, rot: (n.outside.rot * Math.PI) / 180, walking: false };
    else if (state === 'cleared' && n.outside && !n.from) p = walkRoute(npcRoute(v, n), sec, speed, rest);
    else if (!forceOut) {
      const since = npcUnlockSec(n, sim);
      if (since < 0) visible = false;
      else if (Number.isFinite(since)) {
        p = walkRoute(npcRoute(v, n), since, speed, rest);
        visible = since >= 0;
      }
    }
    out.push({ key: `npc:${n.id}`, x: v.x + p.x, z: v.z + p.z, rot: p.rot, walking: p.walking, visible, color: n.color ?? '#c9a46a', scale: n.scale ?? 1 });
  }
  const list = v.villagers?.list ?? [];
  list.forEach((vl, i) => {
    const restRot = Math.atan2(-vl.spot[0], -vl.spot[1]); // face the village center
    let p = { x: vl.spot[0], z: vl.spot[1], rot: restRot, walking: false };
    let visible = state !== 'invaded' || forceOut;
    if (state === 'cleared') {
      const t = sec - i * EXIT_STAGGER;
      visible = t >= 0;
      p = walkRoute(villagerRoute(v, i), t, speed, restRot);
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

/** Door / start clearance (u): the first stretch of a walk may touch its own house. */
export const PATH_START_SKIP = 0.8;

/** Points along a walk (every 0.2 u) that `blocked` reports, as "x,z" (tests, tools/dev/pathcheck.ts). */
export function pathHits(pts: readonly (readonly [number, number])[], blocked: (x: number, z: number) => boolean): string[] {
  const bad: string[] = [];
  let walked = 0;
  for (let i = 0; i + 1 < pts.length; i++) {
    const [ax, az] = pts[i], [bx, bz] = pts[i + 1];
    const d = Math.hypot(bx - ax, bz - az);
    for (let s = 0; s <= d; s += 0.2) {
      const x = ax + ((bx - ax) * s) / (d || 1), z = az + ((bz - az) * s) / (d || 1);
      if (walked + s >= PATH_START_SKIP && blocked(x, z)) bad.push(`${x.toFixed(1)},${z.toFixed(1)}`);
    }
    walked += d;
  }
  return bad;
}
