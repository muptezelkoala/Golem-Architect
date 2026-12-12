import * as THREE from 'three';

/** Deterministic hash -> [0,1). Same input always gives the same rock. */
function hash(x: number, y: number, z: number, seed: number): number {
  let h = Math.imul(Math.round(x * 1000) ^ 0x27d4eb2d, 0x165667b1);
  h = Math.imul(h ^ Math.round(y * 1000), 0x85ebca6b);
  h = Math.imul(h ^ Math.round(z * 1000), 0xc2b2ae35);
  h = Math.imul(h ^ (seed * 2654435761), 0x27d4eb2f);
  h ^= h >>> 15;
  return (h >>> 0) / 4294967296;
}

export interface RockOptions {
  /** Size (full extents) along x / y / z. */
  size: [number, number, number];
  /** Center offset. */
  at?: [number, number, number];
  /** Rotation (radians) applied before offset. */
  rot?: [number, number, number];
  /** 0..1 how chunky/irregular the surface is. */
  rough?: number;
  /** >0 narrows the top, <0 narrows the bottom. */
  taper?: number;
  /** Icosahedron subdivision: 0 = very low poly (20 tris), 1 = 80 tris. */
  detail?: 0 | 1;
  /** Base RGB color, baked into vertex colors with per-face variation. */
  color: THREE.Color;
}

/**
 * A stylized low-poly stone chunk: a jittered icosahedron pushed toward a box
 * shape, flat shaded, with per-face color variation baked into vertex colors.
 */
export function rock(seed: number, o: RockOptions): THREE.BufferGeometry {
  const g = new THREE.IcosahedronGeometry(1, o.detail ?? 1); // non-indexed
  const pos = g.getAttribute('position') as THREE.BufferAttribute;
  const rough = o.rough ?? 0.35;
  const [sx, sy, sz] = o.size;
  const taper = o.taper ?? 0;
  const v = new THREE.Vector3();
  for (let i = 0; i < pos.count; i++) {
    v.fromBufferAttribute(pos, i);
    // Shared corners must move identically -> hash the original position.
    const n = hash(v.x, v.y, v.z, seed) * 2 - 1;
    // Push toward a cube for a chiselled, blocky silhouette.
    const k = 0.55;
    v.set(
      Math.sign(v.x) * Math.pow(Math.abs(v.x), k),
      Math.sign(v.y) * Math.pow(Math.abs(v.y), k),
      Math.sign(v.z) * Math.pow(Math.abs(v.z), k),
    );
    v.multiplyScalar(1 + n * rough * 0.35);
    const t = 1 - taper * v.y * 0.5;
    v.set(v.x * t * sx * 0.5, v.y * sy * 0.5, v.z * t * sz * 0.5);
    pos.setXYZ(i, v.x, v.y, v.z);
  }
  if (o.rot) g.applyMatrix4(new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(...o.rot)));
  if (o.at) g.translate(...o.at);

  // Per-face shade variation + slightly darker undersides (fake AO).
  const colors = new Float32Array(pos.count * 3);
  const c = new THREE.Color();
  for (let f = 0; f < pos.count; f += 3) {
    const cy = (pos.getY(f) + pos.getY(f + 1) + pos.getY(f + 2)) / 3 - (o.at?.[1] ?? 0);
    const shade = 0.82 + hash(f, seed, 3, seed) * 0.3 + Math.max(-0.12, Math.min(0.08, cy * 0.25));
    c.copy(o.color).multiplyScalar(shade);
    for (let j = 0; j < 3; j++) colors.set([c.r, c.g, c.b], (f + j) * 3);
  }
  g.setAttribute('color', new THREE.BufferAttribute(colors, 3));
  g.deleteAttribute('uv');
  g.computeVertexNormals();
  return g;
}

/** A low-poly spike (horns, claws, crown points). */
export function spike(
  seed: number,
  o: { length: number; radius: number; at: [number, number, number]; rot?: [number, number, number]; color: THREE.Color; sides?: number },
): THREE.BufferGeometry {
  const g = new THREE.ConeGeometry(o.radius, o.length, o.sides ?? 5, 1).toNonIndexed();
  g.translate(0, o.length / 2, 0);
  if (o.rot) g.applyMatrix4(new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(...o.rot)));
  g.translate(...o.at);
  const pos = g.getAttribute('position');
  const colors = new Float32Array(pos.count * 3);
  const c = new THREE.Color();
  for (let f = 0; f < pos.count; f += 3) {
    c.copy(o.color).multiplyScalar(0.85 + hash(f, seed, 7, seed) * 0.25);
    for (let j = 0; j < 3; j++) colors.set([c.r, c.g, c.b], (f + j) * 3);
  }
  g.setAttribute('color', new THREE.BufferAttribute(colors, 3));
  g.deleteAttribute('uv');
  g.computeVertexNormals();
  return g;
}

/** Thin band/ring (gold trims). */
export function ring(o: { radius: number; tube: number; at: [number, number, number]; rot?: [number, number, number]; color: THREE.Color }): THREE.BufferGeometry {
  const g = new THREE.TorusGeometry(o.radius, o.tube, 3, 10).toNonIndexed();
  g.rotateX(Math.PI / 2);
  if (o.rot) g.applyMatrix4(new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(...o.rot)));
  g.translate(...o.at);
  const pos = g.getAttribute('position');
  const colors = new Float32Array(pos.count * 3);
  for (let i = 0; i < pos.count; i++) colors.set([o.color.r, o.color.g, o.color.b], i * 3);
  g.setAttribute('color', new THREE.BufferAttribute(colors, 3));
  g.deleteAttribute('uv');
  g.computeVertexNormals();
  return g;
}
