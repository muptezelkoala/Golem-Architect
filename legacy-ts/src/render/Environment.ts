import * as THREE from 'three';
import { models } from '../assets/ModelLibrary';
import themesJson from '../data/themes.json';
import { Rng } from '../sim/rng';
import type { DecorDef, PlacementDef, WorldLayout } from '../world/layout';
import type { Terrain } from '../world/terrain';
import { createBridgeMesh } from './Bridge';
import { createTerrainMaterial } from './Terrain';
import type { SkyColors } from './atmosphere';
import { ChunkManager, type ChunkStats } from './chunks/ChunkManager';
import { createPond, createRiver } from './Water';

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
  decor: DecorDef[];
  /** Hand-placed objects (village corners, landmarks). rot in degrees. */
  placements?: PlacementDef[];
  /** Circles kept free of random scatter. */
  clearings?: { x: number; z: number; r: number }[];
}

export const THEMES = themesJson as unknown as Record<string, ThemeDef>;


/** Smooth 2D value noise in [0,1] (deterministic per seed). */
function valueNoise2D(seed: number): (x: number, y: number) => number {
  const rng = new Rng(seed);
  const N = 256;
  const table = Float32Array.from({ length: N * N }, () => rng.next());
  const at = (i: number, j: number) => table[(((j % N) + N) % N) * N + (((i % N) + N) % N)];
  return (x, y) => {
    const ix = Math.floor(x);
    const iy = Math.floor(y);
    const fx = x - ix;
    const fy = y - iy;
    const ux = fx * fx * (3 - 2 * fx);
    const uy = fy * fy * (3 - 2 * fy);
    const a = at(ix, iy) + (at(ix + 1, iy) - at(ix, iy)) * ux;
    const b = at(ix, iy + 1) + (at(ix + 1, iy + 1) - at(ix, iy + 1)) * ux;
    return a + (b - a) * uy;
  };
}

function contactShadowTexture(): THREE.Texture {
  const c = document.createElement('canvas');
  c.width = c.height = 64;
  const g = c.getContext('2d')!;
  const grad = g.createRadialGradient(32, 32, 2, 32, 32, 32);
  grad.addColorStop(0, 'rgba(255,255,255,1)');
  grad.addColorStop(0.5, 'rgba(255,255,255,0.55)');
  grad.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = grad;
  g.fillRect(0, 0, 64, 64);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

/**
 * Tileable grass texture: per-pixel multi-scale noise (no flat fills), many
 * thin blades in several greens, a few clover/soil specks and sparse flowers.
 */
function groundTexture(g: ThemeDef['ground'], seed: number): THREE.CanvasTexture {
  const S = 512;
  const c = document.createElement('canvas');
  c.width = c.height = S;
  const x = c.getContext('2d')!;
  const rng = new Rng(seed);
  const base = new THREE.Color(g.base);
  const alt = new THREE.Color(g.alt);
  const dark = new THREE.Color(g.dark);

  // 1) Noise base. Periodic noise (period = S) keeps the tile seamless.
  const img = x.createImageData(S, S);
  const n = valueNoise2D(seed + 1);
  const per = (u: number, v: number, f: number) => {
    // Sample noise on a torus so it wraps: blend 4 shifted samples.
    const a = u / S;
    const b = v / S;
    const P = f;
    return (
      n(a * P, b * P) * (1 - a) * (1 - b) +
      n((a - 1) * P, b * P) * a * (1 - b) +
      n(a * P, (b - 1) * P) * (1 - a) * b +
      n((a - 1) * P, (b - 1) * P) * a * b
    );
  };
  const col = new THREE.Color();
  for (let v = 0; v < S; v++)
    for (let u = 0; u < S; u++) {
      const k1 = per(u, v, 6);
      const k2 = per(u, v, 24);
      const k3 = rng.next();
      col.copy(base).lerp(alt, THREE.MathUtils.smoothstep(k1, 0.35, 0.75)).lerp(dark, THREE.MathUtils.smoothstep(k2, 0.55, 0.9) * 0.6);
      col.multiplyScalar(0.94 + k3 * 0.1);
      const i = (v * S + u) * 4;
      img.data[i] = Math.min(255, col.r * 255);
      img.data[i + 1] = Math.min(255, col.g * 255);
      img.data[i + 2] = Math.min(255, col.b * 255);
      img.data[i + 3] = 255;
    }
  x.putImageData(img, 0, 0);

  const wrap = (px: number, py: number, r: number, draw: (x: number, y: number) => void) => {
    for (const ox of [-S, 0, S])
      for (const oy of [-S, 0, S]) {
        const qx = px + ox;
        const qy = py + oy;
        if (qx < -r || qy < -r || qx > S + r || qy > S + r) continue;
        draw(qx, qy);
      }
  };

  // 2) Thin grass blades in a few natural greens.
  const blades = [g.detail, g.detail, g.alt, g.dark, '#b8cc9c'];
  x.lineWidth = 1.2;
  x.lineCap = 'round';
  for (let i = 0; i < 2600; i++) {
    x.strokeStyle = blades[Math.floor(rng.next() * blades.length)];
    x.globalAlpha = rng.range(0.15, 0.4);
    const lx = rng.range(-3, 3);
    const ly = rng.range(3, 8);
    wrap(rng.range(0, S), rng.range(0, S), 10, (qx, qy) => {
      x.beginPath();
      x.moveTo(qx, qy);
      x.quadraticCurveTo(qx + lx * 0.3, qy - ly * 0.6, qx + lx, qy - ly);
      x.stroke();
    });
  }
  // 3) Soil specks and tiny clover patches.
  for (let i = 0; i < 90; i++) {
    x.globalAlpha = rng.range(0.25, 0.5);
    x.fillStyle = rng.next() < 0.6 ? '#a39478' : '#86a073';
    const r = rng.range(1, 2.4);
    wrap(rng.range(0, S), rng.range(0, S), 4, (qx, qy) => {
      x.beginPath();
      x.arc(qx, qy, r, 0, Math.PI * 2);
      x.fill();
    });
  }
  // 4) Very sparse, soft-colored flower dots (most flowers are 3D props).
  const petals = ['#f6f3ec', '#f0e2a6', '#ecc3d2'];
  for (let i = 0; i < 26; i++) {
    x.globalAlpha = 0.75;
    x.fillStyle = petals[Math.floor(rng.next() * petals.length)];
    const r = rng.range(1, 1.8);
    wrap(rng.range(0, S), rng.range(0, S), 3, (qx, qy) => {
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
 * World scenery: theme ground (textured, large-scale color variation), ponds,
 * light glows, and decor streamed in chunks (see chunks/ChunkManager).
 */
export class Environment {
  readonly group = new THREE.Group();
  readonly glowUniforms = { uScale: { value: 1 }, uTime: { value: 0 } };
  readonly theme: ThemeDef;
  /** Streams decor around the player (pre-baked layout, worker-built geometry). */
  readonly chunks: ChunkManager;
  /** Hills, roads and river banks are painted into the streamed ground chunks. */
  private readonly groundMaterial: THREE.MeshLambertMaterial;
  /** Soft dark disc under trees/rocks so they sit on the ground (no shadow maps needed). */
  private readonly contactShadowMat = new THREE.MeshBasicMaterial({
    map: contactShadowTexture(),
    color: 0x3a4a34,
    transparent: true,
    depthWrite: false,
    opacity: 0.55,
  });

  /**
   * @param layout pre-baked world layout (public/world/*.json)
   * @param density 0..1 share of scattered decor kept (quality setting)
   * @param terrainSegs ground grid cells per chunk side (quality setting)
   */
  constructor(themeId: string, layout: WorldLayout, terrain: Terrain, density: number, terrainSegs: number, loadRadius: number, seed = 1337) {
    this.theme = THEMES[themeId] ?? THEMES.meadow;
    const tex = groundTexture(this.theme.ground, seed);
    this.groundMaterial = createTerrainMaterial(tex);
    for (const p of layout.water) this.group.add(createPond(p));
    for (const r of terrain.rivers) this.group.add(createRiver(terrain, r));
    for (const b of terrain.bridges) this.group.add(createBridgeMesh(b, models.decorMaterial));
    this.buildGlows(layout, seed);
    this.chunks = new ChunkManager(layout, loadRadius, density, terrain, seed, terrainSegs, this.groundMaterial, models.decorMaterial, this.contactShadowMat);
    this.group.add(this.chunks.group);
  }

  get chunkStats(): ChunkStats {
    return this.chunks.stats;
  }

  /** Flickering light glows (lanterns): one Points draw call for the whole map. */
  private glowCount = 0;

  private buildGlows(layout: WorldLayout, seed: number): void {
    const glows = layout.glows;
    this.glowCount = glows.length;
    if (!glows.length) return;
    const rng = new Rng(seed);
    const g = new THREE.BufferGeometry();
    const col = glows.map((l) => new THREE.Color(l.color));
    g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(glows.flatMap((l) => [l.x, l.y, l.z])), 3));
    g.setAttribute('aColor', new THREE.BufferAttribute(new Float32Array(col.flatMap((c) => [c.r, c.g, c.b])), 3));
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
    pts.name = 'glows';
    pts.frustumCulled = false;
    pts.renderOrder = 4;
    this.group.add(pts);
  }

  update(dt: number): void {
    this.glowUniforms.uTime.value += dt;
  }

  /** Village look change (Aşama 15): rebuild only the village chunks (workers, budgeted attach) and the glows when they changed. */
  updateVillage(layout: WorldLayout, keys: readonly string[], seed = 1337): number {
    if (layout.glows.length !== this.glowCount) {
      const old = this.group.getObjectByName('glows') as THREE.Points | undefined;
      if (old) {
        this.group.remove(old);
        old.geometry.dispose();
        (old.material as THREE.Material).dispose();
      }
      this.buildGlows(layout, seed);
    }
    return this.chunks.refresh(layout, keys);
  }

  dispose(): void {
    this.chunks.dispose();
    this.contactShadowMat.dispose();
    this.groundMaterial.map?.dispose();
    this.groundMaterial.dispose();
    this.group.traverse((o) => {
      const mesh = o as THREE.Mesh;
      if (mesh.parent?.name === 'pond' || mesh.name === 'river' || mesh.name === 'bridge' || mesh.name === 'glows') {
        mesh.geometry.dispose();
        // The bridge uses the shared decor material; ponds / rivers / glows own theirs.
        if (mesh.name !== 'bridge') (mesh.material as THREE.Material).dispose();
      }
    });
  }
}
