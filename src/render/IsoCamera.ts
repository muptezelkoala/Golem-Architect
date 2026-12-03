import * as THREE from 'three';

/**
 * Orthographic isometric camera locked onto a target. The target is always the
 * exact screen center (plus screen shake).
 */
export class IsoCamera {
  readonly camera: THREE.OrthographicCamera;
  /** Visible world height in units (set by resize() from the aspect ratio). */
  viewHeight = 13;
  /** Visible world width in units (set by resize()). */
  viewWidth = 13 * (16 / 9);
  /** Reference view: height 13 u at 16:9 = 23.1 u wide. Wider than MAX or narrower than MIN zooms instead of cropping. */
  static readonly BASE_HEIGHT = 13;
  static readonly MIN_WIDTH = 21;
  static readonly MAX_WIDTH = 25;
  private readonly offset: THREE.Vector3;
  /** Distance from the camera to its target (fog is measured from here). */
  readonly distance = 40;
  private readonly target = new THREE.Vector3();
  private readonly right = new THREE.Vector3();
  private readonly up = new THREE.Vector3();
  /** 0..1, decays over time; shake amplitude grows with trauma². */
  private trauma = 0;
  private t = 0;
  shakeScale = 1;

  constructor() {
    this.camera = new THREE.OrthographicCamera(-1, 1, 1, -1, 0.1, 200);
    // Classic isometric: 45° yaw, ~35.26° pitch (arctan(1/sqrt(2))).
    const yaw = Math.PI / 4;
    const pitch = Math.atan(1 / Math.SQRT2);
    const d = this.distance;
    this.offset = new THREE.Vector3(
      Math.sin(yaw) * Math.cos(pitch) * d,
      Math.sin(pitch) * d,
      Math.cos(yaw) * Math.cos(pitch) * d,
    );
  }

  resize(width: number, height: number): void {
    const aspect = width / Math.max(1, height);
    // Normal screens: fixed visible height (13 u). Very long screens (20:9+) would
    // show too much to the sides -> zoom in a bit; short/square ones (4:3) would
    // crop top and bottom or the sides -> zoom out. The target is always the exact centre.
    const width0 = IsoCamera.BASE_HEIGHT * aspect;
    const vw = Math.min(IsoCamera.MAX_WIDTH, Math.max(IsoCamera.MIN_WIDTH, width0));
    const vh = vw / aspect;
    this.viewWidth = vw;
    this.viewHeight = vh;
    this.camera.left = -vw / 2;
    this.camera.right = vw / 2;
    this.camera.top = vh / 2;
    this.camera.bottom = -vh / 2;
    this.camera.updateProjectionMatrix();
  }

  shake(amount: number): void {
    this.trauma = Math.min(1, this.trauma + amount * this.shakeScale);
  }

  follow(x: number, y: number, z: number, dt = 0): void {
    this.target.set(x, y, z);
    this.camera.position.copy(this.target).add(this.offset);
    this.camera.lookAt(this.target);
    if (this.trauma > 0) {
      this.t += dt;
      this.trauma = Math.max(0, this.trauma - dt * 2.2);
      const s = this.trauma * this.trauma * 0.6;
      this.right.setFromMatrixColumn(this.camera.matrix, 0);
      this.up.setFromMatrixColumn(this.camera.matrix, 1);
      const ox = Math.sin(this.t * 61) * s;
      const oy = Math.sin(this.t * 47 + 1.3) * s;
      this.camera.position.addScaledVector(this.right, ox).addScaledVector(this.up, oy);
    }
    this.camera.updateMatrixWorld();
  }
}
