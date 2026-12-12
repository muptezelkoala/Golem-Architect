import * as THREE from 'three';

export interface ParticleSpec {
  x: number;
  y: number;
  z: number;
  vx: number;
  vy: number;
  vz: number;
  life: number;
  size: number;
  color: THREE.Color | number;
  gravity?: number;
  drag?: number;
  /** Size multiplier at end of life (default 0.3). */
  endSize?: number;
}

const VERT = /* glsl */ `
  attribute float aSize;
  attribute float aAlpha;
  attribute vec3 aColor;
  uniform float uScale;
  varying float vAlpha;
  varying vec3 vColor;
  void main() {
    vAlpha = aAlpha;
    vColor = aColor;
    vec4 mv = modelViewMatrix * vec4(position, 1.0);
    gl_Position = projectionMatrix * mv;
    gl_PointSize = aSize * uScale;
  }
`;
const FRAG = /* glsl */ `
  varying float vAlpha;
  varying vec3 vColor;
  void main() {
    vec2 d = gl_PointCoord - 0.5;
    float r = dot(d, d) * 4.0;
    if (r > 1.0) discard;
    gl_FragColor = vec4(vColor, vAlpha * (1.0 - r * r));
  }
`;

/**
 * A fixed-size particle pool drawn as a single THREE.Points (1 draw call).
 * No allocations after construction; the oldest particle is recycled when full.
 */
export class ParticlePool {
  readonly points: THREE.Points;
  private readonly max: number;
  private readonly pos: Float32Array;
  private readonly col: Float32Array;
  private readonly size: Float32Array;
  private readonly alpha: Float32Array;
  private readonly vel: Float32Array;
  private readonly life: Float32Array;
  private readonly maxLife: Float32Array;
  private readonly baseSize: Float32Array;
  private readonly endSize: Float32Array;
  private readonly grav: Float32Array;
  private readonly drag: Float32Array;
  private cursor = 0;
  private readonly uniforms = { uScale: { value: 1 } };
  private tmpColor = new THREE.Color();
  /** 0..1 – fraction of requested particles actually emitted (quality). */
  density = 1;

  constructor(max: number, additive: boolean) {
    this.max = max;
    this.pos = new Float32Array(max * 3);
    this.col = new Float32Array(max * 3);
    this.size = new Float32Array(max);
    this.alpha = new Float32Array(max);
    this.vel = new Float32Array(max * 3);
    this.life = new Float32Array(max);
    this.maxLife = new Float32Array(max);
    this.baseSize = new Float32Array(max);
    this.endSize = new Float32Array(max);
    this.grav = new Float32Array(max);
    this.drag = new Float32Array(max);
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(this.pos, 3).setUsage(THREE.DynamicDrawUsage));
    g.setAttribute('aColor', new THREE.BufferAttribute(this.col, 3).setUsage(THREE.DynamicDrawUsage));
    g.setAttribute('aSize', new THREE.BufferAttribute(this.size, 1).setUsage(THREE.DynamicDrawUsage));
    g.setAttribute('aAlpha', new THREE.BufferAttribute(this.alpha, 1).setUsage(THREE.DynamicDrawUsage));
    g.boundingSphere = new THREE.Sphere(new THREE.Vector3(), 1e6);
    const m = new THREE.ShaderMaterial({
      vertexShader: VERT,
      fragmentShader: FRAG,
      uniforms: this.uniforms,
      transparent: true,
      depthWrite: false,
      blending: additive ? THREE.AdditiveBlending : THREE.NormalBlending,
    });
    this.points = new THREE.Points(g, m);
    this.points.frustumCulled = false;
    this.points.renderOrder = 5;
  }

  /** Pixels per world unit for the orthographic camera (set on resize/zoom). */
  setScale(pxPerUnit: number): void {
    this.uniforms.uScale.value = pxPerUnit;
  }

  private dirty = false;

  emit(p: ParticleSpec): void {
    this.dirty = true;
    const i = this.cursor;
    this.cursor = (this.cursor + 1) % this.max;
    // Direct writes (no temporary arrays: bursts run many times per frame and must not make garbage).
    const j = i * 3;
    this.pos[j] = p.x;
    this.pos[j + 1] = p.y;
    this.pos[j + 2] = p.z;
    this.vel[j] = p.vx;
    this.vel[j + 1] = p.vy;
    this.vel[j + 2] = p.vz;
    const c = typeof p.color === 'number' ? this.tmpColor.set(p.color) : p.color;
    this.col[j] = c.r;
    this.col[j + 1] = c.g;
    this.col[j + 2] = c.b;
    this.life[i] = this.maxLife[i] = p.life;
    this.baseSize[i] = p.size;
    this.endSize[i] = p.endSize ?? 0.3;
    this.grav[i] = p.gravity ?? 0;
    this.drag[i] = p.drag ?? 1.5;
  }

  /** Emit n particles around a point with random velocities. */
  burst(
    n: number,
    o: { x: number; y: number; z: number; speed: number; up?: number; life: number; size: number; color: number; gravity?: number; spread?: number; endSize?: number },
  ): void {
    const count = Math.max(1, Math.round(n * this.density));
    for (let k = 0; k < count; k++) {
      const a = Math.random() * Math.PI * 2;
      const s = o.speed * (0.4 + Math.random() * 0.6);
      const sp = o.spread ?? 0.2;
      this.emit({
        x: o.x + (Math.random() - 0.5) * sp,
        y: o.y + (Math.random() - 0.5) * sp,
        z: o.z + (Math.random() - 0.5) * sp,
        vx: Math.cos(a) * s,
        vy: (o.up ?? 2) * (0.5 + Math.random()),
        vz: Math.sin(a) * s,
        life: o.life * (0.6 + Math.random() * 0.4),
        size: o.size * (0.7 + Math.random() * 0.6),
        color: o.color,
        gravity: o.gravity ?? -9,
        endSize: o.endSize,
      });
    }
  }

  private alive = 0;

  update(dt: number): void {
    if (this.alive === 0 && !this.dirty) return;
    this.dirty = false;
    let alive = 0;
    for (let i = 0; i < this.max; i++) {
      if (this.life[i] <= 0) {
        this.alpha[i] = 0;
        continue;
      }
      this.life[i] -= dt;
      alive++;
      const j = i * 3;
      const dr = Math.max(0, 1 - this.drag[i] * dt);
      this.vel[j] *= dr;
      this.vel[j + 2] *= dr;
      this.vel[j + 1] = this.vel[j + 1] * dr + this.grav[i] * dt;
      this.pos[j] += this.vel[j] * dt;
      this.pos[j + 1] += this.vel[j + 1] * dt;
      this.pos[j + 2] += this.vel[j + 2] * dt;
      if (this.pos[j + 1] < 0.03) {
        this.pos[j + 1] = 0.03;
        this.vel[j + 1] *= -0.3;
      }
      const k = Math.max(0, this.life[i] / this.maxLife[i]);
      this.alpha[i] = Math.min(1, k * 2.5);
      this.size[i] = this.baseSize[i] * (this.endSize[i] + (1 - this.endSize[i]) * k);
    }
    this.alive = alive;
    const g = this.points.geometry;
    g.attributes.position.needsUpdate = true;
    g.attributes.aColor.needsUpdate = true;
    g.attributes.aSize.needsUpdate = true;
    g.attributes.aAlpha.needsUpdate = true;
  }
}
