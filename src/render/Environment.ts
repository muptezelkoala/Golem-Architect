import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { models } from '../assets/ModelLibrary';
import themesJson from '../data/themes.json';
import { ARENA_HALF_SIZE } from '../sim/constants';
import { Rng } from '../sim/rng';
import { withCloudShadows, type SkyColors } from './atmosphere';

export interface ThemeDef {
  background: string;
  sky: SkyColors;
  /** Tone mapping exposure. */
  exposure: number;
  /** Cloud shadow strength 0..1. */
  clouds: number;
  fog: { color: string; near: number; far: number };
  hemi: { sky: string; ground: string; intensity: number };
  sun: { color: string; intensity: number; dir: [number, number, number] };
  ground: { style: 'meadow'; base: string; alt: string; detail: string; dark: string };
  border: 'none';
  decor: {
    id: string;
    count: number;
    zone: keyof typeof ZONES;
    scale: [number, number];
    glow?: { color: string; size: number; y: number };
  }[];
}

export const THEMES = themesJson as unknown as Record<string, ThemeDef>;

/** Placement rings (Chebyshev distance from the arena center). "outside" is scenery beyond the walkable area. */
const ZONES = { any: [5, 37], mid: [7, 26], outer: [16, 36], edge: [33, 39], outside: [41, 58] } as const;

function groundTexture(g: ThemeDef['ground'], seed: number): THREE.CanvasTexture {
  const S = 512;
  const c = document.createElement('canvas');
  c.width = c.height = S;
  const x = c.getContext('2d')!;
  const rng = new Rng(seed);
  x.fillStyle = g.base;
  x.fillRect(0, 0, S, S);

  /** Draw something at (px, py) and at its wrapped copies so the texture tiles. */
  const wrap = (px: number, py: number, r: number, draw: (x: number, y: number) => void) => {
    for (const ox of [-S, 0, S])
      for (const oy of [-S, 0, S]) {
        const qx = px + ox;
        const qy = py + oy;
        if (qx < -r || qy < -r || qx > S + r || qy > S + r) continue;
        draw(qx, qy);
      }
  };
  const blot = (color: string, n: number, rMin: number, rMax: number, alpha: number) => {
    x.globalAlpha = alpha;
    x.fillStyle = color;
    for (let i = 0; i < n; i++) {
      const r = rng.range(rMin, rMax);
      const sy = rng.range(0.5, 1);
      const rot = rng.range(0, 3);
      wrap(rng.range(0, S), rng.range(0, S), r, (qx, qy) => {
        x.beginPath();
        x.ellipse(qx, qy, r, r * sy, rot, 0, Math.PI * 2);
        x.fill();
      });
    }
    x.globalAlpha = 1;
  };

  // Soft light/dark patches of lush grass.
  blot(g.alt, 45, 25, 70, 0.4);
  blot(g.dark, 30, 15, 45, 0.25);
  // Grass blades: short bright strokes.
  x.lineWidth = 2;
  x.lineCap = 'round';
  for (let i = 0; i < 900; i++) {
    const light = rng.next() < 0.55;
    x.strokeStyle = light ? g.detail : g.dark;
    x.globalAlpha = rng.range(0.35, 0.8);
    const lx = rng.range(-4, 4);
    const ly = rng.range(5, 11);
    wrap(rng.range(0, S), rng.range(0, S), 12, (qx, qy) => {
      x.beginPath();
      x.moveTo(qx, qy);
      x.lineTo(qx + lx, qy - ly);
      x.stroke();
    });
  }
  // Tiny flower specks.
  const petals = ['#ffffff', '#fff2a8', '#ffd23a', '#ff9cc2', '#c7a6ff'];
  for (let i = 0; i < 140; i++) {
    x.globalAlpha = 0.9;
    x.fillStyle = petals[Math.floor(rng.next() * petals.length)];
    const r = rng.range(1.5, 2.8);
    wrap(rng.range(0, S), rng.range(0, S), 4, (qx, qy) => {
      x.beginPath();
      x.arc(qx, qy, r, 0, Math.PI * 2);
      x.fill();
    });
  }
  x.globalAlpha = 1;
  const tex = new THREE.CanvasTexture(c);
  tex.wrapS = tex.wrapT = THREE.RepeatWrapping;
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = 4;
  return tex;
}

const GLOW_VERT = /* glsl */ `
  attribute float aSize;
  attribute vec3 aColor;
  attribute float aPhase;
  uniform float uScale;
  uniform float uTime;
  varying vec3 vColor;
  void main() {
    vColor = aColor;
    float flicker = 0.85 + 0.1 * sin(uTime * 9.0 + aPhase) + 0.05 * sin(uTime * 23.0 + aPhase * 3.0);
    gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
    gl_PointSize = aSize * uScale * flicker;
  }
`;
const GLOW_FRAG = /* glsl */ `
  varying vec3 vColor;
  void main() {
    float r = length(gl_PointCoord - 0.5) * 2.0;
    if (r > 1.0) discard;
    float a = pow(1.0 - r, 2.2);
    gl_FragColor = vec4(vColor * a, a);
  }
`;

/**
 * Stage scenery built from a theme (themes.json): textured ground with large
 * scale color variation, instanced CC0 decor (1 draw call per model type) and
 * flickering light glows (1 draw call total).
 */
export class Environment {
  readonly group = new THREE.Group();
  readonly glowUniforms = { uScale: { value: 1 }, uTime: { value: 0 } };
  readonly theme: ThemeDef;

  constructor(themeId: string, density: number, seed = 1337) {
    this.theme = THEMES[themeId] ?? THEMES.meadow;
    this.buildGround(seed);
    this.buildDecor(density, seed);
  }

  private buildGround(seed: number): void {
    const size = ARENA_HALF_SIZE * 2 + 50; // walkable arena + scenery margin
    const tex = groundTexture(this.theme.ground, seed);
    tex.repeat.set(size / 8, size / 8);
    const geo = new THREE.PlaneGeometry(size, size, 48, 48);
    geo.rotateX(-Math.PI / 2);
    // Macro variation via vertex colors hides texture tiling.
    const pos = geo.getAttribute('position');
    const colors = new Float32Array(pos.count * 3);
    const rng = new Rng(seed + 9);
    const spots = Array.from({ length: 40 }, () => [rng.range(-size / 2, size / 2), rng.range(-size / 2, size / 2), rng.range(5, 14), rng.range(-0.12, 0.1)]);
    for (let i = 0; i < pos.count; i++) {
      const px = pos.getX(i);
      const pz = pos.getZ(i);
      let v = 1;
      for (const [sx, sz, r, k] of spots) {
        const d = Math.hypot(px - sx, pz - sz);
        if (d < r) v += k * (1 - d / r);
      }
      colors.set([v, v, v], i * 3);
    }
    geo.setAttribute('color', new THREE.BufferAttribute(colors, 3));
    const ground = new THREE.Mesh(geo, withCloudShadows(new THREE.MeshLambertMaterial({ map: tex, vertexColors: true }), 'ground'));
    ground.receiveShadow = true;
    ground.name = 'ground';
    this.group.add(ground);
  }

  private buildDecor(density: number, seed: number): void {
    const rng = new Rng(seed);
    const m = new THREE.Matrix4();
    const q = new THREE.Quaternion();
    const s = new THREE.Vector3();
    const p = new THREE.Vector3();
    const up = new THREE.Vector3(0, 1, 0);
    const glows: { x: number; y: number; z: number; c: THREE.Color; size: number }[] = [];

    // Static batching: every placed model is baked into the geometry of the
    // 20x20 cell it stands in. One draw call per visible cell, and cells off
    // screen are frustum-culled as a whole.
    const CELL = 20;
    const cells = new Map<string, { geos: THREE.BufferGeometry[]; material: THREE.Material }>();
    const place = (id: string, positions: { x: number; z: number; rot: number; scale: number }[], glow?: ThemeDef['decor'][0]['glow']) => {
      const model = models.getDecor(id);
      if (!model || !positions.length) return;
      for (const t of positions) {
        q.setFromAxisAngle(up, t.rot);
        s.setScalar(t.scale);
        p.set(t.x, 0, t.z);
        m.compose(p, q, s);
        const key = `${Math.floor(t.x / CELL)},${Math.floor(t.z / CELL)},${model.material.uuid}`;
        let cell = cells.get(key);
        if (!cell) cells.set(key, (cell = { geos: [], material: model.material }));
        cell.geos.push(model.geometry.clone().applyMatrix4(m));
        if (glow) glows.push({ x: t.x, y: glow.y * t.scale, z: t.z, c: new THREE.Color(glow.color), size: glow.size * t.scale });
      }
    };

    for (const d of this.theme.decor) {
      const n = Math.max(1, Math.round(d.count * density));
      const [r0, r1] = ZONES[d.zone];
      const list = [];
      for (let i = 0; i < n; i++) {
        // Uniform in a square ring (arena is square).
        let x = 0;
        let z = 0;
        let ok = false;
        for (let tries = 0; tries < 30 && !ok; tries++) {
          x = rng.range(-r1, r1);
          z = rng.range(-r1, r1);
          const cheb = Math.max(Math.abs(x), Math.abs(z));
          ok = cheb >= r0 && cheb <= r1;
        }
        if (ok) list.push({ x, z, rot: rng.range(0, Math.PI * 2), scale: rng.range(d.scale[0], d.scale[1]) });
      }
      place(d.id, list, d.glow);
    }

    // Arena border: dense forest ring from the theme's "edge" / "outside" decor.

    for (const cell of cells.values()) {
      const geo = mergeGeometries(cell.geos);
      for (const g of cell.geos) g.dispose();
      if (!geo) continue;
      geo.computeBoundingSphere();
      const mesh = new THREE.Mesh(geo, cell.material);
      mesh.castShadow = true;
      mesh.receiveShadow = true;
      mesh.name = 'decor-cell';
      this.group.add(mesh);
    }

    if (glows.length) {
      const g = new THREE.BufferGeometry();
      g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(glows.flatMap((l) => [l.x, l.y, l.z])), 3));
      g.setAttribute('aColor', new THREE.BufferAttribute(new Float32Array(glows.flatMap((l) => [l.c.r, l.c.g, l.c.b])), 3));
      g.setAttribute('aSize', new THREE.BufferAttribute(new Float32Array(glows.map((l) => l.size)), 1));
      g.setAttribute('aPhase', new THREE.BufferAttribute(new Float32Array(glows.map(() => rng.range(0, 6.28))), 1));
      const pts = new THREE.Points(
        g,
        new THREE.ShaderMaterial({
          vertexShader: GLOW_VERT,
          fragmentShader: GLOW_FRAG,
          uniforms: this.glowUniforms,
          transparent: true,
          depthWrite: false,
          blending: THREE.AdditiveBlending,
        }),
      );
      pts.frustumCulled = false;
      pts.renderOrder = 4;
      this.group.add(pts);
    }
  }

  update(dt: number): void {
    this.glowUniforms.uTime.value += dt;
  }

  dispose(): void {
    this.group.traverse((o) => {
      const mesh = o as THREE.Mesh;
      if (mesh.name === 'decor-cell') mesh.geometry.dispose();
      if (mesh.name === 'ground') {
        mesh.geometry.dispose();
        const mat = mesh.material as THREE.MeshLambertMaterial;
        mat.map?.dispose();
        mat.dispose();
      }
    });
  }
}
