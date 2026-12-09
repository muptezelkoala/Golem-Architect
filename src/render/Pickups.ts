import * as THREE from 'three';
import { LOOT, MATERIALS_BY_ID } from '../sim/data';
import type { Pickup } from '../sim/systems/loot';

/**
 * Material stacks on the ground: ONE InstancedMesh (one draw call whatever the
 * count, no shadow pass), a small faceted stone per pickup tinted by material (materials.json color) and stretched per material (pickupScale, 5h), bobbing and
 * turning. Capacity = LOOT.pickup.maxOnGround (the simulation never exceeds it).
 * Hidden when there is nothing on the ground, so it costs nothing then.
 */
const DEFAULT_SCALE: readonly [number, number, number] = [1, 1, 1];

export class Pickups {
  readonly mesh: THREE.InstancedMesh;
  private readonly list: Pickup[] = [];
  /** Per instance x/y/z scale (materials.json pickupScale): shape tells the material apart with the colour. */
  private readonly scales = new Float32Array(LOOT.pickup.maxOnGround * 3);
  private readonly m = new THREE.Matrix4();
  private readonly q = new THREE.Quaternion();
  private readonly p = new THREE.Vector3();
  private readonly s = new THREE.Vector3(1, 1, 1);
  private readonly axis = new THREE.Vector3(0, 1, 0);
  private readonly c = new THREE.Color();
  private t = 0;

  constructor() {
    const geo = new THREE.OctahedronGeometry(0.34, 0);
    const mat = new THREE.MeshLambertMaterial({ color: 0xffffff, emissive: 0x222222, flatShading: true });
    this.mesh = new THREE.InstancedMesh(geo, mat, LOOT.pickup.maxOnGround);
    this.mesh.name = 'pickups';
    this.mesh.castShadow = false;
    this.mesh.receiveShadow = false;
    this.mesh.frustumCulled = false; // instances spread over the view; one cheap mesh
    this.mesh.count = 0;
    this.mesh.visible = false;
    // Allocate instanceColor up front (also compiles the instanced-color shader variant).
    for (let i = 0; i < LOOT.pickup.maxOnGround; i++) this.mesh.setColorAt(i, this.c.set(0xffffff));
  }

  /** After each simulation tick: the current ground pickups (read only). */
  sync(pickups: readonly Pickup[]): void {
    this.list.length = 0;
    const n = Math.min(pickups.length, LOOT.pickup.maxOnGround);
    for (let i = 0; i < n; i++) {
      const pk = pickups[i];
      this.list.push(pk);
      const m = MATERIALS_BY_ID.get(pk.material);
      this.mesh.setColorAt(i, this.c.set(m?.color ?? '#ffffff'));
      const sc = m?.pickupScale ?? DEFAULT_SCALE;
      this.scales[i * 3] = sc[0];
      this.scales[i * 3 + 1] = sc[1] * 1.45;
      this.scales[i * 3 + 2] = sc[2];
    }
    this.mesh.count = n;
    this.mesh.visible = n > 0;
    if (this.mesh.instanceColor) this.mesh.instanceColor.needsUpdate = true;
  }

  /** Every frame: bob and spin. */
  update(dt: number): void {
    if (!this.mesh.visible) return;
    this.t += dt;
    for (let i = 0; i < this.list.length; i++) {
      const pk = this.list[i];
      const ph = this.t * 2.2 + pk.id * 1.7;
      this.p.set(pk.x, pk.y + 0.55 + Math.sin(ph) * 0.12, pk.z);
      this.q.setFromAxisAngle(this.axis, ph * 0.6);
      this.s.set(this.scales[i * 3], this.scales[i * 3 + 1], this.scales[i * 3 + 2]);
      this.mesh.setMatrixAt(i, this.m.compose(this.p, this.q, this.s));
    }
    this.mesh.instanceMatrix.needsUpdate = true;
  }

  /** Warm-up: show one instance at (x, y, z) so the shader is compiled before the first drop. */
  prewarm(x: number, y: number, z: number): () => void {
    this.mesh.setMatrixAt(0, this.m.makeTranslation(x, y - 50, z));
    this.mesh.instanceMatrix.needsUpdate = true;
    this.mesh.count = 1;
    this.mesh.visible = true;
    return () => {
      this.mesh.count = 0;
      this.mesh.visible = false;
    };
  }
}
