import * as THREE from 'three';
import { LIMBS_BY_ID, SLOTS, type Loadout, type Rarity, type SlotId } from '../../sim/data';
import { buildLimb, GOLEM_RIG } from './limbShapes';
import { createMaterials, glowTexture, RARITY_COLORS, type GolemMaterialSet } from './materials';

interface LimbSlot {
  pivot: THREE.Group;
  /** Rest position of the pivot (limbs float slightly apart from the body). */
  rest: THREE.Vector3;
  meshes: THREE.Object3D[];
  joint: THREE.Sprite;
  rarity: Rarity;
  emitters: THREE.Vector3[];
}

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
  private flashT = 0;
  private deathT = -1;
  private nextSide: 1 | -1 = -1;

  constructor(loadout: Loadout) {
    this.root.add(this.body);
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
    this.flashT = 0.12;
  }

  die(): void {
    this.deathT = 0;
  }

  revive(): void {
    this.deathT = -1;
    this.body.rotation.set(0, 0, 0);
    for (const slot of SLOTS) {
      const s = this.slots[slot];
      s.pivot.position.copy(s.rest);
      s.pivot.rotation.set(0, 0, 0);
    }
  }

  update(dt: number, input: GolemAnimInput): void {
    this.t += dt;
    const t = this.t;
    for (const m of this.mats.values()) m.flash.value = this.flashT > 0 ? 0.6 : 0;
    this.flashT = Math.max(0, this.flashT - dt);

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

  /** Limbs lose their bond and tumble to the ground. */
  private updateDeath(dt: number): void {
    this.deathT += dt;
    const k = Math.min(1, this.deathT / 0.9);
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
}
