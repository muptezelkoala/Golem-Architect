import * as THREE from 'three';
import { CANOPY } from './renderConfig';

/**
 * Tree crowns between the camera and the golem / the nearest creatures are
 * punched through with an ordered dither (R6, Aşama 14). Material level only:
 * the merged decor chunks keep their single draw call, no sorting, no blending.
 * Only canopy vertices (aWind > 0, see wind.ts) higher than CANOPY.minHeight
 * above the target's feet are cut, and only when they are in front of the
 * target (view depth) and within CANOPY.radius of it on the screen plane.
 * Targets are written once per frame in view space (CANOPY_MAX at most).
 */
export const CANOPY_MAX = 9;
export const canopyUniforms = {
  /** xyz: body point in view space; w: feet world height (unused slot: w = -1e4 and far away). */
  uCutTargets: { value: Array.from({ length: CANOPY_MAX }, () => new THREE.Vector4(0, 0, 1e5, -1e4)) },
  uCutRadius: { value: CANOPY.radius },
  uCutFeather: { value: CANOPY.feather },
  uCutMinH: { value: CANOPY.minHeight },
  uCutKeep: { value: CANOPY.keep },
};

const VERT = /* glsl */ `
  varying float vCutCanopy;
  varying float vCutWorldY;
`;
const FRAG = /* glsl */ `
  #define CUT_MAX ${CANOPY_MAX}
  uniform vec4 uCutTargets[CUT_MAX];
  uniform float uCutRadius;
  uniform float uCutFeather;
  uniform float uCutMinH;
  uniform float uCutKeep;
  varying float vCutCanopy;
  varying float vCutWorldY;
  float cutBayer2(vec2 a) { return mod(a.x * 2.0 + a.y * 3.0, 4.0); }
  float cutBayer(vec2 p) {
    // 4x4 ordered dither threshold in (0, 1).
    vec2 q = mod(floor(p), 4.0);
    return (4.0 * cutBayer2(mod(q, 2.0)) + cutBayer2(floor(q * 0.5)) + 0.5) / 16.0;
  }
`;

/** Adds the canopy cut-out to the decor material (geometry must carry `aWind`). */
export function withCanopyCut<T extends THREE.Material>(mat: T): T {
  const prev = mat.onBeforeCompile;
  mat.onBeforeCompile = (sh, r) => {
    prev?.call(mat, sh, r);
    Object.assign(sh.uniforms, canopyUniforms);
    sh.vertexShader = sh.vertexShader.replace('#include <common>', `#include <common>\n${VERT}`).replace(
      '#include <project_vertex>',
      `#include <project_vertex>
       vCutCanopy = aWind;
       vCutWorldY = (modelMatrix * vec4(transformed, 1.0)).y;`,
    );
    sh.fragmentShader = sh.fragmentShader.replace('#include <common>', `#include <common>\n${FRAG}`).replace(
      '#include <clipping_planes_fragment>',
      `#include <clipping_planes_fragment>
       if (vCutCanopy > 0.02) {
         vec3 fp = -vViewPosition;
         float cut = 0.0;
         for (int i = 0; i < CUT_MAX; i++) {
           vec4 t = uCutTargets[i];
           if (fp.z <= t.z + 0.3 || vCutWorldY < t.w + uCutMinH) continue;
           float d = length(fp.xy - t.xy);
           cut = max(cut, 1.0 - smoothstep(uCutRadius - uCutFeather, uCutRadius, d));
         }
         if (cut > 0.0 && cutBayer(gl_FragCoord.xy) < cut * (1.0 - uCutKeep)) discard;
       }`,
    );
  };
  const prevKey = mat.customProgramCacheKey.bind(mat);
  mat.customProgramCacheKey = () => `canopy-${prevKey()}`;
  return mat;
}

/**
 * Per frame: world points (x, feetY, z) -> view-space targets. `pts` holds
 * x, feetY, z triples; `n` of them are used (the rest are parked far away).
 */
export function setCanopyTargets(camera: THREE.Camera, pts: Float32Array, n: number, bodyH = 1.0): void {
  const t = canopyUniforms.uCutTargets.value;
  const m = camera.matrixWorldInverse.elements;
  for (let i = 0; i < CANOPY_MAX; i++) {
    if (i >= n) {
      t[i].set(0, 0, 1e5, -1e4);
      continue;
    }
    const x = pts[i * 3], fy = pts[i * 3 + 1], z = pts[i * 3 + 2], y = fy + bodyH;
    t[i].set(m[0] * x + m[4] * y + m[8] * z + m[12], m[1] * x + m[5] * y + m[9] * z + m[13], m[2] * x + m[6] * y + m[10] * z + m[14], fy);
  }
}
