import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { models } from '../../assets/ModelLibrary';
import { withCloudShadows } from '../atmosphere';
import { rock, spike } from '../golem/rock';

/**
 * Temporary, code-generated low-poly nature props for the test meadow.
 * They register into the same decor registry as GLB models, so step 1c can
 * replace them with CC0 asset packs by only changing themes.json ids.
 */

const C = (hex: number) => new THREE.Color(hex);

function trunk(seed: number, h: number, r: number): THREE.BufferGeometry {
  const g = new THREE.CylinderGeometry(r * 0.7, r, h, 6, 1).toNonIndexed();
  g.translate(0, h / 2, 0);
  const pos = g.getAttribute('position');
  const colors = new Float32Array(pos.count * 3);
  const base = C(0x8a5a36);
  for (let i = 0; i < pos.count; i += 3) {
    const k = 0.85 + ((i * 7 + seed) % 5) * 0.05;
    for (let j = 0; j < 3; j++) colors.set([base.r * k, base.g * k, base.b * k], (i + j) * 3);
  }
  g.setAttribute('color', new THREE.BufferAttribute(colors, 3));
  g.deleteAttribute('uv');
  g.computeVertexNormals();
  return g;
}

function roundTree(seed: number): THREE.BufferGeometry {
  const greens = [0x5fb548, 0x6cc24a, 0x4fa63e];
  return mergeGeometries([
    trunk(seed, 1.5, 0.22),
    rock(seed, { size: [1.9, 1.5, 1.9], at: [0, 2.0, 0], color: C(greens[seed % 3]), rough: 0.5 }),
    rock(seed + 1, { size: [1.3, 1.1, 1.3], at: [0.45, 2.7, 0.2], color: C(greens[(seed + 1) % 3]), rough: 0.5 }),
    rock(seed + 2, { size: [1.2, 1.0, 1.2], at: [-0.4, 2.55, -0.3], color: C(greens[(seed + 2) % 3]), rough: 0.5 }),
  ])!;
}

function pineTree(seed: number): THREE.BufferGeometry {
  const g = [trunk(seed, 0.9, 0.2)];
  const col = [0x3f9a52, 0x46a85a, 0x378c4a];
  for (let i = 0; i < 3; i++) {
    g.push(spike(seed + i, { length: 1.5 - i * 0.3, radius: 0.95 - i * 0.22, at: [0, 0.7 + i * 0.7, 0], color: C(col[i]), sides: 7 }));
  }
  return mergeGeometries(g)!;
}

function bush(seed: number): THREE.BufferGeometry {
  return mergeGeometries([
    rock(seed, { size: [1.0, 0.75, 1.0], at: [0, 0.35, 0], color: C(0x5aae45), rough: 0.6, detail: 0 }),
    rock(seed + 1, { size: [0.7, 0.6, 0.7], at: [0.45, 0.3, 0.15], color: C(0x67bd4e), rough: 0.6, detail: 0 }),
    rock(seed + 2, { size: [0.6, 0.5, 0.6], at: [-0.4, 0.25, -0.1], color: C(0x4c9f3c), rough: 0.6, detail: 0 }),
  ])!;
}

function boulder(seed: number): THREE.BufferGeometry {
  return mergeGeometries([
    rock(seed, { size: [1.2, 0.8, 1.0], at: [0, 0.3, 0], color: C(0xb3aa9a), rough: 0.4 }),
    rock(seed + 3, { size: [0.5, 0.35, 0.45], at: [0.6, 0.12, 0.3], color: C(0xa59c8c), rough: 0.4, detail: 0 }),
  ])!;
}

function flowers(seed: number, petal: number): THREE.BufferGeometry {
  const parts: THREE.BufferGeometry[] = [];
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2 + seed;
    const r = 0.15 + ((seed * 13 + i * 7) % 10) * 0.03;
    const x = Math.cos(a) * r;
    const z = Math.sin(a) * r;
    parts.push(spike(seed + i, { length: 0.25, radius: 0.025, at: [x, 0, z], color: C(0x4f9a3a), sides: 3 }));
    const head = new THREE.OctahedronGeometry(0.075, 0);
    head.translate(x, 0.27, z);
    const n = head.getAttribute('position').count;
    const col = new Float32Array(n * 3);
    const pc = C(petal);
    for (let k = 0; k < n; k++) col.set([pc.r, pc.g, pc.b], k * 3);
    head.setAttribute('color', new THREE.BufferAttribute(col, 3));
    head.deleteAttribute('uv');
    parts.push(head);
  }
  return mergeGeometries(parts)!;
}

function grassTuft(seed: number): THREE.BufferGeometry {
  const parts: THREE.BufferGeometry[] = [];
  for (let i = 0; i < 4; i++) {
    const a = i * 1.7 + seed;
    parts.push(
      spike(seed + i, {
        length: 0.35 + (i % 2) * 0.12,
        radius: 0.05,
        at: [Math.cos(a) * 0.08, 0, Math.sin(a) * 0.08],
        rot: [Math.cos(a) * 0.35, 0, Math.sin(a) * 0.35],
        color: C(i % 2 ? 0x7cc957 : 0x69b84a),
        sides: 3,
      }),
    );
  }
  return mergeGeometries(parts)!;
}

let registered = false;

export function registerProceduralDecor(): void {
  if (registered) return;
  registered = true;
  const material = withCloudShadows(new THREE.MeshLambertMaterial({ vertexColors: true, flatShading: true }), 'proc-decor');
  const add = (id: string, g: THREE.BufferGeometry) => {
    g.computeBoundingBox();
    models.registerDecor(id, { geometry: g, material, height: g.boundingBox!.max.y });
  };
  add('p_tree_round', roundTree(3));
  add('p_tree_round_b', roundTree(8));
  add('p_tree_pine', pineTree(5));
  add('p_bush', bush(11));
  add('p_rock', boulder(17));
  add('p_flowers_white', flowers(1, 0xffffff));
  add('p_flowers_yellow', flowers(2, 0xffd23a));
  add('p_flowers_pink', flowers(3, 0xff86b4));
  add('p_flowers_purple', flowers(4, 0xb48cff));
  add('p_grass', grassTuft(6));
}
