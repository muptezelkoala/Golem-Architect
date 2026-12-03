import { decalY } from '../ground';
import * as THREE from 'three';
import type { TelegraphShape } from '../../sim/entity';

const VERT = /* glsl */ `
  varying vec2 vUv;
  void main() { vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }
`;

/**
 * Ground warning. The area is outlined immediately, then a bright fill grows
 * from the caster outwards; when the fill reaches the edge, the attack lands.
 */
const FRAG = /* glsl */ `
  uniform float uProgress;  // 0..1 windup progress
  uniform float uHalfAngle; // radians; >= PI means full circle
  uniform float uLine;      // 1 = rectangle (line attack)
  uniform float uFade;      // 1 -> 0 after the hit
  uniform float uTime;
  uniform vec3 uColor;
  varying vec2 vUv;
  void main() {
    float inside, edge, front;
    if (uLine > 0.5) {
      vec2 p = vec2(abs(vUv.x - 0.5) * 2.0, vUv.y); // x: 0 center..1 side, y: 0 start..1 end
      inside = 1.0;
      edge = max(smoothstep(0.86, 1.0, p.x), smoothstep(0.96, 1.0, p.y));
      front = step(p.y, uProgress);
    } else {
      vec2 p = vUv * 2.0 - 1.0;
      float r = length(p);
      float ang = abs(atan(p.x, p.y));
      inside = step(r, 1.0) * step(ang, uHalfAngle);
      float angEdge = uHalfAngle < 3.1 ? smoothstep(uHalfAngle - 0.06 / max(r, 0.05), uHalfAngle, ang) : 0.0;
      edge = max(smoothstep(0.93, 0.99, r), angEdge);
      front = step(r, uProgress);
      // Bright moving rim at the fill front.
      edge = max(edge, smoothstep(0.08, 0.0, abs(r - uProgress)) * 0.8);
    }
    if (inside < 0.5) discard;
    float pulse = 0.85 + 0.15 * sin(uTime * 18.0);
    // Empty area: dark, clearly bounded. Filled area: hot and bright.
    vec3 col = mix(uColor * 0.55, mix(uColor, vec3(1.0, 0.55, 0.25), 0.35), front);
    col = mix(col, vec3(1.0, 0.85, 0.7), edge * 0.5);
    float a = 0.3 + front * 0.32 + edge * 0.6 * pulse;
    a += smoothstep(0.85, 1.0, uProgress) * 0.2; // last moment flashes brighter
    gl_FragColor = vec4(col, min(a, 0.95) * uFade);
  }
`;

interface Tg {
  mesh: THREE.Mesh;
  mat: THREE.ShaderMaterial;
  ownerId: number;
  duration: number;
  t: number;
  fade: number;
  active: boolean;
}

export class Telegraphs {
  readonly group = new THREE.Group();
  private pool: Tg[] = [];
  private geo = new THREE.PlaneGeometry(1, 1);
  private time = { value: 0 };

  constructor() {
    // Plane lies flat with +V pointing toward +Z (entity forward).
    this.geo.rotateX(Math.PI / 2);
    for (let i = 0; i < 12; i++) this.make(); // a big pack winds up together: no pool growth mid-fight
  }

  private make(): Tg {
    const mat = new THREE.ShaderMaterial({
      vertexShader: VERT,
      fragmentShader: FRAG,
      uniforms: {
        uProgress: { value: 0 },
        uHalfAngle: { value: Math.PI },
        uLine: { value: 0 },
        uFade: { value: 1 },
        uTime: this.time,
        uColor: { value: new THREE.Color(0xff3b2f) },
      },
      transparent: true,
      depthWrite: false,
      side: THREE.DoubleSide,
    });
    const mesh = new THREE.Mesh(this.geo, mat);
    mesh.renderOrder = 2;
    mesh.visible = false;
    const t: Tg = { mesh, mat, ownerId: 0, duration: 1, t: 0, fade: 1, active: false };
    this.pool.push(t);
    this.group.add(mesh);
    return t;
  }

  private acquire(): Tg {
    const t = this.pool.find((p) => !p.active) ?? this.make();
    t.active = true;
    t.mesh.visible = true;
    return t;
  }

  show(ownerId: number, shape: TelegraphShape, x: number, z: number, facing: number, seconds: number, color = 0xff3b2f): void {
    const t = this.acquire();
    t.ownerId = ownerId;
    t.duration = Math.max(0.05, seconds);
    t.t = 0;
    t.fade = 1;
    const u = t.mat.uniforms;
    u.uColor.value.set(color);
    u.uProgress.value = 0;
    u.uFade.value = 1;
    t.mesh.position.set(x, decalY(x, z, shape.shape === 'line' ? shape.length * 0.5 : shape.radius), z);
    t.mesh.rotation.y = facing;
    if (shape.shape === 'line') {
      u.uLine.value = 1;
      t.mesh.scale.set(shape.width, 1, shape.length);
      // Plane is centered; shift so it starts at the caster.
      t.mesh.position.x += Math.sin(facing) * shape.length * 0.5;
      t.mesh.position.z += Math.cos(facing) * shape.length * 0.5;
    } else {
      u.uLine.value = 0;
      u.uHalfAngle.value = shape.shape === 'cone' ? (shape.angle * Math.PI) / 360 : Math.PI;
      t.mesh.scale.set(shape.radius * 2, 1, shape.radius * 2);
    }
  }

  /** The caster was interrupted -> remove its warning quickly. */
  cancel(ownerId: number): void {
    for (const t of this.pool) if (t.active && t.ownerId === ownerId && t.t < t.duration) t.t = t.duration + 0.1;
  }

  update(dt: number): void {
    this.time.value += dt;
    for (const t of this.pool) {
      if (!t.active) continue;
      t.t += dt;
      const u = t.mat.uniforms;
      u.uProgress.value = Math.min(1, t.t / t.duration);
      if (t.t > t.duration) {
        t.fade -= dt / 0.2;
        u.uFade.value = Math.max(0, t.fade);
        if (t.fade <= 0) {
          t.active = false;
          t.mesh.visible = false;
        }
      }
    }
  }

  isActive(ownerId: number): boolean {
    return this.pool.some((t) => t.active && t.ownerId === ownerId && t.t < t.duration);
  }
}

/** Expanding ring on the ground (ground slam, landings). */
export class Shockwaves {
  readonly group = new THREE.Group();
  private items: { mesh: THREE.Mesh; t: number; dur: number; radius: number }[] = [];
  private geo = new THREE.RingGeometry(0.85, 1, 40);

  constructor() {
    this.geo.rotateX(-Math.PI / 2);
    for (let i = 0; i < 6; i++) this.items.push(this.make());
  }

  private make(): { mesh: THREE.Mesh; t: number; dur: number; radius: number } {
    const mesh = new THREE.Mesh(this.geo, new THREE.MeshBasicMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending }));
    mesh.renderOrder = 3;
    mesh.visible = false;
    this.group.add(mesh);
    return { mesh, t: 1, dur: 1, radius: 1 };
  }

  spawn(x: number, z: number, radius: number, color: number, dur = 0.4): void {
    let it = this.items.find((i) => i.t >= i.dur);
    if (!it) this.items.push((it = this.make()));
    it.t = 0;
    it.dur = dur;
    it.radius = radius;
    (it.mesh.material as THREE.MeshBasicMaterial).color.set(color);
    it.mesh.position.set(x, decalY(x, z, radius, 0.06), z);
    it.mesh.visible = true;
  }

  update(dt: number): void {
    for (const it of this.items) {
      if (it.t >= it.dur) continue;
      it.t += dt;
      const k = Math.min(1, it.t / it.dur);
      const s = it.radius * (0.2 + 0.8 * (1 - (1 - k) * (1 - k)));
      it.mesh.scale.set(s, 1, s);
      (it.mesh.material as THREE.MeshBasicMaterial).opacity = 1 - k;
      if (k >= 1) it.mesh.visible = false;
    }
  }
}
