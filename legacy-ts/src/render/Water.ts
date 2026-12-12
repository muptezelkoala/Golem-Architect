import * as THREE from 'three';
import { pondLevel, pondRadius, type PondDef, type Polyline, type RiverDef, type Terrain } from '../world/terrain';

export type { PondDef } from '../world/terrain';

/** Shared by every pond (one program, cheap). */
export const waterUniforms = {
  uWaterTime: { value: 0 },
  /** 0 = low quality (no sparkles, one ripple layer), 1 = full. */
  uWaterDetail: { value: 1 },
};


/**
 * Disc-like mesh following the outline. `aEdge` goes 0 (center) -> 1 (shore),
 * the shader uses it for depth tint and the foam line.
 */
function pondGeometry(p: PondDef, rings: number, segs: number, scale = 1, inner = 0): THREE.BufferGeometry {
  const pos: number[] = [];
  const edge: number[] = [];
  const idx: number[] = [];
  pos.push(0, 0, 0);
  edge.push(0);
  for (let r = 1; r <= rings; r++) {
    const t = inner + (1 - inner) * (r / rings);
    for (let i = 0; i < segs; i++) {
      const a = (i / segs) * Math.PI * 2;
      const R = pondRadius(p, a) * t * scale;
      pos.push(Math.cos(a) * R, 0, Math.sin(a) * R);
      edge.push(r / rings);
    }
  }
  for (let i = 0; i < segs; i++) idx.push(0, 1 + ((i + 1) % segs), 1 + i);
  for (let r = 1; r < rings; r++) {
    const a0 = 1 + (r - 1) * segs;
    const b0 = 1 + r * segs;
    for (let i = 0; i < segs; i++) {
      const i1 = (i + 1) % segs;
      idx.push(a0 + i, a0 + i1, b0 + i, a0 + i1, b0 + i1, b0 + i);
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('aEdge', new THREE.Float32BufferAttribute(edge, 1));
  g.setIndex(idx);
  return g;
}

const WATER_VERT = /* glsl */ `
  attribute float aEdge;
  varying float vEdge;
  varying vec2 vXZ;
  #include <fog_pars_vertex>
  void main() {
    vEdge = aEdge;
    vec4 wp = modelMatrix * vec4(position, 1.0);
    vXZ = wp.xz;
    vec4 mvPosition = viewMatrix * wp;
    gl_Position = projectionMatrix * mvPosition;
    #include <fog_vertex>
  }
`;

const WATER_FRAG = /* glsl */ `
  uniform float uWaterTime;
  uniform float uWaterDetail;
  uniform vec3 uDeep;
  uniform vec3 uShallow;
  uniform vec3 uFoam;
  varying float vEdge;
  varying vec2 vXZ;
  #include <fog_pars_fragment>
  float hh(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
  float vn(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hh(i), hh(i + vec2(1, 0)), u.x), mix(hh(i + vec2(0, 1)), hh(i + vec2(1, 1)), u.x), u.y);
  }
  void main() {
    float t = uWaterTime;
    // Depth tint: shallow and lighter toward the shore.
    vec3 col = mix(uDeep, uShallow, smoothstep(0.25, 1.0, vEdge));
    // Gentle ripples: two drifting noise layers -> soft light/dark bands.
    float r1 = vn(vXZ * 0.9 + vec2(t * 0.25, t * 0.18));
    float r = r1;
    if (uWaterDetail > 0.5) r = r1 * 0.6 + vn(vXZ * 2.1 - vec2(t * 0.35, -t * 0.22)) * 0.4;
    col *= 0.93 + r * 0.14;
    // Soft sky reflection streaks.
    col = mix(col, vec3(0.85, 0.94, 0.97), smoothstep(0.7, 0.95, r) * 0.15);
    if (uWaterDetail > 0.5) {
      // Sparkles: tiny bright glints that blink as ripples pass.
      float s = vn(vXZ * 7.0 + vec2(t * 0.6, -t * 0.4)) * vn(vXZ * 5.3 - vec2(t * 0.5, t * 0.7));
      col += vec3(1.0, 0.98, 0.92) * smoothstep(0.72, 0.78, s) * (1.0 - vEdge * 0.7) * 0.55;
    }
    // Foam line along the shore, wobbling slowly.
    float wob = (vn(vXZ * 1.4 + t * 0.3) - 0.5) * 0.08;
    float foam = smoothstep(0.87 + wob, 0.93 + wob, vEdge) * (1.0 - smoothstep(0.97, 1.0, vEdge) * 0.6);
    foam *= 0.7 + 0.3 * sin(t * 1.5 + vXZ.x * 0.8 + vXZ.y * 0.6);
    col = mix(col, uFoam, foam * 0.7);
    float alpha = 0.92 * (1.0 - smoothstep(0.97, 1.0, vEdge) * 0.5);
    gl_FragColor = vec4(col, alpha);
    #include <tonemapping_fragment>
    #include <colorspace_fragment>
    #include <fog_fragment>
  }
`;

function waterMaterial(): THREE.ShaderMaterial {
  return new THREE.ShaderMaterial({
    vertexShader: WATER_VERT,
    fragmentShader: WATER_FRAG,
    uniforms: {
      ...THREE.UniformsUtils.clone(THREE.UniformsLib.fog),
      ...waterUniforms,
      uDeep: { value: new THREE.Color('#4a97a8') },
      uShallow: { value: new THREE.Color('#7ebfbd') },
      uFoam: { value: new THREE.Color('#f4fbf8') },
    },
    transparent: true,
    depthWrite: false,
    fog: true,
  });
}

/**
 * One pond = one draw call. The shore mud is painted into the terrain mesh
 * (aSurf.y), the basin itself is carved by the terrain model.
 */
export function createPond(p: PondDef): THREE.Group {
  const group = new THREE.Group();
  group.position.set(p.x, 0, p.z);
  group.name = 'pond';
  const water = new THREE.Mesh(pondGeometry(p, 8, 64), waterMaterial());
  water.position.y = pondLevel(p);
  water.renderOrder = 2;
  group.add(water);
  return group;
}

/**
 * River: a ribbon along the (sampled) centre line. The surface follows the
 * river's level (high at the source, pond level at the mouth); `aEdge` goes
 * 0 (middle) -> 1 (banks) like the pond so the same shader gives depth tint
 * and a foam line along the banks.
 */
export function createRiver(terrain: Terrain, river: Polyline): THREE.Mesh {
  const across = [-1, -0.5, 0, 0.5, 1];
  const n = river.xs.length;
  const pos: number[] = [];
  const edge: number[] = [];
  const idx: number[] = [];
  const w = river.halfW * 1.02;
  for (let i = 0; i < n; i++) {
    const a = Math.max(0, i - 1), b = Math.min(n - 1, i + 1);
    const dx = river.xs[b] - river.xs[a], dz = river.zs[b] - river.zs[a];
    const len = Math.hypot(dx, dz) || 1;
    const nx = -dz / len, nz = dx / len;
    const y = terrain.riverLevel(river, river.s[i]) - 0.04;
    for (const k of across) {
      pos.push(river.xs[i] + nx * w * k, y, river.zs[i] + nz * w * k);
      edge.push(Math.abs(k));
    }
  }
  const row = across.length;
  for (let i = 0; i < n - 1; i++)
    for (let k = 0; k < row - 1; k++) {
      const a = i * row + k, b = a + 1, c = a + row, d = c + 1;
      idx.push(a, b, c, b, d, c); // counter-clockwise seen from above
    }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('aEdge', new THREE.Float32BufferAttribute(edge, 1));
  g.setIndex(idx);
  const m = new THREE.Mesh(g, waterMaterial());
  m.name = 'river';
  m.renderOrder = 2;
  m.frustumCulled = false; // one long ribbon, cheap: always drawn
  return m;
}

export type { RiverDef };
