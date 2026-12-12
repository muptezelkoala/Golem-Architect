import * as THREE from 'three';
import { withCloudShadows } from './atmosphere';

/**
 * Ground material: grass texture x large-scale tint (vertex colors), plus the
 * per-vertex surface mask `aSurf` = (dirt road, muddy bank) blended in the
 * fragment shader with a ragged, noisy edge so roads don't look stamped.
 */
export function createTerrainMaterial(tex: THREE.Texture): THREE.MeshLambertMaterial {
  const mat = new THREE.MeshLambertMaterial({ map: tex, vertexColors: true });
  const dirt = new THREE.Color('#cdb88f');
  const mud = new THREE.Color('#a39a78');
  mat.onBeforeCompile = (sh) => {
    sh.uniforms.uDirt = { value: dirt };
    sh.uniforms.uMud = { value: mud };
    sh.vertexShader = sh.vertexShader
      .replace('#include <common>', '#include <common>\nattribute vec2 aSurf;\nvarying vec2 vSurf;\nvarying vec2 vTerrXZ;')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\nvSurf = aSurf;\nvTerrXZ = position.xz;');
    sh.fragmentShader = sh.fragmentShader
      .replace(
        '#include <common>',
        `#include <common>
         uniform vec3 uDirt;
         uniform vec3 uMud;
         varying vec2 vSurf;
         varying vec2 vTerrXZ;
         float tHash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
         float tNoise(vec2 p) {
           vec2 i = floor(p), f = fract(p);
           vec2 u = f * f * (3.0 - 2.0 * f);
           return mix(mix(tHash(i), tHash(i + vec2(1, 0)), u.x), mix(tHash(i + vec2(0, 1)), tHash(i + vec2(1, 1)), u.x), u.y);
         }`,
      )
      .replace(
        '#include <color_fragment>',
        `#include <color_fragment>
         if (vSurf.x > 0.01 || vSurf.y > 0.01) {
           float n = tNoise(vTerrXZ * 1.9);
           float grain = tNoise(vTerrXZ * 7.0);
           float p = smoothstep(0.42, 0.58, vSurf.x + (n - 0.5) * 0.34);
           vec3 road = uDirt * (0.9 + grain * 0.16 + n * 0.06);
           float m = smoothstep(0.38, 0.7, vSurf.y + (n - 0.5) * 0.3) * 0.85;
           diffuseColor.rgb = mix(diffuseColor.rgb, uMud * (0.92 + grain * 0.14), m);
           diffuseColor.rgb = mix(diffuseColor.rgb, road, p);
         }`,
      );
  };
  withCloudShadows(mat, 'ground');
  mat.customProgramCacheKey = () => 'terrain-ground';
  return mat;
}
