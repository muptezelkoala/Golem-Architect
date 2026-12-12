import * as THREE from 'three';
import type { Loadout } from '../sim/data';
import type { Entity, EntityId } from '../sim/entity';
import type { SimEvent } from '../sim/events';
import { angleDelta } from '../sim/math';
import type { World } from '../sim/World';
import { EnemyView, PlayerView, ProjectileView, type FxContext, type View } from './views';
import { CORPSE, corpseCap } from './renderConfig';

interface Pose {
  x: number;
  y: number;
  z: number;
  /** Ground height (without the airborne lift): the blob shadow stays on the ground. */
  gy: number;
  facing: number;
}

interface Slot {
  id: EntityId;
  poolKey: string;
  view: View;
  prev: Pose;
  curr: Pose;
  /** Blob shadow size (0 = none). */
  shadow: number;
}

let shadowTex: THREE.Texture | undefined;
function blobShadowTexture(): THREE.Texture {
  if (shadowTex) return shadowTex;
  const c = document.createElement('canvas');
  c.width = c.height = 64;
  const g = c.getContext('2d')!;
  const grad = g.createRadialGradient(32, 32, 4, 32, 32, 32);
  grad.addColorStop(0, 'rgba(0,0,0,0.6)');
  grad.addColorStop(1, 'rgba(0,0,0,0)');
  g.fillStyle = grad;
  g.fillRect(0, 0, 64, 64);
  shadowTex = new THREE.CanvasTexture(c);
  return shadowTex;
}

/**
 * Mirrors simulation entities as views. Keeps previous/current tick pose so
 * rendering interpolates smoothly at any frame rate; views of removed entities
 * go back to a pool (no allocations during waves).
 */
export class EntityViews {
  private slots = new Map<EntityId, Slot>();
  private pool = new Map<string, View[]>();
  private seen = new Set<EntityId>();
  private shadowGeo = new THREE.PlaneGeometry(1, 1).rotateX(-Math.PI / 2);
  private shadowMat = new THREE.MeshBasicMaterial({ map: blobShadowTexture(), transparent: true, depthWrite: false });
  loadout: Loadout | null = null;

  /** All blob shadows in one instanced draw call (was one draw per entity). */
  private readonly shadows: THREE.InstancedMesh;
  private readonly sm = new THREE.Matrix4();

  constructor(
    private readonly scene: THREE.Scene,
    private readonly fx: FxContext,
  ) {
    this.shadows = new THREE.InstancedMesh(this.shadowGeo, this.shadowMat, 128);
    this.shadows.frustumCulled = false;
    this.shadows.renderOrder = 1;
    this.shadows.count = 0;
    scene.add(this.shadows);
  }

  setBlobShadows(on: boolean): void {
    this.shadowMat.visible = on;
  }

  get player(): PlayerView | null {
    for (const s of this.slots.values()) if (s.view instanceof PlayerView) return s.view;
    return null;
  }

  private key(e: Entity): string {
    return e.kind === 'enemy' ? `enemy:${e.defId}${this.fx.level === 0 ? ':lo' : ''}` : e.kind;
  }

  private create(e: Entity): View {
    let v: View;
    if (e.kind === 'player') v = new PlayerView(this.loadout!, this.fx);
    else if (e.kind === 'enemy') v = new EnemyView(e.defId, this.fx);
    else v = new ProjectileView(this.fx);
    return v;
  }

  /** Call after every simulation tick. */
  sync(world: World): void {
    this.seen.clear();
    for (const e of world.entities.values()) {
      this.seen.add(e.id);
      let s = this.slots.get(e.id);
      if (!s) {
        const k = this.key(e);
        const view = this.pool.get(k)?.pop() ?? this.create(e);
        view.reset();
        const pose = { x: e.pos.x, y: e.y + (e.lift ?? 0), z: e.pos.z, gy: e.y, facing: e.facing };
        s = { id: e.id, poolKey: k, view, prev: { ...pose }, curr: { ...pose }, shadow: e.kind === 'projectile' ? 0 : e.radius * 3.2 };
        view.root.position.set(pose.x, pose.y, pose.z);
        this.slots.set(e.id, s);
        this.scene.add(view.root);
      }
      s.prev.x = s.curr.x;
      s.prev.y = s.curr.y;
      s.prev.z = s.curr.z;
      s.prev.gy = s.curr.gy;
      s.prev.facing = s.curr.facing;
      s.curr.x = e.pos.x;
      s.curr.y = e.y + (e.lift ?? 0); // airborne: visual arc (Aşama 13)
      s.curr.z = e.pos.z;
      s.curr.gy = e.y;
      s.curr.facing = e.facing;
      s.view.sync(e);
    }
    for (const [id, s] of this.slots) {
      if (this.seen.has(id)) continue;
      this.scene.remove(s.view.root);
      if (s.view instanceof PlayerView) {
        this.slots.delete(id);
        continue; // player views are rebuilt per run (loadout may change)
      }
      let list = this.pool.get(s.poolKey);
      if (!list) this.pool.set(s.poolKey, (list = []));
      list.push(s.view);
      this.slots.delete(id);
    }
  }

  /** Route simulation events to the views they concern. */
  dispatch(ev: SimEvent): void {
    const id = 'id' in ev ? ev.id : ev.type === 'damage' ? ev.target : -1;
    this.slots.get(id)?.view.onEvent(ev);
  }

  private readonly cutD = new Float32Array(16);
  /**
   * Canopy cut targets (R6): the `max` nearest living, drawn enemies within `range` of (fx, fz),
   * written as x, groundY, z triples into `out` from triple `at`. Returns how many were written.
   */
  nearestEnemies(fx: number, fz: number, range: number, max: number, out: Float32Array, at: number): number {
    const d = this.cutD;
    let n = 0;
    const r2 = range * range;
    for (const s of this.slots.values()) {
      const v = s.view;
      if (!(v instanceof EnemyView) || v.deadAge >= 0 || !v.root.visible) continue;
      const p = v.root.position;
      const d2 = (p.x - fx) ** 2 + (p.z - fz) ** 2;
      if (d2 > r2) continue;
      // insertion into the sorted short list (max is small)
      let k = n < max ? n++ : max;
      if (k === max && d2 >= d[max - 1]) continue;
      if (k === max) k = max - 1;
      while (k > 0 && d[k - 1] > d2) {
        d[k] = d[k - 1];
        out[(at + k) * 3] = out[(at + k - 1) * 3];
        out[(at + k) * 3 + 1] = out[(at + k - 1) * 3 + 1];
        out[(at + k) * 3 + 2] = out[(at + k - 1) * 3 + 2];
        k--;
      }
      d[k] = d2;
      out[(at + k) * 3] = p.x;
      out[(at + k) * 3 + 1] = s.curr.gy;
      out[(at + k) * 3 + 2] = p.z;
    }
    return n;
  }

  /** Interpolated world position for an entity (camera, effects). */
  positionOf(id: EntityId, alpha: number, out: THREE.Vector3): boolean {
    const s = this.slots.get(id);
    if (!s) return false;
    out.set(s.prev.x + (s.curr.x - s.prev.x) * alpha, s.prev.y + (s.curr.y - s.prev.y) * alpha, s.prev.z + (s.curr.z - s.prev.z) * alpha);
    return true;
  }

  /** Corpse cap scratch (reused, no allocation per frame). */
  private readonly corpseViews: EnemyView[] = [];
  private readonly corpseAges: number[] = [];
  private readonly corpseHide: boolean[] = [];
  /** Corpses drawn in the last frame (bench / debug). */
  corpsesDrawn = 0;

  /** At most CORPSE.maxDrawn corpses are drawn: the oldest over the cap are hidden (render only). */
  private capCorpses(): void {
    const vs = this.corpseViews, ages = this.corpseAges;
    vs.length = ages.length = 0;
    for (const s of this.slots.values()) {
      const v = s.view;
      if (v instanceof EnemyView && v.deadAge >= 0 && v.deadAge < CORPSE.visibleSec) {
        vs.push(v);
        ages.push(v.deadAge);
      }
    }
    corpseCap(ages, CORPSE.maxDrawn, this.corpseHide);
    for (let i = 0; i < vs.length; i++) vs[i].corpseHidden = this.corpseHide[i];
  }

  update(alpha: number, dt: number): void {
    this.capCorpses();
    let n = 0;
    let corpses = 0;
    for (const s of this.slots.values()) {
      const r = s.view.root;
      r.position.x = s.prev.x + (s.curr.x - s.prev.x) * alpha;
      r.position.y = s.prev.y + (s.curr.y - s.prev.y) * alpha;
      r.position.z = s.prev.z + (s.curr.z - s.prev.z) * alpha;
      r.rotation.y = s.prev.facing + angleDelta(s.prev.facing, s.curr.facing) * alpha;
      s.view.update(dt);
      if (!r.visible) continue; // culled / hidden corpse: no shadow either
      if (s.view instanceof EnemyView && s.view.deadAge >= 0) corpses++;
      if (s.shadow > 0 && n < 128) {
        // On the ground even while the body is thrown up (Aşama 13 lift): interpolated ground height.
        const gy = s.prev.gy + (s.curr.gy - s.prev.gy) * alpha;
        this.sm.makeScale(s.shadow, 1, s.shadow).setPosition(r.position.x, gy + 0.02 + s.shadow * 0.06, r.position.z);
        this.shadows.setMatrixAt(n++, this.sm);
      }
    }
    this.shadows.count = n;
    this.shadows.instanceMatrix.needsUpdate = true;
    this.corpsesDrawn = corpses;
  }

  /**
   * Shader / upload warm-up: build one view per kind, place them at `at`
   * for a single render, then park them in the pool for the first spawns.
   */
  prewarm(specs: { kind: Entity['kind']; defId: string; flash?: boolean }[], at: THREE.Vector3): () => void {
    const made: { key: string; view: View }[] = [];
    specs.forEach((spec, i) => {
      const e = { kind: spec.kind, defId: spec.defId, radius: 0.5 } as Entity;
      const view = this.create(e);
      view.reset();
      // Flashing copies compile the hit-flash material variants too.
      if (spec.flash) {
        view.onEvent({ type: 'damage', target: 0, source: 0, amount: 1, crit: false, x: 0, z: 0 });
        view.update(0);
      }
      view.root.position.set(at.x + (i % 4) - 1.5, at.y, at.z + Math.floor(i / 4) - 1);
      view.root.updateMatrixWorld(true);
      this.scene.add(view.root);
      made.push({ key: this.key(e), view });
    });
    return () => {
      for (const m of made) {
        this.scene.remove(m.view.root);
        let list = this.pool.get(m.key);
        if (!list) this.pool.set(m.key, (list = []));
        list.push(m.view);
      }
    };
  }

  /** Remove everything (new run). */
  clear(): void {
    for (const s of this.slots.values()) this.scene.remove(s.view.root);
    this.slots.clear();
  }
}
