import * as THREE from 'three';
import { TERRAIN } from '../sim/data';
import type { SafeZone } from '../sim/interact';

/**
 * Safe-zone border (5f): a thin band on the ground along each village's
 * safeRadius, draped on the terrain once at build time. One mesh (one draw
 * call) per zone, shown only while the golem is within `SHOW_DIST` of the edge;
 * per frame only `visible` flips (no allocation).
 */
const SHOW_DIST = 25;
const HALF_WIDTH = 0.16;
/** Above the coarser terrain mesh between samples; polygon offset pulls it forward too. */
const LIFT = 0.2;

export class ZoneRing {
  readonly group = new THREE.Group();
  private rings: { mesh: THREE.Mesh; x: number; z: number; r: number; zone: SafeZone }[] = [];
  private readonly mat = new THREE.MeshBasicMaterial({ color: 0xfff4d6, transparent: true, opacity: 0.75, depthWrite: false, fog: true, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -4, side: THREE.DoubleSide, forceSinglePass: true }) // double-sided but one pass: 1 draw call;

  set(zones: readonly SafeZone[]): void {
    for (const r of this.rings) r.mesh.geometry.dispose();
    this.group.clear();
    this.rings = zones.map((z) => {
      const mesh = new THREE.Mesh(ZoneRing.band(z.x, z.z, z.r), this.mat);
      mesh.visible = false;
      mesh.renderOrder = 1;
      mesh.frustumCulled = true;
      this.group.add(mesh);
      return { mesh, x: z.x, z: z.z, r: z.r, zone: z };
    });
  }

  /** Show rings near the golem (call once per frame). */
  update(px: number, pz: number): void {
    for (const r of this.rings) {
      const edge = Math.abs(Math.hypot(px - r.x, pz - r.z) - r.r);
      const show = edge <= SHOW_DIST && !r.zone.off; // Aşama 15: no ring while the village is invaded (zone off)
      if (r.mesh.visible !== show) r.mesh.visible = show;
    }
  }

  /** Visible ring count (dev state / tests). */
  get shown(): number {
    return this.rings.filter((r) => r.mesh.visible).length;
  }

  private static band(cx: number, cz: number, r: number): THREE.BufferGeometry {
    const seg = Math.max(64, Math.round(r * 10));
    const pos = new Float32Array((seg + 1) * 2 * 3);
    for (let i = 0; i <= seg; i++) {
      const a = (i / seg) * Math.PI * 2;
      const s = Math.sin(a), c = Math.cos(a);
      for (let k = 0; k < 2; k++) {
        const rr = r + (k ? HALF_WIDTH : -HALF_WIDTH);
        const x = cx + s * rr, z = cz + c * rr;
        const o = (i * 2 + k) * 3;
        pos[o] = x;
        pos[o + 1] = TERRAIN.heightAt(x, z) + LIFT;
        pos[o + 2] = z;
      }
    }
    const idx: number[] = [];
    for (let i = 0; i < seg; i++) {
      const a = i * 2, b = a + 1, c = a + 2, d = a + 3;
      idx.push(a, c, b, b, c, d);
    }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
    g.setIndex(idx);
    g.computeBoundingSphere();
    return g;
  }
}
