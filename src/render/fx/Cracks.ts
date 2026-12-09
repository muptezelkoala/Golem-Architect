import * as THREE from 'three';
import { decalY } from '../ground';

const MAX = 48;
const PER = 12;

/**
 * Ground cracks (Aşama 13: Yer Vuruşu, Deprem): radial dark strips on the ground,
 * one InstancedMesh + one material (= 1 draw call while any crack shows, none
 * otherwise). Fixed pool of MAX strips, no allocation after construction.
 */
export class Cracks {
  readonly mesh: THREE.InstancedMesh;
  private readonly t = new Float32Array(MAX);
  private readonly dur = new Float32Array(MAX);
  private readonly len = new Float32Array(MAX);
  private readonly ang = new Float32Array(MAX);
  private readonly pos = new Float32Array(MAX * 3);
  private next = 0;
  private live = 0;
  private readonly m = new THREE.Matrix4();
  private readonly q = new THREE.Quaternion();
  private readonly v = new THREE.Vector3();
  private readonly s = new THREE.Vector3();
  private readonly up = new THREE.Vector3(0, 1, 0);

  constructor() {
    // A unit strip from the origin along +x, lying on the ground.
    const geo = new THREE.PlaneGeometry(1, 1);
    geo.rotateX(-Math.PI / 2);
    geo.translate(0.5, 0, 0);
    const mat = new THREE.MeshBasicMaterial({ color: 0x5b4a3a, transparent: true, opacity: 0.75, depthWrite: false });
    this.mesh = new THREE.InstancedMesh(geo, mat, MAX);
    this.mesh.renderOrder = 2;
    this.mesh.frustumCulled = false;
    this.mesh.visible = false;
    this.m.makeScale(0, 0, 0);
    for (let i = 0; i < MAX; i++) {
      this.mesh.setMatrixAt(i, this.m);
      this.t[i] = this.dur[i] = 1;
    }
  }

  /** `n` strips (≤ 12) radiating from (x, z) out to ~radius, visible `seconds`. */
  spawn(x: number, z: number, radius: number, n: number, seconds: number): void {
    const y = decalY(x, z, radius, 0.05);
    const base = Math.random() * Math.PI * 2;
    for (let k = 0; k < Math.min(PER, n); k++) {
      const i = this.next;
      this.next = (this.next + 1) % MAX;
      this.t[i] = 0;
      this.dur[i] = seconds;
      this.len[i] = radius * (0.45 + Math.random() * 0.5);
      this.ang[i] = base + (k / n) * Math.PI * 2 + (Math.random() - 0.5) * 0.5;
      this.pos[i * 3] = x;
      this.pos[i * 3 + 1] = y;
      this.pos[i * 3 + 2] = z;
    }
    this.mesh.visible = true;
  }

  update(dt: number): void {
    if (!this.mesh.visible) return;
    this.live = 0;
    for (let i = 0; i < MAX; i++) {
      if (this.t[i] >= this.dur[i]) continue;
      this.t[i] += dt;
      const k = Math.min(1, this.t[i] / this.dur[i]);
      // Grows out fast, then thins away.
      const grow = Math.min(1, k * 6);
      const w = k >= 1 ? 0 : 0.22 * (1 - k * k);
      this.q.setFromAxisAngle(this.up, this.ang[i]);
      this.v.set(this.pos[i * 3], this.pos[i * 3 + 1], this.pos[i * 3 + 2]);
      this.s.set(this.len[i] * grow, 1, w);
      this.m.compose(this.v, this.q, this.s);
      this.mesh.setMatrixAt(i, this.m);
      if (k < 1) this.live++;
    }
    this.mesh.instanceMatrix.needsUpdate = true;
    if (this.live === 0) this.mesh.visible = false;
  }
}
