import * as THREE from 'three';

/**
 * Daylight atmosphere helpers shared by the world and the menu showroom.
 *
 * The isometric camera looks down at the ground, so the sky itself is never in
 * view during play. We sell it through soft drifting cloud shadows on the
 * ground/scenery, sky-tinted ambient light and a light haze.
 */

export const cloudUniforms = {
  uCloudTime: { value: 0 },
  /** 0 = no cloud shadows, 1 = full strength (theme + quality). */
  uCloudStrength: { value: 0.22 },
  uCloudScale: { value: 0.035 },
  uCloudWind: { value: new THREE.Vector2(0.6, 0.25) },
};

const CLOUD_GLSL = /* glsl */ `
  uniform float uCloudTime;
  uniform float uCloudStrength;
  uniform float uCloudScale;
  uniform vec2 uCloudWind;
  varying vec2 vCloudXZ;
  float cHash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
  float cNoise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(cHash(i), cHash(i + vec2(1, 0)), u.x), mix(cHash(i + vec2(0, 1)), cHash(i + vec2(1, 1)), u.x), u.y);
  }
  float cloudShade(vec2 xz) {
    if (uCloudStrength <= 0.0) return 0.0; // Low quality: skip the noise entirely
    vec2 p = xz * uCloudScale + uCloudWind * uCloudTime * 0.02;
    float n = cNoise(p) * 0.6 + cNoise(p * 2.3 + 7.1) * 0.3 + cNoise(p * 5.1 + 3.7) * 0.1;
    return smoothstep(0.5, 0.72, n) * uCloudStrength;
  }
`;

/** Adds drifting cloud shadows to a Lambert material (world-space, no textures). */
export function withCloudShadows<T extends THREE.MeshLambertMaterial>(mat: T, cacheKey: string): T {
  const prev = mat.onBeforeCompile;
  mat.onBeforeCompile = (sh, r) => {
    prev?.call(mat, sh, r);
    Object.assign(sh.uniforms, cloudUniforms);
    sh.vertexShader = sh.vertexShader
      .replace('#include <common>', '#include <common>\nvarying vec2 vCloudXZ;')
      .replace(
        '#include <project_vertex>',
        `#include <project_vertex>
         vec4 cloudWorld = vec4(transformed, 1.0);
         #ifdef USE_INSTANCING
           cloudWorld = instanceMatrix * cloudWorld;
         #endif
         vCloudXZ = (modelMatrix * cloudWorld).xz;`,
      );
    sh.fragmentShader = sh.fragmentShader
      .replace('#include <common>', `#include <common>\n${CLOUD_GLSL}`)
      .replace('#include <opaque_fragment>', 'outgoingLight *= 1.0 - cloudShade(vCloudXZ);\n#include <opaque_fragment>');
  };
  mat.customProgramCacheKey = () => `clouds-${cacheKey}`;
  return mat;
}

export interface SkyColors {
  top: string;
  horizon: string;
  bottom: string;
}

/** Gradient sky dome with a soft sun glow (used where the sky is visible). */
export function createSkyDome(c: SkyColors, sunDir: THREE.Vector3): THREE.Mesh {
  const mat = new THREE.ShaderMaterial({
    uniforms: {
      uTop: { value: new THREE.Color(c.top) },
      uHorizon: { value: new THREE.Color(c.horizon) },
      uBottom: { value: new THREE.Color(c.bottom) },
      uSun: { value: sunDir.clone().normalize() },
    },
    vertexShader: /* glsl */ `
      varying vec3 vDir;
      void main() {
        vDir = normalize(position);
        vec4 p = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
        gl_Position = p.xyww; // always at the far plane
      }`,
    fragmentShader: /* glsl */ `
      uniform vec3 uTop, uHorizon, uBottom, uSun;
      varying vec3 vDir;
      void main() {
        float h = vDir.y;
        vec3 col = h > 0.0 ? mix(uHorizon, uTop, pow(h, 0.55)) : mix(uHorizon, uBottom, pow(-h, 0.4));
        float sun = max(dot(vDir, uSun), 0.0);
        col += vec3(1.0, 0.92, 0.75) * (pow(sun, 64.0) * 0.9 + pow(sun, 6.0) * 0.18);
        gl_FragColor = vec4(col, 1.0);
        #include <colorspace_fragment>
      }`,
    side: THREE.BackSide,
    depthWrite: false,
  });
  const dome = new THREE.Mesh(new THREE.SphereGeometry(80, 24, 12), mat);
  dome.renderOrder = -10;
  dome.frustumCulled = false;
  return dome;
}
