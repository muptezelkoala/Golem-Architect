import * as THREE from 'three';
import type { Loadout, SlotId } from '../sim/data';
import { GolemModel } from './golem/GolemModel';
import { rock } from './golem/rock';

/**
 * Character preview used by the menus: the golem on a stone pedestal, slowly
 * turning, with dramatic lighting. Separate scene, same WebGL renderer.
 */
export class Showroom {
  readonly scene = new THREE.Scene();
  readonly camera = new THREE.PerspectiveCamera(30, 1, 0.1, 100);
  private golem: GolemModel;
  private turn = 0.6;
  private idleT = 0;
  /** Where on screen the golem stands (0 = left edge, 1 = right edge). */
  screenX = 0.7;
  /** Manual rotation from dragging; auto-rotation pauses briefly after. */
  private dragHold = 0;

  constructor(loadout: Loadout) {
    this.scene.background = new THREE.Color(0x0d0e13);
    this.scene.fog = new THREE.Fog(0x0d0e13, 14, 30);
    this.scene.add(new THREE.HemisphereLight(0x8a9cc8, 0x2a2018, 0.9));
    const key = new THREE.DirectionalLight(0xffd7a8, 2.6);
    key.position.set(4, 7, 6);
    this.scene.add(key);
    const rim = new THREE.DirectionalLight(0x6a8cff, 2.2);
    rim.position.set(-6, 4, -5);
    this.scene.add(rim);

    const ped = new THREE.Mesh(
      rock(7, { size: [2.6, 0.45, 2.6], at: [0, -0.2, 0], color: new THREE.Color(0x4a4650), rough: 0.25 }),
      new THREE.MeshLambertMaterial({ vertexColors: true, flatShading: true }),
    );
    this.scene.add(ped);
    const floor = new THREE.Mesh(new THREE.CircleGeometry(9, 32).rotateX(-Math.PI / 2), new THREE.MeshLambertMaterial({ color: 0x17161c }));
    floor.position.y = -0.4;
    this.scene.add(floor);

    this.golem = new GolemModel(loadout);
    this.scene.add(this.golem.root);
  }

  setLimb(slot: SlotId, id: string): void {
    this.golem.setLimb(slot, id);
    this.golem.flash();
  }

  setLoadout(l: Loadout): void {
    for (const [slot, id] of Object.entries(l)) this.golem.setLimb(slot as SlotId, id);
  }

  rotateBy(rad: number): void {
    this.turn += rad;
    this.dragHold = 2;
  }

  resize(w: number, h: number): void {
    this.camera.aspect = w / Math.max(1, h);
    // Shift the view so the golem lands at screenX instead of the center.
    const fullW = w;
    const offset = (0.5 - this.screenX) * fullW;
    this.camera.setViewOffset(w, h, offset, 0, w, h);
    this.camera.updateProjectionMatrix();
    const dist = h > w ? 16 : 13;
    this.camera.position.set(0, 3.4, dist);
    this.camera.lookAt(0, 1.2, 0);
  }

  update(dt: number): void {
    this.idleT += dt;
    if (this.dragHold > 0) this.dragHold -= dt;
    else this.turn += dt * 0.35;
    this.golem.root.rotation.y = this.turn;
    // Show off a swing every few seconds.
    if (this.idleT > 5) {
      this.idleT = 0;
      this.golem.playAttack();
    }
    this.golem.update(dt, { moving: false, dashing: false });
  }
}
