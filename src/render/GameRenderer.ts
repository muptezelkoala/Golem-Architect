import * as THREE from 'three';
import { QUALITY_PROFILES, type Quality } from '../settings/Settings';
import type { EntityId } from '../sim/entity';
import type { Vec2 } from '../sim/math';
import type { World } from '../sim/World';
import { EntityViews } from './EntityViews';
import { Environment } from './Environment';
import { IsoCamera } from './IsoCamera';
import { MoveMarker } from './MoveMarker';

/**
 * Read-only view of the simulation. It never mutates game state; it only turns
 * World snapshots into pixels and answers "where on the ground did I tap?".
 */
export class GameRenderer {
  readonly renderer: THREE.WebGLRenderer;
  readonly scene = new THREE.Scene();
  readonly iso = new IsoCamera();
  readonly views: EntityViews;
  readonly marker = new MoveMarker();
  private env?: Environment;
  private sun: THREE.DirectionalLight;
  private quality: Quality = 'medium';
  private focus = new THREE.Vector3();
  private raycaster = new THREE.Raycaster();
  private ndc = new THREE.Vector2();
  private groundPlane = new THREE.Plane(new THREE.Vector3(0, 1, 0), 0);
  private hit = new THREE.Vector3();

  constructor(private readonly container: HTMLElement, quality: Quality) {
    this.renderer = new THREE.WebGLRenderer({
      antialias: false,
      powerPreference: 'high-performance',
      stencil: false,
    });
    this.renderer.outputColorSpace = THREE.SRGBColorSpace;
    this.renderer.shadowMap.type = THREE.PCFShadowMap;
    container.appendChild(this.renderer.domElement);
    this.renderer.domElement.id = 'game-canvas';

    this.scene.background = new THREE.Color(0x1a1d26);
    this.scene.fog = new THREE.Fog(0x1a1d26, 55, 95);

    this.scene.add(new THREE.HemisphereLight(0xcfd8ff, 0x3a3326, 1.6));
    this.sun = new THREE.DirectionalLight(0xfff1dd, 2.2);
    this.sun.shadow.camera.left = -18;
    this.sun.shadow.camera.right = 18;
    this.sun.shadow.camera.top = 18;
    this.sun.shadow.camera.bottom = -18;
    this.sun.shadow.camera.near = 1;
    this.sun.shadow.camera.far = 80;
    this.sun.shadow.bias = -0.0015;
    this.scene.add(this.sun, this.sun.target);

    this.views = new EntityViews(this.scene);
    this.scene.add(this.marker.mesh);

    this.setQuality(quality);
    this.resize();
  }

  setQuality(q: Quality): void {
    const first = !this.env;
    const prevDensity = this.env ? QUALITY_PROFILES[this.quality].propDensity : -1;
    this.quality = q;
    const prof = QUALITY_PROFILES[q];

    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, prof.maxPixelRatio));
    this.renderer.shadowMap.enabled = prof.shadows;
    this.sun.castShadow = prof.shadows;
    if (prof.shadows) {
      this.sun.shadow.mapSize.set(prof.shadowMapSize, prof.shadowMapSize);
      this.sun.shadow.map?.dispose();
      this.sun.shadow.map = null;
    }
    this.views.setBlobShadows(!prof.shadows);

    if (first || prevDensity !== prof.propDensity) {
      if (this.env) {
        this.scene.remove(this.env.group);
        this.env.group.traverse((o) => {
          if (o instanceof THREE.Mesh) {
            o.geometry.dispose();
            (o.material as THREE.Material).dispose();
          }
        });
      }
      this.env = new Environment(prof.propDensity);
      this.scene.add(this.env.group);
    }
    // Materials must recompile when shadow settings change.
    this.scene.traverse((o) => {
      if (o instanceof THREE.Mesh) (o.material as THREE.Material).needsUpdate = true;
    });
    this.resize();
  }

  resize(): void {
    const w = this.container.clientWidth;
    const h = this.container.clientHeight;
    this.renderer.setSize(w, h, false);
    this.iso.resize(w, h);
  }

  /** Call after each simulation tick. */
  sync(world: World): void {
    this.views.sync(world);
  }

  render(alpha: number, dt: number, focusId: EntityId | null): void {
    this.views.update(alpha, dt);
    this.marker.update(dt);
    if (focusId !== null && this.views.positionOf(focusId, alpha, this.focus)) {
      this.iso.follow(this.focus.x, 0, this.focus.z);
      // Shadow camera follows the player so shadow resolution stays focused.
      this.sun.position.set(this.focus.x + 12, 25, this.focus.z + 6);
      this.sun.target.position.copy(this.focus);
      this.sun.target.updateMatrixWorld();
    }
    this.renderer.render(this.scene, this.iso.camera);
  }

  /** Converts a screen point (client px) into a ground position. */
  screenToGround(clientX: number, clientY: number): Vec2 | null {
    const rect = this.renderer.domElement.getBoundingClientRect();
    this.ndc.set(((clientX - rect.left) / rect.width) * 2 - 1, -((clientY - rect.top) / rect.height) * 2 + 1);
    this.raycaster.setFromCamera(this.ndc, this.iso.camera);
    const p = this.raycaster.ray.intersectPlane(this.groundPlane, this.hit);
    return p ? { x: p.x, z: p.z } : null;
  }

  get drawCalls(): number {
    return this.renderer.info.render.calls;
  }
  get triangles(): number {
    return this.renderer.info.render.triangles;
  }
}
