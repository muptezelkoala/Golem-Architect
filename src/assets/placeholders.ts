import * as THREE from 'three';
import { assets } from './AssetRegistry';

/**
 * Placeholder visuals built from primitives. Geometries & materials are shared
 * across all instances (cheap memory, GPU-friendly).
 *
 * The golem is split into the 6 limb slots by object name so the limb system can
 * later swap each part independently: head, chest, arm_l, arm_r, leg_l, leg_r.
 */
export const GOLEM_PARTS = ['head', 'chest', 'arm_l', 'arm_r', 'leg_l', 'leg_r'] as const;
export type GolemPart = (typeof GOLEM_PARTS)[number];

const geo = {
  head: new THREE.BoxGeometry(0.55, 0.45, 0.5),
  chest: new THREE.BoxGeometry(0.95, 0.8, 0.6),
  arm: new THREE.BoxGeometry(0.28, 0.85, 0.3),
  leg: new THREE.BoxGeometry(0.32, 0.7, 0.34),
  eye: new THREE.BoxGeometry(0.34, 0.08, 0.04),
  core: new THREE.OctahedronGeometry(0.14, 0),
};
// Pivot arms/legs at the top so they can swing.
geo.arm.translate(0, -0.4, 0);
geo.leg.translate(0, -0.35, 0);

const mat = {
  stone: new THREE.MeshLambertMaterial({ color: 0x8a8f99, flatShading: true }),
  stoneDark: new THREE.MeshLambertMaterial({ color: 0x6b707a, flatShading: true }),
  glow: new THREE.MeshBasicMaterial({ color: 0x5ee6ff }),
};

function part(name: GolemPart, g: THREE.BufferGeometry, m: THREE.Material, x: number, y: number, z = 0) {
  const mesh = new THREE.Mesh(g, m);
  mesh.name = name;
  mesh.position.set(x, y, z);
  mesh.castShadow = true;
  return mesh;
}

function createGolem(): THREE.Object3D {
  const root = new THREE.Group();
  const body = new THREE.Group();
  body.name = 'body';
  root.add(body);

  body.add(part('leg_l', geo.leg, mat.stoneDark, -0.22, 0.72));
  body.add(part('leg_r', geo.leg, mat.stoneDark, 0.22, 0.72));
  body.add(part('chest', geo.chest, mat.stone, 0, 1.12));
  body.add(part('arm_l', geo.arm, mat.stoneDark, -0.64, 1.45));
  body.add(part('arm_r', geo.arm, mat.stoneDark, 0.64, 1.45));
  const head = part('head', geo.head, mat.stone, 0, 1.78);
  body.add(head);

  // Facing indicators: glowing visor + golem core on the chest (front = +Z).
  const eye = new THREE.Mesh(geo.eye, mat.glow);
  eye.position.set(0, 0.04, 0.26);
  head.add(eye);
  const core = new THREE.Mesh(geo.core, mat.glow);
  core.position.set(0, 1.18, 0.31);
  body.add(core);
  return root;
}

export function registerPlaceholderAssets(): void {
  assets.register('golem.base', createGolem);
}
