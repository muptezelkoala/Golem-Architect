import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { models } from '../assets/ModelLibrary';
import themesJson from '../data/themes.json';
import { ARENA_HALF_SIZE } from '../sim/constants';
import { Rng } from '../sim/rng';
import { withCloudShadows, type SkyColors } from './atmosphere';
import { createPond, pondRadius, type PondDef } from './Water';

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
    /** Radius of the soft contact shadow under the object (0/absent = none). */
    shadow?: number;
    /** Place in groups (groves, flower patches) instead of evenly. */
    cluster?: { size: [number, number]; radius: number };
    /** Allowed inside clearings (grass, flowers in the village). */
    inClearings?: boolean;
  }[];
  /** Hand-placed objects (village corners, landmarks). rot in degrees. */
  placements?: { id: string; x: number; z: number; rot?: number; scale?: number; shadow?: number; glow?: { color: string; size: number; y: number } }[];
  /** Ponds (water surface + shore, lilies and shore decor are added automatically). */
  water?: PondDef[];
  /** Circles kept free of random scatter. */
  clearings?: { x: number; z: number; r: number }[];
}

/** Stress-test streaming: cell size (world units), ring radius (cells), density multiplier. */
export interface StreamOptions {
  cell: number;
  radius: number;
  mul: number;
}

export const THEMES = themesJson as unknown as Record<string, ThemeDef>;

/** Placement rings (Chebyshev distance from the arena center). "outside" is scenery beyond the walkable area. */
const ZONES = { any: [5, 37], mid: [7, 26], outer: [16, 36], edge: [33, 39], outside: [41, 58] } as const;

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
 * Stage scenery built from a theme (themes.json): textured ground with large
 * scale color variation, instanced CC0 decor (1 draw call per model type) and
 * flickering light glows (1 draw call total).
 */
export class Environment {
  readonly group = new THREE.Group();
  readonly glowUniforms = { uScale: { value: 1 }, uTime: { value: 0 } };
  readonly theme: ThemeDef;
  /** Soft dark disc under trees/rocks so they sit on the ground (no shadow maps needed). */
  private readonly contactShadowGeo = new THREE.CircleGeometry(1, 12).rotateX(-Math.PI / 2);
  private readonly contactShadowMat = new THREE.MeshBasicMaterial({
    map: contactShadowTexture(),
    color: 0x3a4a34,
    transparent: true,
    depthWrite: false,
    opacity: 0.55,
  });

  constructor(themeId: string, density: number, seed = 1337, stream: StreamOptions | null = null) {
    this.theme = THEMES[themeId] ?? THEMES.meadow;
    this.stream = stream;
    this.density = density;
    this.buildGround(seed);
    for (const p of this.theme.water ?? []) this.group.add(createPond(p));
    this.buildDecor(density, seed);
  }

  private buildGround(seed: number): void {
    const size = ARENA_HALF_SIZE * 2 + 50; // walkable arena + scenery margin
    const tex = groundTexture(this.theme.ground, seed);
    tex.repeat.set(size / 8, size / 8);
    const geo = new THREE.PlaneGeometry(size, size, 96, 96);
    geo.rotateX(-Math.PI / 2);
    // Large-scale hue variation via vertex colors: lush, sun-dried and mossy
    // areas blend into each other. This is what breaks the flat "cartoon" look
    // and hides texture tiling.
    const pos = geo.getAttribute('position');
    const colors = new Float32Array(pos.count * 3);
    const noise = valueNoise2D(seed + 9);
    const dry = new THREE.Color(1.1, 1.05, 0.86);
    const moss = new THREE.Color(0.88, 0.95, 0.9);
    const c = new THREE.Color();
    for (let i = 0; i < pos.count; i++) {
      const px = pos.getX(i);
      const pz = pos.getZ(i);
      const n1 = noise(px * 0.035, pz * 0.035) * 0.65 + noise(px * 0.09, pz * 0.09) * 0.35;
      const n2 = noise(px * 0.05 + 40, pz * 0.05 - 17);
      c.setRGB(1, 1, 1);
      c.lerp(dry, THREE.MathUtils.smoothstep(n1, 0.55, 0.8) * 0.85);
      c.lerp(moss, THREE.MathUtils.smoothstep(n2, 0.6, 0.85) * 0.8);
      c.multiplyScalar(0.92 + noise(px * 0.2, pz * 0.2) * 0.14);
      colors.set([c.r, c.g, c.b], i * 3);
    }
    geo.setAttribute('color', new THREE.BufferAttribute(colors, 3));
    const ground = new THREE.Mesh(geo, withCloudShadows(new THREE.MeshLambertMaterial({ map: tex, vertexColors: true }), 'ground'));
    ground.receiveShadow = true;
    ground.name = 'ground';
    this.group.add(ground);
  }

  private buildDecor(density: number, seed: number): void {
    const rng = new Rng(seed);
    const glows: { x: number; y: number; z: number; c: THREE.Color; size: number }[] = [];

    // Static batching: every placed model is baked into the geometry of the
    // 20x20 cell it stands in. One draw call per visible cell, and cells off
    // screen are frustum-culled as a whole.
    const CELL = 20;
    const cells = new Map<string, { geos: THREE.BufferGeometry[]; material: THREE.Material }>();
    const addToCell = (x: number, z: number, material: THREE.Material, g: THREE.BufferGeometry) => {
      const key = `${Math.floor(x / CELL)},${Math.floor(z / CELL)},${material.uuid}`;
      let cell = cells.get(key);
      if (!cell) cells.set(key, (cell = { geos: [], material }));
      cell.geos.push(g);
    };
    const place = (
      id: string,
      positions: { x: number; z: number; rot: number; scale: number; y?: number }[],
      glow?: ThemeDef['decor'][0]['glow'],
      shadow?: number,
    ) => {
      const model = models.getDecor(id);
      if (!model || !positions.length) return;
      for (const t of positions) {
        this.bakeInstance(model, t, rng, shadow, addToCell);
        if (glow) glows.push({ x: t.x, y: glow.y * t.scale, z: t.z, c: new THREE.Color(glow.color), size: glow.size * t.scale });
      }
    };

    const clearings = [...(this.theme.clearings ?? []), ...(this.theme.water ?? []).map((w) => ({ x: w.x, z: w.z, r: w.radius * 1.45 }))];
    const clear = (x: number, z: number) => clearings.every((c) => Math.hypot(x - c.x, z - c.z) > c.r);
    // Never scatter anything into water (even decor allowed in clearings).
    const dry = (x: number, z: number) =>
      (this.theme.water ?? []).every((w) => Math.hypot(x - w.x, z - w.z) > pondRadius(w, Math.atan2(z - w.z, x - w.x)) * 1.12);
    // Pond dressing: lilies on the water, stones and reeds/grass on the shore.
    for (const w of this.theme.water ?? []) {
      const lilies = Math.round(w.radius * 1.4 * Math.max(0.5, density));
      for (let i = 0; i < lilies; i++) {
        const a = rng.range(0, Math.PI * 2);
        const r = pondRadius(w, a) * rng.range(0.25, 0.72);
        place(rng.next() < 0.6 ? 'k_lily_large' : 'k_lily_small', [{ x: w.x + Math.cos(a) * r, z: w.z + Math.sin(a) * r, rot: rng.range(0, 6.28), scale: rng.range(2.8, 3.8), y: 0.2 }]); // pads float on the surface
      }
      const shore = Math.round(w.radius * 3 * Math.max(0.5, density));
      for (let i = 0; i < shore; i++) {
        const a = rng.range(0, Math.PI * 2);
        const r = pondRadius(w, a) * rng.range(1.0, 1.22);
        const roll = rng.next();
        const id = roll < 0.3 ? 'k_stone_smallA' : roll < 0.45 ? 'k_stone_smallFlatA' : roll < 0.85 ? 'k_grass_large' : 'k_flower_purpleC';
        place(id, [{ x: w.x + Math.cos(a) * r, z: w.z + Math.sin(a) * r, rot: rng.range(0, 6.28), scale: rng.range(2.6, 3.6) }]);
      }
    }

    for (const pl of this.theme.placements ?? []) {
      place(pl.id, [{ x: pl.x, z: pl.z, rot: ((pl.rot ?? 0) * Math.PI) / 180, scale: pl.scale ?? 1 }], pl.glow, pl.shadow);
    }

    const inZone = (x: number, z: number, r0: number, r1: number) => {
      const cheb = Math.max(Math.abs(x), Math.abs(z));
      return cheb >= r0 && cheb <= r1;
    };
    const pickInZone = (r0: number, r1: number): [number, number] | null => {
      for (let tries = 0; tries < 30; tries++) {
        const x = rng.range(-r1, r1);
        const z = rng.range(-r1, r1);
        if (inZone(x, z, r0, r1)) return [x, z];
      }
      return null;
    };
    this.dry = dry;
    this.clear = clear;
    for (const d of this.stream ? [] : this.theme.decor) {
      const n = Math.max(1, Math.round(d.count * density));
      const [r0, r1] = ZONES[d.zone];
      const ok = (x: number, z: number) => inZone(x, z, r0, r1) && dry(x, z) && (d.inClearings || clear(x, z));
      const list: { x: number; z: number; rot: number; scale: number }[] = [];
      const push = (x: number, z: number) =>
        list.push({ x, z, rot: rng.range(0, Math.PI * 2), scale: rng.range(d.scale[0], d.scale[1]) });
      if (d.cluster) {
        // Natural look: groves / flower patches / rock groups instead of an
        // even sprinkle. Items fall off toward the group's edge.
        const [smin, smax] = d.cluster.size;
        while (list.length < n) {
          const c = pickInZone(r0, r1);
          if (!c) break;
          const size = Math.round(rng.range(smin, smax));
          for (let k = 0; k < size && list.length < n; k++) {
            const a = rng.range(0, Math.PI * 2);
            const r = d.cluster.radius * Math.sqrt(rng.next()) * (0.4 + 0.6 * rng.next());
            const x = c[0] + Math.cos(a) * r;
            const z = c[1] + Math.sin(a) * r;
            if (ok(x, z)) push(x, z);
          }
          if (list.length === 0 && size > 0) break; // zone fully blocked
        }
      } else {
        for (let i = 0; i < n; i++) {
          const c = pickInZone(r0, r1);
          if (c && ok(c[0], c[1])) push(c[0], c[1]);
        }
      }
      place(d.id, list, d.glow, d.shadow);
    }


    // Arena border: dense forest ring from the theme's "edge" / "outside" decor.

    for (const mesh of this.buildCellMeshes(cells.values())) this.group.add(mesh);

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


  // ------------------------------------------------------------ baking helpers
  private readonly tm = new THREE.Matrix4();
  private readonly tq = new THREE.Quaternion();
  private readonly ts = new THREE.Vector3();
  private readonly tp = new THREE.Vector3();
  private readonly te = new THREE.Euler();

  /** Transform + tint one model instance into world-space geometry (and its contact shadow). */
  private bakeInstance(
    model: { geometry: THREE.BufferGeometry; material: THREE.Material },
    t: { x: number; z: number; rot: number; scale: number; y?: number },
    rng: Rng,
    shadow: number | undefined,
    add: (x: number, z: number, material: THREE.Material, g: THREE.BufferGeometry) => void,
  ): void {
    // A slight lean + per-instance color shift: no two trees look stamped.
    this.te.set(rng.range(-0.05, 0.05), t.rot, rng.range(-0.05, 0.05));
    this.tq.setFromEuler(this.te);
    this.ts.setScalar(t.scale);
    this.tp.set(t.x, t.y ?? 0, t.z);
    this.tm.compose(this.tp, this.tq, this.ts);
    const g = model.geometry.clone().applyMatrix4(this.tm);
    const col = g.getAttribute('color') as THREE.BufferAttribute | undefined;
    if (col) {
      const bright = rng.range(0.86, 1.08);
      const warm = rng.range(-0.04, 0.08);
      for (let i = 0; i < col.count; i++) {
        col.setXYZ(i, col.getX(i) * bright * (1 + warm), col.getY(i) * bright, col.getZ(i) * bright * (1 - warm));
      }
    }
    add(t.x, t.z, model.material, g);
    if (shadow) {
      const r = shadow * t.scale;
      const d = this.contactShadowGeo.clone();
      d.scale(r, 1, r);
      d.translate(t.x + r * 0.15, 0.025, t.z + r * 0.1);
      add(t.x, t.z, this.contactShadowMat, d);
    }
  }

  /** Merge collected instance geometries into one mesh per material. */
  private buildCellMeshes(cells: Iterable<{ geos: THREE.BufferGeometry[]; material: THREE.Material }>): THREE.Mesh[] {
    const out: THREE.Mesh[] = [];
    for (const cell of cells) {
      const geo = mergeGeometries(cell.geos);
      for (const g of cell.geos) g.dispose();
      if (!geo) continue;
      geo.computeBoundingSphere();
      const mesh = new THREE.Mesh(geo, cell.material);
      if (cell.material === this.contactShadowMat) mesh.renderOrder = 1;
      mesh.castShadow = cell.material !== this.contactShadowMat;
      mesh.receiveShadow = true;
      mesh.name = 'decor-cell';
      out.push(mesh);
    }
    return out;
  }

  // ------------------------------------------------------------ streaming
  /**
   * Naive chunk streaming (stress test baseline for the 2a decision gate):
   * cells around the player are scattered, baked and merged on the main
   * thread the moment they are needed; cells that fall out of range are
   * disposed. The real chunk system moves this work to workers + budgets.
   */
  readonly stream: StreamOptions | null;
  readonly streamStats = { loads: 0, unloads: 0, totalMs: 0, maxMs: 0, lastMs: 0 };
  private dry: (x: number, z: number) => boolean = () => true;
  private clear: (x: number, z: number) => boolean = () => true;
  private streamCells = new Map<string, THREE.Mesh[]>();
  private density = 1;

  private loadCell(cx: number, cz: number): THREE.Mesh[] {
    const S = this.stream!;
    const rng = new Rng(((cx * 73856093) ^ (cz * 19349663) ^ 0x5bd1e995) >>> 0 || 1);
    const x0 = cx * S.cell;
    const z0 = cz * S.cell;
    const cells = new Map<string, { geos: THREE.BufferGeometry[]; material: THREE.Material }>();
    const add = (_x: number, _z: number, material: THREE.Material, g: THREE.BufferGeometry) => {
      let c = cells.get(material.uuid);
      if (!c) cells.set(material.uuid, (c = { geos: [], material }));
      c.geos.push(g);
    };
    const area = S.cell * S.cell;
    for (const d of this.theme.decor) {
      const model = models.getDecor(d.id);
      if (!model) continue;
      // Theme counts are per arena (~5000 u^2). Forest-edge entries count less
      // so the meadow stays a meadow, just a very dense one.
      const weight = d.zone === 'outside' || d.zone === 'edge' ? 0.3 : 1;
      const expected = (d.count * S.mul * this.density * weight * area) / 5000;
      let n = Math.floor(expected) + (rng.next() < expected % 1 ? 1 : 0);
      const cluster = d.cluster;
      let cxp = x0 + rng.range(0, S.cell);
      let czp = z0 + rng.range(0, S.cell);
      for (let i = 0; i < n * 2 && n > 0; i++) {
        let x: number;
        let z: number;
        if (cluster && i % Math.max(1, Math.round(cluster.size[1])) !== 0) {
          const a = rng.range(0, Math.PI * 2);
          const r = cluster.radius * Math.sqrt(rng.next());
          x = cxp + Math.cos(a) * r;
          z = czp + Math.sin(a) * r;
        } else {
          x = cxp = x0 + rng.range(0, S.cell);
          z = czp = z0 + rng.range(0, S.cell);
        }
        if (x < x0 || z < z0 || x >= x0 + S.cell || z >= z0 + S.cell) continue;
        if (!this.dry(x, z) || (!d.inClearings && !this.clear(x, z))) continue;
        this.bakeInstance(model, { x, z, rot: rng.range(0, Math.PI * 2), scale: rng.range(d.scale[0], d.scale[1]) }, rng, d.shadow, add);
        n--;
      }
    }
    const meshes = this.buildCellMeshes(cells.values());
    for (const m of meshes) this.group.add(m);
    return meshes;
  }

  /** Call every frame with the player's position (stream mode only). */
  updateStream(px: number, pz: number): void {
    const S = this.stream;
    if (!S) return;
    const pcx = Math.floor(px / S.cell);
    const pcz = Math.floor(pz / S.cell);
    const want = new Set<string>();
    for (let dz = -S.radius; dz <= S.radius; dz++)
      for (let dx = -S.radius; dx <= S.radius; dx++) {
        const key = `${pcx + dx},${pcz + dz}`;
        want.add(key);
        if (this.streamCells.has(key)) continue;
        const t0 = performance.now();
        this.streamCells.set(key, this.loadCell(pcx + dx, pcz + dz));
        const ms = performance.now() - t0;
        const st = this.streamStats;
        st.loads++;
        st.totalMs += ms;
        st.lastMs = ms;
        st.maxMs = Math.max(st.maxMs, ms);
      }
    for (const [key, meshes] of this.streamCells) {
      if (want.has(key)) continue;
      for (const m of meshes) {
        this.group.remove(m);
        m.geometry.dispose();
      }
      this.streamCells.delete(key);
      this.streamStats.unloads++;
    }
  }

  update(dt: number): void {
    this.glowUniforms.uTime.value += dt;
  }

  dispose(): void {
    this.contactShadowMat.dispose();
    this.group.traverse((o) => {
      const mesh = o as THREE.Mesh;
      if (mesh.name === 'decor-cell') mesh.geometry.dispose();
      if (mesh.parent?.name === 'pond') {
        mesh.geometry.dispose();
        (mesh.material as THREE.Material).dispose();
      }
      this.contactShadowMat.dispose();
      if (mesh.name === 'ground') {
        mesh.geometry.dispose();
        const mat = mesh.material as THREE.MeshLambertMaterial;
        mat.map?.dispose();
        mat.dispose();
      }
    });
  }
}
