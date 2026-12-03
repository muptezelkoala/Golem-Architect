import * as THREE from 'three';

export interface PondDef {
  x: number;
  z: number;
  radius: number;
  seed?: number;
}

/** Shared by every pond (one program, cheap). */
export const waterUniforms = {
  uWaterTime: { value: 0 },
  /** 0 = low quality (no sparkles, one ripple layer), 1 = full. */
  uWaterDetail: { value: 1 },
};

/** Irregular, organic outline: radius as a function of angle. */
export function pondRadius(p: PondDef, a: number): number {
  const s = p.seed ?? 1;
  return p.radius * (1 + 0.14 * Math.sin(3 * a + s) + 0.08 * Math.sin(5 * a + s * 2.3) + 0.05 * Math.sin(7 * a + s * 0.7));
}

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

/** Soft muddy/sandy band around the water so it sits in the ground. */
function shoreGeometry(p: PondDef, segs: number): THREE.BufferGeometry {
  const pos: number[] = [];
  const edge: number[] = [];
  const idx: number[] = [];
  const rows = [0.92, 1.06, 1.3];
  for (let r = 0; r < rows.length; r++)
    for (let i = 0; i < segs; i++) {
      const a = (i / segs) * Math.PI * 2;
      const R = pondRadius(p, a) * rows[r] + (r === 2 ? Math.sin(a * 11 + (p.seed ?? 1)) * 0.25 : 0);
      pos.push(Math.cos(a) * R, 0, Math.sin(a) * R);
      edge.push(r === 2 ? 0 : 1);
    }
  for (let r = 0; r < rows.length - 1; r++)
    for (let i = 0; i < segs; i++) {
      const i1 = (i + 1) % segs;
      const a0 = r * segs;
      const b0 = (r + 1) * segs;
      idx.push(a0 + i, a0 + i1, b0 + i, a0 + i1, b0 + i1, b0 + i);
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

const SHORE_FRAG = /* glsl */ `
  uniform vec3 uMud;
  varying float vEdge;
  varying vec2 vXZ;
  #include <fog_pars_fragment>
  float hh(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
  void main() {
    float n = hh(floor(vXZ * 6.0)) * 0.08;
    gl_FragColor = vec4(uMud * (0.95 + n), vEdge * 0.75);
    #include <tonemapping_fragment>
    #include <colorspace_fragment>
    #include <fog_fragment>
  }
`;

/** One pond = shore band + water surface (2 draw calls). */
export function createPond(p: PondDef): THREE.Group {
  const group = new THREE.Group();
  group.position.set(p.x, 0, p.z);
  group.name = 'pond';

  const shore = new THREE.Mesh(
    shoreGeometry(p, 64),
    new THREE.ShaderMaterial({
      vertexShader: WATER_VERT,
      fragmentShader: SHORE_FRAG,
      uniforms: { ...THREE.UniformsUtils.clone(THREE.UniformsLib.fog), uMud: { value: new THREE.Color('#8f8a62') } },
      transparent: true,
      depthWrite: false,
      fog: true,
    }),
  );
  shore.position.y = 0.015;
  shore.renderOrder = 1;

  const water = new THREE.Mesh(
    pondGeometry(p, 8, 64),
    new THREE.ShaderMaterial({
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
    }),
  );
  water.position.y = 0.035;
  water.renderOrder = 2;
  group.add(shore, water);
  return group;
}
