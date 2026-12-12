import * as THREE from 'three';
import type { Bridge } from '../world/terrain';

// Procedural wooden bridge (planks, stringers, posts, rails): one merged mesh,
// drawn with the shared decor material (vertex colors, no extra assets).
const PLANK = ['#cfae80', '#c7a574', '#d4b58a', '#c2a070'].map((c) => new THREE.Color(c));
const BEAM = new THREE.Color('#a98763');
const POST = new THREE.Color('#b8946b');
const RAIL = new THREE.Color('#c4a277');

const FACES: [number[], number[]][] = [
  [[1, 0, 0], [1, 1, 1, 1, -1, 1, 1, -1, -1, 1, 1, -1]],
  [[-1, 0, 0], [-1, 1, -1, -1, -1, -1, -1, -1, 1, -1, 1, 1]],
  [[0, 1, 0], [-1, 1, -1, -1, 1, 1, 1, 1, 1, 1, 1, -1]],
  [[0, -1, 0], [-1, -1, 1, -1, -1, -1, 1, -1, -1, 1, -1, 1]],
  [[0, 0, 1], [-1, 1, 1, -1, -1, 1, 1, -1, 1, 1, 1, 1]],
  [[0, 0, -1], [1, 1, -1, 1, -1, -1, -1, -1, -1, -1, 1, -1]],
];

export function createBridgeMesh(b: Bridge, material: THREE.Material): THREE.Mesh {
  const P: number[] = [];
  const N: number[] = [];
  const C: number[] = [];
  const ux = b.dx, uz = b.dz; // along
  const vx = -b.dz, vz = b.dx; // across
  const box = (along: number, across: number, y: number, lenA: number, lenV: number, lenY: number, c: THREE.Color) => {
    const cx = b.x + ux * along + vx * across;
    const cz = b.z + uz * along + vz * across;
    for (const [n, q] of FACES) {
      const tri = [0, 1, 2, 0, 2, 3];
      for (const t of tri) {
        const lx = q[t * 3] * lenA / 2, ly = q[t * 3 + 1] * lenY / 2, lz = q[t * 3 + 2] * lenV / 2;
        // local (x = along, z = across) -> world
        P.push(cx + ux * lx + vx * lz, y + ly, cz + uz * lx + vz * lz);
        N.push(ux * n[0] + vx * n[2], n[1], uz * n[0] + vz * n[2]);
        C.push(c.r, c.g, c.b);
      }
    }
  };
  const L = b.halfLen, W = b.halfWid, Y = b.deckY;
  // deck planks
  const count = Math.ceil((L * 2) / 0.6);
  const pl = (L * 2) / count;
  for (let i = 0; i < count; i++) box(-L + pl * (i + 0.5), 0, Y - 0.07 + ((i * 7) % 3) * 0.008, pl * 0.9, W * 2 + 0.5, 0.14, PLANK[i % PLANK.length]);
  // stringers under the deck
  for (const s of [-1, 1]) box(0, s * (W - 0.35), Y - 0.3, L * 2 + 0.5, 0.24, 0.24, BEAM);
  // posts + rails
  const rows = Math.max(2, Math.round(L));
  for (const s of [-1, 1]) {
    for (let i = 0; i <= rows; i++) box(-L + (L * 2 * i) / rows, s * (W + 0.12), Y + 0.38, 0.2, 0.2, 0.95, POST);
    box(0, s * (W + 0.12), Y + 0.72, L * 2 + 0.2, 0.1, 0.12, RAIL);
    box(0, s * (W + 0.12), Y + 0.42, L * 2 + 0.2, 0.08, 0.1, RAIL);
  }
  // piles down into the river bed
  for (const s of [-1, 1])
    for (const a of [-L * 0.62, 0, L * 0.62]) box(a, s * (W - 0.35), Y - 0.85, 0.28, 0.28, 1.4, BEAM);
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3));
  g.setAttribute('normal', new THREE.Float32BufferAttribute(N, 3));
  g.setAttribute('color', new THREE.Float32BufferAttribute(C, 3));
  g.setAttribute('aWind', new THREE.Float32BufferAttribute(new Float32Array(P.length / 3), 1));
  g.computeBoundingSphere();
  const m = new THREE.Mesh(g, material);
  m.name = 'bridge';
  m.castShadow = true;
  m.receiveShadow = true;
  return m;
}
