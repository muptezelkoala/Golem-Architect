import * as THREE from 'three';
import type { Loadout } from '../sim/data';
import type { Entity, EntityId } from '../sim/entity';
import type { SimEvent } from '../sim/events';
import { angleDelta } from '../sim/math';
import type { World } from '../sim/World';
import { EnemyView, PlayerView, ProjectileView, type FxContext, type View } from './views';

interface Pose {
  x: number;
  z: number;
  facing: number;
}

interface Slot {
  id: EntityId;
  poolKey: string;
  view: View;
  prev: Pose;
  curr: Pose;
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

  constructor(
    private readonly scene: THREE.Scene,
    private readonly fx: FxContext,
  ) {}

  setBlobShadows(on: boolean): void {
    this.shadowMat.visible = on;
  }

  get player(): PlayerView | null {
    for (const s of this.slots.values()) if (s.view instanceof PlayerView) return s.view;
    return null;
  }

  private key(e: Entity): string {
    return e.kind === 'enemy' ? `enemy:${e.defId}` : e.kind;
  }

  private create(e: Entity): View {
    let v: View;
    if (e.kind === 'player') v = new PlayerView(this.loadout!, this.fx);
    else if (e.kind === 'enemy') v = new EnemyView(e.defId, this.fx);
    else v = new ProjectileView(this.fx);
    if (e.kind !== 'projectile') {
      const sh = new THREE.Mesh(this.shadowGeo, this.shadowMat);
      sh.position.y = 0.02;
      sh.scale.setScalar(e.radius * 3.2);
      sh.renderOrder = 1;
      v.root.add(sh);
    }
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
        const pose = { x: e.pos.x, z: e.pos.z, facing: e.facing };
        s = { id: e.id, poolKey: k, view, prev: { ...pose }, curr: { ...pose } };
        view.root.position.set(pose.x, 0, pose.z);
        this.slots.set(e.id, s);
        this.scene.add(view.root);
      }
      s.prev.x = s.curr.x;
      s.prev.z = s.curr.z;
      s.prev.facing = s.curr.facing;
      s.curr.x = e.pos.x;
      s.curr.z = e.pos.z;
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

  /** Interpolated world position for an entity (camera, effects). */
  positionOf(id: EntityId, alpha: number, out: THREE.Vector3): boolean {
    const s = this.slots.get(id);
    if (!s) return false;
    out.set(s.prev.x + (s.curr.x - s.prev.x) * alpha, 0, s.prev.z + (s.curr.z - s.prev.z) * alpha);
    return true;
  }

  update(alpha: number, dt: number): void {
    for (const s of this.slots.values()) {
      const r = s.view.root;
      r.position.x = s.prev.x + (s.curr.x - s.prev.x) * alpha;
      r.position.z = s.prev.z + (s.curr.z - s.prev.z) * alpha;
      r.rotation.y = s.prev.facing + angleDelta(s.prev.facing, s.curr.facing) * alpha;
      s.view.update(dt);
    }
  }

  /** Remove everything (new run). */
  clear(): void {
    for (const s of this.slots.values()) this.scene.remove(s.view.root);
    this.slots.clear();
  }
}
