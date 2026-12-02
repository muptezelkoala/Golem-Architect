import * as THREE from 'three';

/** Single reusable ring that pulses where the player tapped. No allocations per tap. */
export class MoveMarker {
  readonly mesh: THREE.Mesh;
  private readonly material: THREE.MeshBasicMaterial;
  private t = 1;

  constructor() {
    this.material = new THREE.MeshBasicMaterial({
      color: 0x7ef0ff,
      transparent: true,
      depthWrite: false,
    });
    this.mesh = new THREE.Mesh(new THREE.RingGeometry(0.35, 0.5, 24), this.material);
    this.mesh.rotation.x = -Math.PI / 2;
    this.mesh.renderOrder = 1;
    this.mesh.visible = false;
  }

  show(x: number, z: number): void {
    this.mesh.position.set(x, 0.03, z);
    this.t = 0;
    this.mesh.visible = true;
  }

  update(dt: number): void {
    if (!this.mesh.visible) return;
    this.t += dt / 0.45;
    if (this.t >= 1) {
      this.mesh.visible = false;
      return;
    }
    const s = 1.2 - 0.6 * this.t;
    this.mesh.scale.set(s, s, s);
    this.material.opacity = 1 - this.t;
  }
}
