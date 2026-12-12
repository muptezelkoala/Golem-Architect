import * as THREE from 'three';
import type { Loadout, SlotId } from '../sim/data';
import { GolemModel } from './golem/GolemModel';
import { rock } from './golem/rock';
import { models } from '../assets/ModelLibrary';
import { createSkyDome } from './atmosphere';
import { windUniforms } from './wind';

/**
 * Character preview used by the menus: the golem on a stone pedestal, slowly
 * turning, on a sunny meadow under a sky dome. Separate scene, same WebGL renderer.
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
    // Sunny meadow under an open sky.
    const sunDir = new THREE.Vector3(4, 6, 5).normalize();
    this.scene.add(createSkyDome({ top: '#8fb8dc', horizon: '#e6eff0', bottom: '#a9bf98' }, new THREE.Vector3(-0.4, 0.35, -0.85)));
    this.scene.fog = new THREE.Fog(0xe6eff0, 22, 60);
    this.scene.add(new THREE.HemisphereLight(0xcfe9ff, 0x7fa65a, 1.5));
    const key = new THREE.DirectionalLight(0xfff1d6, 2.6);
    key.position.copy(sunDir).multiplyScalar(10);
    this.scene.add(key);
    const rim = new THREE.DirectionalLight(0xbfe0ff, 0.9);
    rim.position.set(-6, 4, -5);
    this.scene.add(rim);

    const ped = new THREE.Mesh(
      rock(7, { size: [2.6, 0.45, 2.6], at: [0, -0.2, 0], color: new THREE.Color(0xb8ad98), rough: 0.25 }),
      new THREE.MeshLambertMaterial({ vertexColors: true, flatShading: true }),
    );
    this.scene.add(ped);
    const floor = new THREE.Mesh(new THREE.CircleGeometry(40, 40).rotateX(-Math.PI / 2), new THREE.MeshLambertMaterial({ color: 0xa3bd8d }));
    floor.position.y = -0.4;
    this.scene.add(floor);

    // A few props around the pedestal (same procedural decor as the meadow).
    const props: [string, number, number, number][] = [
      ['k_tree_oak', -5.5, -6, 4.6], ['k_tree_pineRoundA', 6, -8, 5.2], ['k_tree_simple', 9, -3, 4.2],
      ['k_tree_pineTallA_detailed', -10, -9, 5.6], ['k_plant_bushLarge', 2.6, -1.8, 3.4], ['k_plant_bush', -2.8, 1.2, 3.2],
      ['k_stone_largeA', 3.2, 1.5, 2.8], ['k_flower_yellowC', -1.9, 2.2, 3.6], ['k_flower_redB', 2.2, 2.4, 3.6],
      ['k_flower_purpleC', -2.6, -1.2, 3.6], ['k_grass', 1.8, 0.6, 3.6], ['k_grass', -1.6, 0.4, 3.4],
      ['k_mushroom_tanGroup', -3.4, -2.4, 3.2],
    ];
    for (const [id, x, z, sc] of props) {
      const d = models.getDecor(id);
      if (!d) continue;
      const m = new THREE.Mesh(d.geometry, d.material);
      m.position.set(x, -0.4, z);
      m.scale.setScalar(sc);
      m.rotation.y = x * 1.7;
      this.scene.add(m);
    }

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
    windUniforms.uWindTime.value += dt;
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
