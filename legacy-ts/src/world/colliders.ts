// Pure static-collision baking (build time): decor instances + per-model shapes
// (src/data/colliders.json) -> world-space circles and oriented boxes.
import type { Instance } from './layout';

export interface ModelCollider {
  /** [x, z, r] */
  circle?: [number, number, number];
  /** [x, z, halfWidth(model X), halfDepth(model Z)] */
  box?: [number, number, number, number];
}
export type ColliderDefs = Record<string, ModelCollider[]>;

/** Flat world-space colliders: circles [x,z,r]..., boxes [x,z,hw,hd,c,s]... (hw along (c,s), hd along (-s,c)). */
export interface StaticColliders {
  circles: number[];
  boxes: number[];
}

const r3 = (v: number) => Math.round(v * 1000) / 1000;

export function bakeColliders(instances: Instance[], defs: ColliderDefs, extraBoxes: number[], walkHalf: number): StaticColliders {
  const circles: number[] = [];
  const boxes: number[] = [...extraBoxes];
  const lim = walkHalf + 4;
  for (const it of instances) {
    const shapes = defs[it.model];
    if (!shapes || Math.abs(it.x) > lim || Math.abs(it.z) > lim) continue;
    const c = Math.cos(it.rotY), s = -Math.sin(it.rotY); // model X axis in world xz = (c, s)
    for (const sh of shapes) {
      const [lx, lz] = sh.circle ?? sh.box!;
      const wx = it.x + (lx * c - lz * s) * it.scale;
      const wz = it.z + (lx * s + lz * c) * it.scale;
      if (sh.circle) circles.push(r3(wx), r3(wz), r3(sh.circle[2] * it.scale));
      else boxes.push(r3(wx), r3(wz), r3(sh.box![2] * it.scale), r3(sh.box![3] * it.scale), r3(c), r3(s));
    }
  }
  return { circles, boxes };
}

/**
 * Bridge rails as two thin boxes along the side edges (same placement as the
 * rail mesh in render/Bridge.ts). The collision rails are shorter than the
 * mesh (`RAIL_TRIM` each end): the road bends into the bridge, so its edge
 * crosses the rail line diagonally and a full-length rail caught the golem at
 * the entrance (the stress bot got stuck there).
 */
export const RAIL_TRIM = 1.3;
export function bridgeRailBoxes(bridges: { x: number; z: number; dx: number; dz: number; halfLen: number; halfWid: number }[]): number[] {
  const out: number[] = [];
  for (const b of bridges)
    for (const side of [-1, 1]) {
      const across = side * (b.halfWid + 0.12);
      out.push(r3(b.x - b.dz * across), r3(b.z + b.dx * across), r3(b.halfLen + 0.1 - RAIL_TRIM), 0.1, r3(b.dx), r3(b.dz));
    }
  return out;
}
