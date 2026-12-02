import * as THREE from 'three';
import { assets } from '../assets/AssetRegistry';
import type { EntityId } from '../sim/entity';
import { angleDelta } from '../sim/math';
import type { World } from '../sim/World';

interface Pose {
  x: number;
  z: number;
  facing: number;
}

interface View {
  id: EntityId;
  visual: string;
  root: THREE.Object3D;
  prev: Pose;
  curr: Pose;
  moving: boolean;
  walkPhase: number;
  parts: Record<string, THREE.Object3D | undefined>;
}

let shadowTex: THREE.Texture | undefined;
function blobShadowTexture(): THREE.Texture {
  if (shadowTex) return shadowTex;
  const c = document.createElement('canvas');
  c.width = c.height = 64;
  const g = c.getContext('2d')!;
  const grad = g.createRadialGradient(32, 32, 4, 32, 32, 32);
  grad.addColorStop(0, 'rgba(0,0,0,0.55)');
  grad.addColorStop(1, 'rgba(0,0,0,0)');
  g.fillStyle = grad;
  g.fillRect(0, 0, 64, 64);
  shadowTex = new THREE.CanvasTexture(c);
  return shadowTex;
}

/**
 * Mirrors simulation entities as scene objects. Keeps the previous and current
 * tick pose so rendering can interpolate smoothly at any frame rate.
 * Objects of despawned entities go back to a per-visual pool for reuse.
 */
export class EntityViews {
  private views = new Map<EntityId, View>();
  private pool = new Map<string, THREE.Object3D[]>();
  private shadowGeo = new THREE.PlaneGeometry(1.6, 1.6);
  private shadowMat = new THREE.MeshBasicMaterial({
    map: blobShadowTexture(),
    transparent: true,
    depthWrite: false,
  });
  private seen = new Set<EntityId>();

  constructor(private readonly scene: THREE.Scene) {}

  /** Call after every simulation tick. */
  sync(world: World): void {
    this.seen.clear();
    for (const e of world.entities.values()) {
      this.seen.add(e.id);
      let v = this.views.get(e.id);
      if (!v) {
        const root = this.acquire(e.visual);
        const pose = { x: e.pos.x, z: e.pos.z, facing: e.facing };
        v = {
          id: e.id,
          visual: e.visual,
          root,
          prev: { ...pose },
          curr: { ...pose },
          moving: false,
          walkPhase: 0,
          parts: {
            body: root.getObjectByName('body'),
            leg_l: root.getObjectByName('leg_l'),
            leg_r: root.getObjectByName('leg_r'),
            arm_l: root.getObjectByName('arm_l'),
            arm_r: root.getObjectByName('arm_r'),
          },
        };
        this.views.set(e.id, v);
        this.scene.add(root);
      }
      v.prev.x = v.curr.x;
      v.prev.z = v.curr.z;
      v.prev.facing = v.curr.facing;
      v.curr.x = e.pos.x;
      v.curr.z = e.pos.z;
      v.curr.facing = e.facing;
      v.moving = e.move.active;
    }
    for (const [id, v] of this.views) {
      if (!this.seen.has(id)) {
        this.scene.remove(v.root);
        this.release(v.visual, v.root);
        this.views.delete(id);
      }
    }
  }

  /** Blob shadows are used when real shadow maps are off (cheaper). */
  setBlobShadows(on: boolean): void {
    this.shadowMat.visible = on;
  }

  /** Interpolated world position for an entity (used by the camera). */
  positionOf(id: EntityId, alpha: number, out: THREE.Vector3): boolean {
    const v = this.views.get(id);
    if (!v) return false;
    out.set(v.prev.x + (v.curr.x - v.prev.x) * alpha, 0, v.prev.z + (v.curr.z - v.prev.z) * alpha);
    return true;
  }

  update(alpha: number, dt: number): void {
    for (const v of this.views.values()) {
      const x = v.prev.x + (v.curr.x - v.prev.x) * alpha;
      const z = v.prev.z + (v.curr.z - v.prev.z) * alpha;
      const f = v.prev.facing + angleDelta(v.prev.facing, v.curr.facing) * alpha;
      v.root.position.set(x, 0, z);
      v.root.rotation.y = f;

      // Simple procedural walk cycle on the limb parts.
      const target = v.moving ? 1 : 0;
      v.walkPhase += dt * 9 * target;
      const swing = Math.sin(v.walkPhase) * 0.6 * target;
      const p = v.parts;
      if (p.leg_l) p.leg_l.rotation.x = swing;
      if (p.leg_r) p.leg_r.rotation.x = -swing;
      if (p.arm_l) p.arm_l.rotation.x = -swing * 0.7;
      if (p.arm_r) p.arm_r.rotation.x = swing * 0.7;
      if (p.body) p.body.position.y = Math.abs(Math.cos(v.walkPhase)) * 0.06 * target;
    }
  }

  private acquire(visual: string): THREE.Object3D {
    const pooled = this.pool.get(visual)?.pop();
    if (pooled) return pooled;
    const obj = assets.create(visual);
    const shadow = new THREE.Mesh(this.shadowGeo, this.shadowMat);
    shadow.rotation.x = -Math.PI / 2;
    shadow.position.y = 0.02;
    shadow.name = 'blobShadow';
    obj.add(shadow);
    return obj;
  }

  private release(visual: string, obj: THREE.Object3D): void {
    let list = this.pool.get(visual);
    if (!list) this.pool.set(visual, (list = []));
    list.push(obj);
  }
}
