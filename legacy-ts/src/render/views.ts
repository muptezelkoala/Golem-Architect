import * as THREE from 'three';
import { models } from '../assets/ModelLibrary';
import { ENEMIES, type Loadout } from '../sim/data';
import type { Entity } from '../sim/entity';
import type { SimEvent } from '../sim/events';
import { TICK_RATE } from '../sim/constants';
import { CORPSE } from './renderConfig';
import type { ParticlePool } from './fx/Particles';
import { GolemModel } from './golem/GolemModel';
import { glowTexture } from './golem/materials';

/** Shared services views can use for effects. */
export interface FxContext {
  add: ParticlePool; // additive (sparks, embers, magic)
  norm: ParticlePool; // normal blending (dust, debris)
  /** 0 = low, 1 = medium, 2 = high */
  level: number;
  /** Player position this frame (animation LOD). */
  focus: THREE.Vector3;
}

export interface View {
  readonly root: THREE.Object3D;
  /** Called after every simulation tick with the entity's fresh state. */
  sync(e: Entity): void;
  /** Called every frame after the root got its interpolated pose. */
  update(dt: number): void;
  onEvent(ev: SimEvent): void;
  /** Prepare for reuse from the pool. */
  reset(): void;
}

// ---------------------------------------------------------------------------

export class PlayerView implements View {
  readonly root = new THREE.Group();
  readonly golem: GolemModel;
  private moving = false;
  private dashing = false;
  private emitAcc = 0;
  private emitPts: THREE.Vector3[] = [];

  constructor(loadout: Loadout, private fx: FxContext) {
    this.golem = new GolemModel(loadout);
    this.root.add(this.golem.root);
  }

  sync(e: Entity): void {
    this.moving = e.move.dir.x !== 0 || e.move.dir.z !== 0;
    this.dashing = e.dodge.activeTicks > 0;
  }

  update(dt: number): void {
    this.golem.update(dt, { moving: this.moving, dashing: this.dashing });
    if (this.golem.takeShatter()) {
      // Stone dust and grit where the golem burst apart.
      const p = this.root.position;
      this.fx.norm.burst(34, { x: p.x, y: p.y + 0.8, z: p.z, speed: 3.2, up: 3.5, life: 1.1, size: 0.3, color: 0x9a968f, gravity: -10, endSize: 0.5, spread: 0.9 });
      this.fx.norm.burst(18, { x: p.x, y: p.y + 0.5, z: p.z, speed: 1.8, up: 0.8, life: 1.5, size: 1.0, color: 0xb9b2a6, gravity: 0.3, endSize: 2.4, spread: 1.2 });
      this.fx.add.burst(14, { x: p.x, y: p.y + 1.0, z: p.z, speed: 3.5, up: 3, life: 0.7, size: 0.22, color: 0x7fd8ff, gravity: -6 });
    }
    // Legendary limbs shed golden embers.
    if (this.golem.hasLegendary && this.fx.level > 0) {
      this.emitAcc += dt * (this.fx.level === 2 ? 14 : 7);
      if (this.emitAcc >= 1) {
        this.root.updateMatrixWorld(true);
        const n = this.golem.legendaryEmitters(this.emitPts);
        while (this.emitAcc >= 1 && n > 0) {
          this.emitAcc -= 1;
          const p = this.emitPts[Math.floor(Math.random() * n)];
          this.fx.add.emit({
            x: p.x + (Math.random() - 0.5) * 0.3,
            y: p.y,
            z: p.z + (Math.random() - 0.5) * 0.3,
            vx: (Math.random() - 0.5) * 0.3,
            vy: 0.8 + Math.random() * 0.8,
            vz: (Math.random() - 0.5) * 0.3,
            life: 0.9 + Math.random() * 0.6,
            size: 0.12,
            color: 0xffc23d,
            drag: 0.5,
          });
        }
      }
    }
    if (this.dashing && this.fx.level > 0) {
      const p = this.root.position;
      this.fx.norm.emit({ x: p.x, y: p.y + 0.15, z: p.z, vx: 0, vy: 0.4, vz: 0, life: 0.45, size: 0.5, color: 0x8a8070, endSize: 1.6 });
    }
  }

  onEvent(ev: SimEvent): void {
    switch (ev.type) {
      case 'windup':
        this.golem.playAttack();
        break;
      case 'skill':
        if (ev.kind === 'headbutt') this.golem.playAttack();
        else if (ev.kind === 'dustField') this.golem.flash();
        else this.golem.playSlam();
        break;
      case 'damage':
        this.golem.flash();
        break;
      case 'death':
        this.golem.die();
        break;
      case 'respawn':
        this.golem.revive();
        break;
    }
  }

  reset(): void {
    this.golem.revive();
  }
}

// ---------------------------------------------------------------------------

const ANIM_FALLBACK = { idle: 'Idle', walk: 'Walking_D_Skeletons', attack: '1H_Melee_Attack_Chop', hit: 'Hit_A', death: 'Death_C_Skeletons', spawn: 'Spawn_Ground_Skeletons' };

/** Enemies farther than this from the golem are not drawn or animated (view corner ~17 u). */
const ENEMY_CULL = 26;
const ENEMY_CULL_LOW = 21;

/** Animated skeleton enemy (KayKit GLB) with hit flash, death and spawn. */
export class EnemyView implements View {
  readonly root = new THREE.Group();
  private readonly model: THREE.Object3D;
  private readonly mixer: THREE.AnimationMixer;
  private readonly actions = new Map<string, THREE.AnimationAction>();
  private flash = 0;
  private readonly flashParts: { mesh: THREE.Mesh; base: THREE.Material; hot: THREE.Material }[] = [];
  private shownFlash = 0;
  /** Desired looping animation (idle / walk). */
  private baseKey: 'idle' | 'walk' = 'idle';
  /** The action currently shown at full weight. */
  private current: THREE.AnimationAction | null = null;
  private oneShot: THREE.AnimationAction | null = null;
  private walkSpeed = 1;
  /** Knockdown pose: 0 standing .. 1 lying (Aşama 13). */
  private down = 0;
  private downTarget = 0;
  private flashT = 0;
  private deadT = -1;
  /** Set by EntityViews (render.json corpse.maxDrawn): this corpse is over the cap. */
  corpseHidden = false;
  private names: typeof ANIM_FALLBACK;
  private frameN = 0;
  private acc = 0;

  constructor(private defId: string, private fx: FxContext) {
    const def = ENEMIES[defId];
    this.names = { ...ANIM_FALLBACK, ...(def as unknown as { anims?: Partial<typeof ANIM_FALLBACK> }).anims };
    this.model = (fx.level === 0 ? models.cloneCharacter(`${def.visual}_lo`) : null) ?? models.cloneCharacter(def.visual) ?? new THREE.Mesh(new THREE.BoxGeometry(0.6, 1.6, 0.6), new THREE.MeshLambertMaterial({ color: 0xaa4444 }));
    this.model.scale.setScalar(def.scale * 0.72);
    this.root.add(this.model);
    this.model.updateMatrixWorld(true);
    this.model.traverse((o) => {
      const m = o as THREE.Mesh;
      if (!m.isMesh) return;
      const base = m.material as THREE.Material;
      const hot = base.userData.flashMat as THREE.Material | undefined;
      if (hot) this.flashParts.push({ mesh: m, base, hot });
      const sk = m as THREE.SkinnedMesh;
      if (sk.isSkinnedMesh) {
        // Bind-pose bounds + generous margin so attacks/deaths never pop out.
        sk.computeBoundingSphere();
        sk.boundingSphere!.radius *= 1.6;
      }
    });
    this.mixer = new THREE.AnimationMixer(this.model);
    for (const [key, clipName] of Object.entries(this.names)) {
      const clip = models.clips.get(clipName);
      if (!clip) continue;
      const a = this.mixer.clipAction(clip);
      if (key !== 'idle' && key !== 'walk') {
        a.setLoop(THREE.LoopOnce, 1);
        a.clampWhenFinished = true; // hold the last pose until we cross-fade away
      }
      this.actions.set(key, a);
    }
    // Bind every clip once now: the first play of a clip resolves ~60 bone tracks, which used to
    // happen on the first swing / hit / death of each view, in the middle of a fight.
    for (const a of this.actions.values()) a.play();
    this.mixer.update(0);
    this.mixer.stopAllAction();
    // Walk cycle speed follows the enemy's movement speed (less foot sliding).
    this.walkSpeed = def.speed / 3;
    this.mixer.addEventListener('finished', (e) => {
      if (e.action === this.oneShot && this.deadT < 0) this.endOneShot(0.15);
    });
    this.reset();
  }

  /**
   * Cross-fade so the weights always sum to 1. (If they dip below 1 the rig
   * blends toward its rest pose, which for these models is lying down.)
   */
  private go(a: THREE.AnimationAction, fade: number, speed = 1): void {
    if (a === this.current) return;
    a.reset();
    a.setEffectiveTimeScale(speed);
    a.setEffectiveWeight(1);
    a.play();
    if (this.current && fade > 0) this.current.crossFadeTo(a, fade, false);
    else this.current?.stop();
    this.current = a;
  }

  private goBase(fade: number): void {
    const a = this.actions.get(this.baseKey);
    if (a) this.go(a, fade, this.baseKey === 'walk' ? this.walkSpeed : 1);
  }

  private endOneShot(fade: number): void {
    this.oneShot = null;
    this.goBase(fade);
  }

  private play(key: string, speed = 1, fade = 0.08): void {
    const a = this.actions.get(key);
    if (!a) return;
    if (a === this.current) this.current = null; // restart the same clip
    this.go(a, fade, speed);
    this.oneShot = a;
  }

  sync(e: Entity): void {
    if (e.deadTicks > 0) return;
    // The sim decides when the spawn is over; cut the clip there.
    if (e.spawnTicks === 0 && this.oneShot === this.actions.get('spawn')) this.endOneShot(0.2);
    if (e.spawnTicks > 0) return;
    // Aşama 13: knocked down -> lying on its side (eased in update()).
    this.downTarget = (e.status?.down ?? 0) > 0 ? 1 : 0;
    const moving = e.move.dir.x !== 0 || e.move.dir.z !== 0;
    const key = moving && e.attack.windupTicks === 0 ? 'walk' : 'idle';
    if (key !== this.baseKey) {
      this.baseKey = key;
      if (!this.oneShot) this.goBase(0.2);
    }
  }

  onEvent(ev: SimEvent): void {
    switch (ev.type) {
      case 'spawn': {
        // Squeeze the rise-from-the-grave clip into the sim's spawn time.
        const a = this.actions.get('spawn');
        if (a) this.play('spawn', a.getClip().duration / 1.0, 0);
        if (this.fx.level > 0) {
          const p = this.root.position;
          this.fx.norm.burst(8, { x: p.x, y: p.y + 0.1, z: p.z, speed: 1.5, up: 1, life: 0.6, size: 0.5, color: 0x5a5040, gravity: -2, endSize: 1.5 });
        }
        break;
      }
      case 'windup': {
        // Time the swing so its impact (~45% into the clip) matches the hit tick.
        const a = this.actions.get('attack');
        const secs = ev.ticks / TICK_RATE;
        const speed = a ? THREE.MathUtils.clamp((a.getClip().duration * 0.45) / secs, 0.5, 2.5) : 1;
        this.play('attack', speed);
        break;
      }
      case 'damage':
        this.flashT = 0.12;
        if (!this.oneShot || this.oneShot === this.actions.get('hit')) this.play('hit', 1.6, 0.05);
        break;
      case 'death':
        this.deadT = 0;
        this.play('death', 1.2, 0.1);
        break;
    }
  }

  /** Seconds since death (-1 alive). */
  get deadAge(): number {
    return this.deadT;
  }

  update(dt: number): void {
    // Animation LOD: full rate near the golem, every 2nd / 4th frame further
    // out (they are small on screen), and half of that again on Low quality.
    const d = this.root.position.distanceTo(this.fx.focus);
    // Far outside the camera view (the view corner is ~17 u away): no draw call, no skinning,
    // no animation. A long hidden stretch is caught up in one short step when it comes back.
    // Aşama 14: corpses are drawn only CORPSE.visibleSec (the sim keeps them 2 s) and at most CORPSE.maxDrawn at once.
    const hide = d > (this.fx.level === 0 ? ENEMY_CULL_LOW : ENEMY_CULL) || this.corpseHidden || this.deadT >= CORPSE.visibleSec;
    this.root.visible = !hide;
    if (hide) {
      this.acc = Math.min(this.acc + dt, 0.5);
      this.flash = this.flashT > 0 ? 1 : 0;
      this.flashT = Math.max(0, this.flashT - dt);
      if (this.deadT >= 0) this.deadT += dt;
      return;
    }
    let every = d < 9 ? 1 : d < 14 ? 2 : 4;
    if (this.fx.level === 0) every *= 2;
    if (this.oneShot && d < 14) every = Math.min(every, 2); // keep swings readable
    this.acc += dt;
    if (++this.frameN >= every) {
      this.frameN = 0;
      this.mixer.update(this.acc);
      this.acc = 0;
    }
    // Show first, then count down: a hit always gets at least one lit frame,
    // even when a frame takes longer than the flash itself.
    this.flash = this.flashT > 0 ? 1 : 0;
    this.applyFlash();
    this.flashT = Math.max(0, this.flashT - dt);
    if (this.down !== this.downTarget) {
      this.down += Math.sign(this.downTarget - this.down) * Math.min(Math.abs(this.downTarget - this.down), dt * 6);
      this.model.rotation.z = this.down * 1.35;
    }
    if (this.deadT >= 0) {
      this.deadT += dt;
      // After the fall, sink into the ground (the last sinkSec before it is hidden).
      const t0 = CORPSE.visibleSec - CORPSE.sinkSec;
      if (this.deadT > t0) this.model.position.y = -((this.deadT - t0) / CORPSE.sinkSec) * 0.5;
    }
  }

  reset(): void {
    this.mixer.stopAllAction();
    this.oneShot = null;
    this.current = null;
    this.baseKey = 'idle';
    this.deadT = -1;
    this.corpseHidden = false;
    this.flashT = 0;
    this.flash = 0;
    this.applyFlash();
    this.model.position.y = 0;
    this.down = this.downTarget = 0;
    this.model.rotation.z = 0;
    this.goBase(0);
  }

  private applyFlash(): void {
    if (this.flash === this.shownFlash) return;
    this.shownFlash = this.flash;
    for (const p of this.flashParts) p.mesh.material = this.flash ? p.hot : p.base;
  }

  get kind(): string {
    return this.defId;
  }
}

// ---------------------------------------------------------------------------

const orbGeo = new THREE.IcosahedronGeometry(0.22, 0);
const orbMat = new THREE.MeshBasicMaterial({ color: 0xe2a6ff });

export class ProjectileView implements View {
  readonly root = new THREE.Group();
  private glow: THREE.Sprite;
  private t = 0;

  constructor(private fx: FxContext) {
    const core = new THREE.Mesh(orbGeo, orbMat);
    core.position.y = 1.1;
    this.root.add(core);
    this.glow = new THREE.Sprite(
      new THREE.SpriteMaterial({ map: glowTexture(), color: 0xb54dff, blending: THREE.AdditiveBlending, depthWrite: false }),
    );
    this.glow.position.y = 1.1;
    this.glow.scale.setScalar(1.3);
    this.root.add(this.glow);
  }

  sync(): void {}

  update(dt: number): void {
    this.t += dt;
    this.glow.scale.setScalar(1.2 + Math.sin(this.t * 20) * 0.15);
    this.root.children[0].rotation.y += dt * 8;
    if (this.fx.level > 0) {
      const p = this.root.position;
      this.fx.add.emit({ x: p.x, y: p.y + 1.1, z: p.z, vx: 0, vy: 0.2, vz: 0, life: 0.35, size: 0.35, color: 0xa040ff });
    }
  }

  onEvent(): void {}
  reset(): void {
    this.t = 0;
  }
}
