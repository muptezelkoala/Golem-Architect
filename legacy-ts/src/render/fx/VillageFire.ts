import * as THREE from 'three';

/**
 * House fires of an invaded village (R2/R3, Aşama 15): flames and smoke as TWO
 * instanced quads (one draw call each, +2 at most; none once the fires are out).
 * The pool is fixed when the fire points are set (villages.json buildings
 * fires); every particle animates in the vertex shader from time + its own
 * phase (no CPU work per particle, no GC). One intensity uniform: the fires
 * die down while it falls to 0, then both meshes are hidden.
 */
const FLAMES_PER_POINT = 7;
const SMOKE_PER_POINT = 4;

const VERT = /* glsl */ `
attribute vec3 aBase;
attribute vec2 aSeed;
uniform float uTime;
uniform float uLife;
uniform float uRise;
uniform float uSize;
uniform float uGrow;
uniform float uSpread;
uniform float uIntensity;
varying vec2 vUv;
varying float vT;
void main() {
  float t = fract(uTime / uLife + aSeed.x);
  vT = t;
  vUv = uv;
  float a = aSeed.y * 6.2831;
  vec3 c = aBase + vec3(cos(a) * uSpread * (0.4 + t * 0.6), t * uRise * (0.55 + 0.45 * uIntensity), sin(a) * uSpread * (0.4 + t * 0.6));
  float size = uSize * mix(1.0, uGrow, t) * (0.35 + 0.65 * uIntensity);
  vec3 right = vec3(viewMatrix[0][0], viewMatrix[1][0], viewMatrix[2][0]);
  vec3 up = vec3(viewMatrix[0][1], viewMatrix[1][1], viewMatrix[2][1]);
  vec3 wp = c + (right * position.x + up * position.y) * size;
  gl_Position = projectionMatrix * viewMatrix * vec4(wp, 1.0);
}`;

const FRAG_FLAME = /* glsl */ `
uniform float uIntensity;
varying vec2 vUv;
varying float vT;
void main() {
  float d = length(vUv - 0.5) * 2.0;
  float a = smoothstep(1.0, 0.2, d) * (1.0 - vT) * uIntensity;
  vec3 col = mix(vec3(1.0, 0.86, 0.45), vec3(1.0, 0.55, 0.35), vT);
  gl_FragColor = vec4(col * a, a);
}`;

const FRAG_SMOKE = /* glsl */ `
uniform float uIntensity;
varying vec2 vUv;
varying float vT;
void main() {
  float d = length(vUv - 0.5) * 2.0;
  float a = smoothstep(1.0, 0.1, d) * sin(vT * 3.14159) * 0.5 * uIntensity;
  gl_FragColor = vec4(vec3(0.78, 0.76, 0.78), a);
}`;

function makeMesh(points: readonly [number, number, number][], per: number, frag: string, u: Record<string, number>, additive: boolean, time: { value: number }, intensity: { value: number }): THREE.Mesh {
  const g = new THREE.InstancedBufferGeometry();
  const quad = new THREE.PlaneGeometry(1, 1);
  g.index = quad.index;
  g.setAttribute('position', quad.getAttribute('position'));
  g.setAttribute('uv', quad.getAttribute('uv'));
  const n = points.length * per;
  const base = new Float32Array(n * 3), seed = new Float32Array(n * 2);
  let k = 0;
  for (let p = 0; p < points.length; p++)
    for (let i = 0; i < per; i++, k++) {
      base.set(points[p], k * 3);
      seed[k * 2] = (i + 0.37 * p) / per; // phases spread over the life: a steady stream
      seed[k * 2 + 1] = ((i * 0.618 + p * 0.31) % 1 + 1) % 1;
    }
  g.setAttribute('aBase', new THREE.InstancedBufferAttribute(base, 3));
  g.setAttribute('aSeed', new THREE.InstancedBufferAttribute(seed, 2));
  g.instanceCount = n;
  const mat = new THREE.ShaderMaterial({
    vertexShader: VERT,
    fragmentShader: frag,
    uniforms: { uTime: time, uIntensity: intensity, uLife: { value: u.life }, uRise: { value: u.rise }, uSize: { value: u.size }, uGrow: { value: u.grow }, uSpread: { value: u.spread } },
    transparent: true,
    depthWrite: false,
    blending: additive ? THREE.CustomBlending : THREE.NormalBlending,
    blendSrc: THREE.OneFactor,
    blendDst: THREE.OneMinusSrcAlphaFactor,
  });
  const m = new THREE.Mesh(g, mat);
  m.frustumCulled = false;
  m.renderOrder = 3;
  m.visible = false;
  return m;
}

export class VillageFire {
  readonly group = new THREE.Group();
  private readonly time = { value: 0 };
  private readonly intensity = { value: 0 };
  private flames: THREE.Mesh | null = null;
  private smoke: THREE.Mesh | null = null;

  /** World positions of the fire points (once per world). */
  set(points: readonly [number, number, number][]): void {
    for (const m of [this.flames, this.smoke]) {
      if (!m) continue;
      this.group.remove(m);
      m.geometry.dispose();
      (m.material as THREE.Material).dispose();
    }
    this.flames = this.smoke = null;
    if (!points.length) return;
    this.flames = makeMesh(points, FLAMES_PER_POINT, FRAG_FLAME, { life: 0.9, rise: 1.4, size: 0.9, grow: 0.35, spread: 0.35 }, true, this.time, this.intensity);
    this.smoke = makeMesh(points, SMOKE_PER_POINT, FRAG_SMOKE, { life: 3.6, rise: 4.5, size: 1.0, grow: 2.6, spread: 0.6 }, false, this.time, this.intensity);
    this.smoke.renderOrder = 2;
    this.group.add(this.smoke, this.flames);
  }

  /** level 0..1 (sim fire level); dt seconds. */
  update(dt: number, level: number): void {
    this.time.value = (this.time.value + dt) % 3600;
    this.intensity.value = level;
    const on = level > 0.01;
    if (this.flames) this.flames.visible = on;
    if (this.smoke) this.smoke.visible = on;
  }
}
