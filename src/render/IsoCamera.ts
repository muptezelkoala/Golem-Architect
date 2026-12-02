import * as THREE from 'three';

/**
 * Orthographic isometric camera locked onto a target. The target is always the
 * exact screen center.
 */
export class IsoCamera {
  readonly camera: THREE.OrthographicCamera;
  /** Visible world height in units. Smaller = more zoomed in. */
  viewHeight = 15;
  private readonly offset: THREE.Vector3;
  private readonly target = new THREE.Vector3();

  constructor() {
    this.camera = new THREE.OrthographicCamera(-1, 1, 1, -1, 0.1, 200);
    // Classic isometric: 45° yaw, ~35.26° pitch (arctan(1/sqrt(2))).
    const yaw = Math.PI / 4;
    const pitch = Math.atan(1 / Math.SQRT2);
    const d = 60;
    this.offset = new THREE.Vector3(
      Math.sin(yaw) * Math.cos(pitch) * d,
      Math.sin(pitch) * d,
      Math.cos(yaw) * Math.cos(pitch) * d,
    );
  }

  resize(width: number, height: number): void {
    const aspect = width / Math.max(1, height);
    // Keep the visible height constant; wider screens simply see more to the sides.
    const h = this.viewHeight / 2;
    const w = h * aspect;
    this.camera.left = -w;
    this.camera.right = w;
    this.camera.top = h;
    this.camera.bottom = -h;
    this.camera.updateProjectionMatrix();
  }

  follow(x: number, y: number, z: number): void {
    this.target.set(x, y, z);
    this.camera.position.copy(this.target).add(this.offset);
    this.camera.lookAt(this.target);
    this.camera.updateMatrixWorld();
  }
}
