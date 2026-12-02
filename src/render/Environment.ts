import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { models } from '../assets/ModelLibrary';
import themesJson from '../data/themes.json';
import { ARENA_HALF_SIZE } from '../sim/constants';
import { Rng } from '../sim/rng';

export interface ThemeDef {
  background: string;
  fog: { color: string; near: number; far: number };
  hemi: { sky: string; ground: string; intensity: number };
  sun: { color: string; intensity: number; dir: [number, number, number] };
  ground: { style: 'dirt' | 'tiles'; base: string; alt: string; detail: string; dark: string };
  border: 'fence' | 'wall';
  decor: {
    id: string;
    count: number;
    zone: 'any' | 'mid' | 'outer' | 'edge';
    scale: [number, number];
    glow?: { color: string; size: number; y: number };
  }[];
}

export const THEMES = themesJson as unknown as Record<string, ThemeDef>;

const ZONES = { any: [5, 37], mid: [7, 26], outer: [16, 36], edge: [33, 38.5] } as const;

function groundTexture(g: ThemeDef['ground'], seed: number): THREE.CanvasTexture {
  const S = 512;
  const c = document.createElement('canvas');
  c.width = c.height = S;
  const x = c.getContext('2d')!;
  const rng = new Rng(seed);
  x.fillStyle = g.base;
  x.fillRect(0, 0, S, S);

  // Blotches (wrap-around so the texture tiles seamlessly).
  const blot = (color: string, n: number, rMin: number, rMax: number, alpha: number) => {
    x.globalAlpha = alpha;
    x.fillStyle = color;
    for (let i = 0; i < n; i++) {
      const px = rng.range(0, S);
      const py = rng.range(0, S);
      const r = rng.range(rMin, rMax);
      for (const ox of [-S, 0, S])
        for (const oy of [-S, 0, S]) {
          x.beginPath();
          x.ellipse(px + ox, py + oy, r, r * rng.range(0.5, 1), rng.range(0, 3), 0, Math.PI * 2);
          x.fill();
        }
    }
    x.globalAlpha = 1;
  };

  if (g.style === 'dirt') {
    blot(g.alt, 40, 20, 60, 0.35);
    blot(g.dark, 30, 10, 40, 0.3);
    // Grass tufts.
    x.strokeStyle = g.detail;
    x.lineWidth = 2;
    for (let i = 0; i < 260; i++) {
      const px = rng.range(0, S);
      const py = rng.range(0, S);
      x.globalAlpha = rng.range(0.4, 0.9);
      for (let k = 0; k < 3; k++) {
        x.beginPath();
        x.moveTo(px, py);
        x.lineTo(px + rng.range(-5, 5), py - rng.range(4, 10));
        x.stroke();
      }
    }
    // Pebbles.
    for (let i = 0; i < 160; i++) {
      const v = Math.floor(rng.range(70, 110));
      x.globalAlpha = 0.6;
      x.fillStyle = `rgb(${v},${v - 4},${v - 10})`;
      x.fillRect(rng.range(0, S), rng.range(0, S), rng.range(2, 5), rng.range(2, 4));
    }
    x.globalAlpha = 1;
  } else {
    const n = 4;
    const t = S / n;
    for (let i = 0; i < n; i++)
      for (let j = 0; j < n; j++) {
        const v = rng.range(-14, 14);
        x.fillStyle = g.alt;
        x.globalAlpha = 0.5;
        x.fillRect(i * t, j * t, t, t);
        x.globalAlpha = 1;
        x.fillStyle = `rgba(${v > 0 ? 255 : 0},${v > 0 ? 240 : 0},${v > 0 ? 220 : 0},${Math.abs(v) / 200})`;
        x.fillRect(i * t + 3, j * t + 3, t - 6, t - 6);
        // Bevel highlight / shadow.
        x.fillStyle = 'rgba(255,255,255,0.05)';
        x.fillRect(i * t + 3, j * t + 3, t - 6, 4);
        x.fillStyle = 'rgba(0,0,0,0.18)';
        x.fillRect(i * t + 3, j * t + t - 7, t - 6, 4);
        // Cracks.
        if (rng.next() < 0.45) {
          x.strokeStyle = g.dark;
          x.lineWidth = 1.5;
          x.beginPath();
          let cx = i * t + rng.range(10, t - 10);
          let cy = j * t + rng.range(10, t - 10);
          x.moveTo(cx, cy);
          for (let k = 0; k < 5; k++) {
            cx += rng.range(-18, 18);
            cy += rng.range(-18, 18);
            x.lineTo(cx, cy);
          }
          x.stroke();
        }
      }
    // Mortar.
    x.strokeStyle = g.dark;
    x.lineWidth = 5;
    for (let i = 0; i <= n; i++) {
      x.beginPath();
      x.moveTo(i * t, 0);
      x.lineTo(i * t, S);
      x.moveTo(0, i * t);
      x.lineTo(S, i * t);
      x.stroke();
    }
    blot(g.detail, 25, 8, 30, 0.25);
  }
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
    this.theme = THEMES[themeId] ?? THEMES.graveyard;
    this.buildGround(seed);
    this.buildDecor(density, seed);
  }

  private buildGround(seed: number): void {
    const size = ARENA_HALF_SIZE * 2 + 50;
    const tex = groundTexture(this.theme.ground, seed);
    tex.repeat.set(size / 8, size / 8);
    const geo = new THREE.PlaneGeometry(size, size, 48, 48);
    geo.rotateX(-Math.PI / 2);
    // Macro variation via vertex colors hides texture tiling.
    const pos = geo.getAttribute('position');
    const colors = new Float32Array(pos.count * 3);
    const rng = new Rng(seed + 9);
    const spots = Array.from({ length: 40 }, () => [rng.range(-size / 2, size / 2), rng.range(-size / 2, size / 2), rng.range(4, 12), rng.range(-0.25, 0.15)]);
    for (let i = 0; i < pos.count; i++) {
      const px = pos.getX(i);
      const pz = pos.getZ(i);
      let v = 1;
      for (const [sx, sz, r, k] of spots) {
        const d = Math.hypot(px - sx, pz - sz);
        if (d < r) v += k * (1 - d / r);
      }
      // Darken outside the arena so the play area reads clearly.
      const out = Math.max(Math.abs(px), Math.abs(pz)) - ARENA_HALF_SIZE;
      if (out > 0) v *= Math.max(0.35, 1 - out / 12);
      colors.set([v, v, v], i * 3);
    }
    geo.setAttribute('color', new THREE.BufferAttribute(colors, 3));
    const ground = new THREE.Mesh(geo, new THREE.MeshLambertMaterial({ map: tex, vertexColors: true }));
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

    // Arena border: a continuous line of fence / wall pieces.
    const borderIds = this.theme.border === 'fence' ? ['fence', 'fence_broken'] : ['wall_broken'];
    const piece = models.getDecor(borderIds[0]);
    if (piece) {
      piece.geometry.computeBoundingBox();
      const bb = piece.geometry.boundingBox!;
      const scale = this.theme.border === 'fence' ? 1.4 : 1.2;
      const len = Math.max(1, (bb.max.x - bb.min.x) * scale * 0.98);
      const h = ARENA_HALF_SIZE + 0.6;
      const per = Math.ceil((h * 2) / len);
      const byId: Record<string, { x: number; z: number; rot: number; scale: number }[]> = {};
      for (let side = 0; side < 4; side++) {
        for (let k = 0; k < per; k++) {
          const t = -h + len / 2 + k * len;
          const id = borderIds[(k * 7 + side * 3) % 5 === 0 ? borderIds.length - 1 : 0];
          const pos =
            side === 0 ? { x: t, z: -h, rot: 0 } : side === 1 ? { x: h, z: t, rot: Math.PI / 2 } : side === 2 ? { x: -t, z: h, rot: Math.PI } : { x: -h, z: -t, rot: -Math.PI / 2 };
          (byId[id] ??= []).push({ ...pos, scale });
        }
      }
      for (const [id, list] of Object.entries(byId)) place(id, list);
    }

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
