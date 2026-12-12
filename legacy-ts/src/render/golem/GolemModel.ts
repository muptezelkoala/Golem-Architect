import * as THREE from 'three';
import { LIMBS_BY_ID, SLOTS, WORLD, type Loadout, type Rarity, type SlotId } from '../../sim/data';
import { buildLimb, GOLEM_RIG } from './limbShapes';
import { HitFlash } from './hitFlash';
import { createMaterials, glowTexture, RARITY_COLORS, STONE_COLORS, type GolemMaterialSet } from './materials';

interface LimbSlot {
  pivot: THREE.Group;
  /** Rest position of the pivot (limbs float slightly apart from the body). */
  rest: THREE.Vector3;
  meshes: THREE.Object3D[];
  joint: THREE.Sprite;
  rarity: Rarity;
  emitters: THREE.Vector3[];
}

const SHARDS = 40;
const shardGeo = new THREE.BoxGeometry(1, 1, 1);
const shardMat = new THREE.MeshLambertMaterial({ color: 0xffffff });
const _o = new THREE.Object3D();
const _c = new THREE.Color();

export interface GolemAnimInput {
  moving: boolean;
  dashing: boolean;
}

const PIVOTS: Record<SlotId, THREE.Vector3> = {
  head: GOLEM_RIG.neck,
  chest: GOLEM_RIG.chest,
  arm_l: GOLEM_RIG.shoulderL,
  arm_r: GOLEM_RIG.shoulderR,
  leg_l: GOLEM_RIG.hipL,
  leg_r: GOLEM_RIG.hipR,
};

/**
 * The player golem: six independently swappable stone limbs held together by
 * glowing energy joints. Purely visual — fed by simulation state and events.
 */
export class GolemModel {
  readonly root = new THREE.Group();
  /** Everything except the shadow; bobs/leans as a whole. */
  private readonly body = new THREE.Group();
  private readonly slots = {} as Record<SlotId, LimbSlot>;
  private readonly mats = new Map<Rarity, GolemMaterialSet>();
  private t = Math.random() * 10;
  private walk = 0;
  private walkBlend = 0;
  /** Attack animation: time since start (s), side and kind. */
  private swing = { t: 9, side: 1 as 1 | -1, slam: false };
  private readonly hit = new HitFlash();
  private deathT = -1;
  /** Stone pieces the golem breaks into (one instanced mesh, built once, reused every death). */
  private readonly shards: THREE.InstancedMesh;
  private readonly shardData = new Float32Array(SHARDS * 10); // x y z, vx vy vz, spin x y, size, spinPhase
  private shattered = false;
  private shatterFx = false;
  private nextSide: 1 | -1 = -1;

  constructor(loadout: Loadout) {
    this.root.add(this.body);
    this.shards = new THREE.InstancedMesh(shardGeo, shardMat, SHARDS);
    this.shards.visible = false;
    this.shards.frustumCulled = false;
    this.shards.castShadow = true;
    this.root.add(this.shards);
    for (const slot of SLOTS) {
      const pivot = new THREE.Group();
      pivot.position.copy(PIVOTS[slot]);
      this.body.add(pivot);
      const joint = new THREE.Sprite(
        // Normal blending: additive glows wash out to white over sunlit grass.
        new THREE.SpriteMaterial({ map: glowTexture(), blending: THREE.NormalBlending, depthWrite: false, transparent: true, opacity: 0.9 }),
      );
      joint.scale.setScalar(0.45);
      // Chest "joint" is the core glow; the others sit in the gaps.
      if (slot === 'chest') joint.position.copy(PIVOTS.chest).add(new THREE.Vector3(0, 0.14, 0.42));
      this.body.add(joint);
      this.slots[slot] = { pivot, rest: PIVOTS[slot].clone(), meshes: [], joint, rarity: 'common', emitters: [] };
      this.setLimb(slot, loadout[slot]);
    }
  }

  private materials(r: Rarity): GolemMaterialSet {
    let m = this.mats.get(r);
    if (!m) this.mats.set(r, (m = createMaterials(r)));
    return m;
  }

  /** Swap one limb's visual (equip/unequip). */
  setLimb(slot: SlotId, limbId: string): void {
    const s = this.slots[slot];
    for (const m of s.meshes) s.pivot.remove(m);
    s.meshes = [];
    const def = LIMBS_BY_ID.get(limbId);
    const rarity: Rarity = def?.rarity ?? 'common';
    const geo = buildLimb(slot, def?.visual.shape ?? 'block', def?.visual.seed ?? 1, rarity);
    const mats = this.materials(rarity);
    const add = (g: THREE.BufferGeometry | null, m: THREE.Material) => {
      if (!g) return;
      const mesh = new THREE.Mesh(g, m);
      mesh.castShadow = true;
      s.pivot.add(mesh);
      s.meshes.push(mesh);
    };
    add(geo.stone, mats.stone);
    add(geo.gold, mats.gold);
    add(geo.glow, mats.glow);
    s.rarity = rarity;
    s.emitters = geo.emitters;
    (s.joint.material as THREE.SpriteMaterial).color.set(RARITY_COLORS[rarity]);
    if (slot !== 'chest') s.joint.position.copy(PIVOTS[slot]);
  }

  /** Limb pivots of legendary parts, for ember particles. */
  legendaryEmitters(out: THREE.Vector3[]): number {
    let n = 0;
    for (const slot of SLOTS) {
      const s = this.slots[slot];
      if (s.rarity !== 'legendary') continue;
      for (const e of s.emitters) {
        if (n >= out.length) out.push(new THREE.Vector3());
        out[n++].copy(e).applyMatrix4(s.pivot.matrixWorld);
      }
    }
    return n;
  }

  get hasLegendary(): boolean {
    return SLOTS.some((s) => this.slots[s].rarity === 'legendary');
  }

  playAttack(): void {
    this.swing = { t: 0, side: this.nextSide, slam: false };
    this.nextSide = this.nextSide === 1 ? -1 : 1;
  }

  playSlam(): void {
    this.swing = { t: 0, side: 1, slam: true };
  }

  flash(): void {
    this.hit.trigger();
  }

  die(): void {
    this.deathT = 0;
    this.shattered = false;
  }

  /** True once, the frame the golem shatters (the view adds dust). */
  takeShatter(): boolean {
    const f = this.shatterFx;
    this.shatterFx = false;
    return f;
  }

  /** Show the shards once so their shader program compiles during the warm-up. */
  prewarmShards(): void {
    this.shards.visible = true;
    _o.position.set(0, 0.5, 0);
    _o.scale.setScalar(0.1);
    _o.updateMatrix();
    for (let i = 0; i < SHARDS; i++) this.shards.setMatrixAt(i, _o.matrix);
    this.shards.instanceMatrix.needsUpdate = true;
    this.shards.setColorAt(0, _c.set(0x8c8a86)); // the instanced-colour shader variant, not the plain one
  }

  revive(): void {
    this.hit.clear();
    this.deathT = -1;
    this.shattered = false;
    this.shatterFx = false;
    this.shards.visible = false;
    this.body.visible = true;
    this.body.rotation.set(0, 0, 0);
    for (const slot of SLOTS) {
      const s = this.slots[slot];
      s.pivot.position.copy(s.rest);
      s.pivot.rotation.set(0, 0, 0);
      s.pivot.visible = true;
      s.joint.visible = true;
    }
  }

  update(dt: number, input: GolemAnimInput): void {
    this.t += dt;
    const t = this.t;
    const fv = this.hit.step(dt);
    for (const m of this.mats.values()) m.flash.value = fv;

    const S = this.slots;
    if (this.deathT >= 0) {
      this.updateDeath(dt);
      return;
    }

    // Walk blend eases in/out so starts and stops don't pop.
    this.walkBlend += ((input.moving ? 1 : 0) - this.walkBlend) * Math.min(1, dt * 10);
    this.walk += dt * 8.5 * this.walkBlend;
    const w = this.walkBlend;
    const idle = 1 - w;

    // Idle: the whole golem hovers; each part floats on its own phase.
    this.body.position.y = 0.06 + Math.sin(t * 2) * 0.05 * idle + Math.abs(Math.sin(this.walk)) * 0.07 * w;
    this.body.rotation.x = input.dashing ? 0.35 : this.body.rotation.x * 0.8;
    const float = (slot: SlotId, amp: number, phase: number) => {
      const s = S[slot];
      s.pivot.position.y = s.rest.y + Math.sin(t * 2 + phase) * amp * idle;
    };
    float('head', 0.05, 1.2);
    float('chest', 0.02, 0);
    float('arm_l', 0.04, 0.6);
    float('arm_r', 0.04, 2.1);
    S.head.pivot.rotation.y = Math.sin(t * 0.7) * 0.15 * idle;

    const swing = Math.sin(this.walk) * 0.65 * w;
    S.leg_l.pivot.rotation.x = swing;
    S.leg_r.pivot.rotation.x = -swing;
    S.arm_l.pivot.rotation.x = -swing * 0.6;
    S.arm_r.pivot.rotation.x = swing * 0.6;
    S.arm_l.pivot.rotation.z = 0.08 + Math.sin(t * 1.6) * 0.05 * idle;
    S.arm_r.pivot.rotation.z = -0.08 - Math.sin(t * 1.6 + 1) * 0.05 * idle;

    this.body.rotation.y = 0;
    this.updateSwing(dt);

    // Joints pulse; they sit between body and limb pivots.
    const pulse = 0.42 + Math.sin(t * 4) * 0.06;
    for (const slot of SLOTS) {
      const s = S[slot];
      s.joint.scale.setScalar(slot === 'chest' ? pulse * 1.3 : pulse);
      if (slot !== 'chest') s.joint.position.y = s.pivot.position.y;
    }
  }

  /** Overhead arm swing (alternating arms), or a two-handed ground slam. */
  private updateSwing(dt: number): void {
    const sw = this.swing;
    sw.t += dt;
    const dur = sw.slam ? 0.55 : 0.32;
    if (sw.t > dur) return;
    const k = sw.t / dur;
    // Raise quickly (0-35%), smash down (35-55%), recover.
    const curve = k < 0.35 ? -2.6 * (k / 0.35) : k < 0.55 ? -2.6 + 3.3 * ((k - 0.35) / 0.2) : 0.7 * (1 - (k - 0.55) / 0.45);
    const arms: SlotId[] = sw.slam ? ['arm_l', 'arm_r'] : [sw.side === 1 ? 'arm_l' : 'arm_r'];
    for (const a of arms) this.slots[a].pivot.rotation.x = curve;
    this.body.rotation.x = Math.max(0, curve) * (sw.slam ? 0.25 : 0.12);
    this.body.rotation.y = sw.slam ? 0 : -sw.side * Math.sin(k * Math.PI) * 0.25;
  }

  /** Limbs lose their bond and tumble to the ground; then the golem shatters into stone pieces. */
  private updateDeath(dt: number): void {
    const D = WORLD.death;
    this.deathT += dt;
    if (this.deathT >= D.shatterAt) {
      if (!this.shattered) this.shatter();
      this.updateShards(dt, this.deathT - D.shatterAt);
      return;
    }
    const k = Math.min(1, this.deathT / D.collapse);
    for (const slot of SLOTS) {
      const s = this.slots[slot];
      const dir = slot.endsWith('_l') ? 1 : slot.endsWith('_r') ? -1 : 0;
      const groundY = slot === 'chest' ? 0.45 : slot === 'head' ? 0.25 : 0.2;
      s.pivot.position.y = THREE.MathUtils.lerp(s.rest.y, groundY, k * k);
      s.pivot.position.x = s.rest.x + dir * k * 0.5;
      s.pivot.rotation.z = dir * k * 1.3;
      s.pivot.rotation.x = (slot === 'head' ? 0.8 : 0.3) * k;
      s.joint.scale.setScalar(0.42 * (1 - k));
    }
    this.body.position.y = 0;
  }

  /** Swap the limbs for flying stone pieces (positions follow where the limbs lie). */
  private shatter(): void {
    this.shattered = true;
    this.shatterFx = true;
    this.body.visible = false;
    this.shards.visible = true;
    const d = this.shardData;
    // Pieces take the stone tint of the equipped rarities.
    const tints = SLOTS.map((s) => STONE_COLORS[this.slots[s].rarity]);
    for (let i = 0; i < SHARDS; i++) {
      const slot = this.slots[SLOTS[i % SLOTS.length]];
      const j = i * 10;
      d[j] = slot.pivot.position.x + (Math.random() - 0.5) * 0.7;
      d[j + 1] = slot.pivot.position.y + 0.1 + Math.random() * 0.5;
      d[j + 2] = slot.pivot.position.z + (Math.random() - 0.5) * 0.7;
      const a = Math.random() * Math.PI * 2;
      const sp = 1.2 + Math.random() * 3.2;
      d[j + 3] = Math.cos(a) * sp;
      d[j + 4] = 2.5 + Math.random() * 4.5;
      d[j + 5] = Math.sin(a) * sp;
      d[j + 6] = (Math.random() - 0.5) * 12;
      d[j + 7] = (Math.random() - 0.5) * 12;
      d[j + 8] = 0.1 + Math.random() * 0.2;
      d[j + 9] = Math.random() * 6;
      _c.set(tints[i % tints.length]).offsetHSL(0, 0, (Math.random() - 0.5) * 0.12);
      this.shards.setColorAt(i, _c);
    }
    if (this.shards.instanceColor) this.shards.instanceColor.needsUpdate = true;
  }

  private updateShards(dt: number, t: number): void {
    const d = this.shardData;
    // Pieces tumble, bounce a little and crumble to nothing.
    const life = 1.6;
    for (let i = 0; i < SHARDS; i++) {
      const j = i * 10;
      d[j + 4] -= 14 * dt;
      d[j] += d[j + 3] * dt;
      d[j + 1] += d[j + 4] * dt;
      d[j + 2] += d[j + 5] * dt;
      if (d[j + 1] < 0.06) {
        d[j + 1] = 0.06;
        d[j + 4] *= -0.35;
        d[j + 3] *= 0.6;
        d[j + 5] *= 0.6;
        d[j + 6] *= 0.6;
        d[j + 7] *= 0.6;
      }
      d[j + 9] += dt;
      const k = Math.min(1, Math.max(0, (t - 0.3) / life));
      _o.position.set(d[j], d[j + 1], d[j + 2]);
      _o.rotation.set(d[j + 6] * d[j + 9], d[j + 7] * d[j + 9], 0);
      _o.scale.setScalar(d[j + 8] * (1 - k * k));
      _o.updateMatrix();
      this.shards.setMatrixAt(i, _o.matrix);
    }
    this.shards.instanceMatrix.needsUpdate = true;
  }
}
