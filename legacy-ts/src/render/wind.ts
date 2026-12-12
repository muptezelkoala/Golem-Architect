import * as THREE from 'three';

/**
 * GPU wind for static, batched decor (no extra draw calls, no CPU work per
 * plant). Each vertex carries `aWind`: how much it may move (0 = rigid, e.g.
 * trunks and houses; 1 = grass/flower tips). The sway is computed in world
 * space so every plant gets its own phase, plus slow gust waves that roll
 * across the meadow. The golem pushes nearby grass aside.
 */
export const windUniforms = {
  uWindTime: { value: 0 },
  /** Base sway amplitude (world units at weight 1). */
  uWindStrength: { value: 0.11 },
  /** 0 = low quality (simple sway only), 1 = full (gusts + push). */
  uWindDetail: { value: 1 },
  uWindDir: { value: new THREE.Vector2(0.8, 0.6).normalize() },
  /** Golem position (xz) and push radius / strength. */
  uPusher: { value: new THREE.Vector3(9999, 0, 9999) },
  uPushRadius: { value: 1.6 },
  uPushStrength: { value: 0.55 },
};

const GLSL = /* glsl */ `
  attribute float aWind;
  uniform float uWindTime;
  uniform float uWindStrength;
  uniform float uWindDetail;
  uniform vec2 uWindDir;
  uniform vec3 uPusher;
  uniform float uPushRadius;
  uniform float uPushStrength;
  float wHash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
  float wNoise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(wHash(i), wHash(i + vec2(1, 0)), u.x), mix(wHash(i + vec2(0, 1)), wHash(i + vec2(1, 1)), u.x), u.y);
  }
  vec3 windOffset(vec3 wp, float w) {
    if (w <= 0.0) return vec3(0.0);
    vec2 xz = wp.xz;
    float t = uWindTime;
    // Per-plant phase from a coarse noise field: neighbours differ, a single
    // plant moves as one piece.
    float ph = wNoise(xz * 0.7) * 6.2831;
    float sway = sin(t * 1.7 + ph) * 0.6 + sin(t * 2.9 + ph * 1.7) * 0.25;
    vec2 dir = uWindDir;
    vec2 side = vec2(-dir.y, dir.x);
    vec2 off = dir * (sway * 0.6 + 0.25) + side * sin(t * 1.3 + ph * 2.1) * 0.35;
    if (uWindDetail > 0.5) {
      // Gust front: a soft band that travels along the wind direction every
      // ~9 s, with noisy edges so it doesn't look like a straight line.
      float along = dot(xz, dir) + wNoise(xz * 0.05) * 14.0;
      float g = fract((along - t * 7.0) / 63.0);
      float gust = smoothstep(0.0, 0.12, g) * (1.0 - smoothstep(0.12, 0.34, g));
      off += dir * gust * 1.6;
      // Fine flutter on leaves / petals.
      off += vec2(sin(t * 7.0 + wp.y * 9.0 + ph), cos(t * 6.3 + wp.x * 7.0)) * 0.08;
    }
    vec3 o = vec3(off.x, 0.0, off.y) * uWindStrength * w;
    o.y = -dot(off, off) * 0.15 * uWindStrength * w; // bend, not stretch
    if (uWindDetail > 0.5 && wp.y < 1.3) {
      // The golem pushes grass and flowers aside (low vertices only).
      vec2 d = xz - uPusher.xz;
      float dist = length(d);
      float k = 1.0 - smoothstep(uPushRadius * 0.35, uPushRadius, dist);
      if (k > 0.0) {
        vec2 n = d / max(dist, 0.001);
        o.xz += n * k * uPushStrength * w;
        o.y -= k * 0.25 * uPushStrength * w * wp.y;
      }
    }
    return o;
  }
`;

/** Adds wind sway to a decor material (geometry must carry `aWind`). */
export function withWind<T extends THREE.Material>(mat: T): T {
  const prev = mat.onBeforeCompile;
  mat.onBeforeCompile = (sh, r) => {
    prev?.call(mat, sh, r);
    Object.assign(sh.uniforms, windUniforms);
    sh.vertexShader = sh.vertexShader.replace('#include <common>', `#include <common>\n${GLSL}`).replace(
      '#include <begin_vertex>',
      `#include <begin_vertex>
       {
         vec3 wWorld = (modelMatrix * vec4(transformed, 1.0)).xyz;
         vec3 wo = windOffset(wWorld, aWind);
         transformed += inverse(mat3(modelMatrix)) * wo;
       }`,
    );
  };
  const prevKey = mat.customProgramCacheKey.bind(mat);
  mat.customProgramCacheKey = () => `wind-${prevKey()}`;
  return mat;
}

/** Wind weight rules per decor id (imported models). */
export function windProfile(id: string): { kind: 'none' | 'plant' | 'bush' | 'tree'; amount: number } {
  if (/lily/.test(id)) return { kind: 'plant', amount: 0.25 }; // bob gently on the water
  if (/flower|grass|plant_flat/.test(id)) return { kind: 'plant', amount: 1 };
  if (/bush|hedge/.test(id)) return { kind: 'bush', amount: 0.45 };
  if (/tree/.test(id)) return { kind: 'tree', amount: /pine/.test(id) ? 0.35 : 0.5 };
  if (/stall/.test(id)) return { kind: 'tree', amount: 0.12 }; // cloth awnings flutter a bit
  return { kind: 'none', amount: 0 };
}

/**
 * Compute `aWind` for one model geometry (model space, y up, base at y≈0).
 * plant: grows with height. tree: only the canopy (upper part) moves.
 */
export function applyWindWeights(g: THREE.BufferGeometry, id: string): void {
  const pos = g.getAttribute('position');
  const w = new Float32Array(pos.count);
  const prof = windProfile(id);
  if (prof.kind !== 'none') {
    g.computeBoundingBox();
    const minY = g.boundingBox!.min.y;
    const h = Math.max(1e-3, g.boundingBox!.max.y - minY);
    for (let i = 0; i < pos.count; i++) {
      const t = (pos.getY(i) - minY) / h;
      let v: number;
      if (prof.kind === 'tree') v = THREE.MathUtils.smoothstep(t, 0.35, 1.0);
      else if (prof.kind === 'bush') v = THREE.MathUtils.smoothstep(t, 0.15, 1.0);
      else v = t * t;
      w[i] = v * prof.amount;
    }
  }
  g.setAttribute('aWind', new THREE.BufferAttribute(w, 1));
}
