import { NpcViews } from './NpcViews';
import { ZoneRing } from './ZoneRing';
import * as THREE from 'three';
import { Pickups } from './Pickups';
import { QUALITY_PROFILES, type Quality } from '../settings/Settings';
import type { Loadout } from '../sim/data';
import type { EntityId } from '../sim/entity';
import type { SimEvent } from '../sim/events';
import type { World } from '../sim/World';
import { EntityViews } from './EntityViews';
import { Environment, THEMES } from './Environment';
import type { WorldLayout } from '../world/layout';
import { MATERIALS_BY_ID, TERRAIN, WORLD } from '../sim/data';
import { groundY } from './ground';
import { DamageNumbers } from './fx/DamageNumbers';
import { ParticlePool } from './fx/Particles';
import { Shockwaves, Telegraphs } from './fx/Telegraphs';
import { shaderTime } from './golem/materials';
import { cloudUniforms } from './atmosphere';
import { windUniforms } from './wind';
import { waterUniforms } from './Water';
import { IsoCamera } from './IsoCamera';
import { GolemModel } from './golem/GolemModel';
import { ENEMIES } from '../sim/data';
import { DynamicResolution } from './DynamicResolution';
import { Showroom } from './Showroom';
import type { FxContext } from './views';

/**
 * Read-only view of the simulation. It never mutates game state; it turns
 * World state + events into pixels, particles, shakes and numbers.
 */
export class GameRenderer {
  readonly renderer: THREE.WebGLRenderer;
  /** Village NPCs (5e): static baked models. */
  readonly npcs = new NpcViews();
  /** Safe-zone borders (5f): one mesh per village, shown near the edge. */
  readonly zoneRings = new ZoneRing();
  readonly scene = new THREE.Scene();
  readonly iso = new IsoCamera();
  readonly views: EntityViews;
  readonly telegraphs = new Telegraphs();
  readonly shockwaves = new Shockwaves();
  readonly numbers: DamageNumbers;
  readonly fx: FxContext;
  showroom: Showroom | null = null;
  private env?: Environment;
  private layout: WorldLayout | null = null;
  private themeId = '';
  private hemi: THREE.HemisphereLight;
  private sun: THREE.DirectionalLight;
  private quality: Quality = 'medium';
  private focus = new THREE.Vector3();
  private tmp = new THREE.Vector3();
  /** Smoothed ground height the camera looks at (hills don't bob the view). */
  private camY = 0;

  constructor(private readonly container: HTMLElement, quality: Quality) {
    this.renderer = new THREE.WebGLRenderer({ antialias: false, powerPreference: 'high-performance', stencil: false });
    this.renderer.outputColorSpace = THREE.SRGBColorSpace;
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.15;
    this.renderer.shadowMap.type = THREE.PCFShadowMap;
    this.renderer.domElement.id = 'game-canvas';
    container.appendChild(this.renderer.domElement);

    this.hemi = new THREE.HemisphereLight();
    this.sun = new THREE.DirectionalLight();
    const sc = this.sun.shadow.camera;
    sc.left = sc.bottom = -16;
    sc.right = sc.top = 16;
    sc.near = 1;
    sc.far = 80;
    this.sun.shadow.bias = -0.0015;
    this.scene.add(this.hemi, this.sun, this.sun.target);

    this.fx = { add: new ParticlePool(1200, true), norm: new ParticlePool(900, false), level: 1, focus: new THREE.Vector3() };
    this.scene.add(this.fx.add.points, this.fx.norm.points, this.telegraphs.group, this.shockwaves.group, this.pickups.mesh, this.npcs.group, this.zoneRings.group);
    this.views = new EntityViews(this.scene, this.fx);
    this.numbers = new DamageNumbers(container);

    this.setQuality(quality);
    this.flushResize();
  }

  /** World to show: theme (lights, ground) + pre-baked chunk layout. */
  setTheme(themeId: string, layout: WorldLayout): void {
    if (themeId === this.themeId && layout === this.layout) return;
    this.themeId = themeId;
    this.layout = layout;
    this.rebuildEnvironment();
  }

  private rebuildEnvironment(): void {
    if (this.env) {
      this.scene.remove(this.env.group);
      this.env.dispose();
    }
    if (!this.layout) return;
    const prof = QUALITY_PROFILES[this.quality];
    this.env = new Environment(this.themeId, this.layout, TERRAIN, prof.propDensity, prof.terrainSegs, WORLD.loadRadius);
    this.scene.add(this.env.group);
    const t = this.env.theme;
    this.scene.background = new THREE.Color(t.background);
    // Theme fog distances are measured from the player, the camera sits further back.
    this.scene.fog = new THREE.Fog(t.fog.color, this.iso.distance + t.fog.near, this.iso.distance + t.fog.far);
    this.hemi.color.set(t.hemi.sky);
    this.hemi.groundColor.set(t.hemi.ground);
    this.hemi.intensity = t.hemi.intensity;
    this.renderer.toneMappingExposure = t.exposure ?? 1;
    this.applyClouds();
    this.sun.color.set(t.sun.color);
    this.sun.intensity = t.sun.intensity;
    this.resize();
  }

  setQuality(q: Quality): void {
    const densityChanged = this.env && (QUALITY_PROFILES[this.quality].propDensity !== QUALITY_PROFILES[q].propDensity || QUALITY_PROFILES[this.quality].terrainSegs !== QUALITY_PROFILES[q].terrainSegs);
    this.quality = q;
    const prof = QUALITY_PROFILES[q];
    this.dynRes.setMax(Math.min(window.devicePixelRatio || 1, prof.maxPixelRatio));
    this.applyRatio(this.dynRes.ratio, 'quality');
    this.renderer.shadowMap.enabled = prof.shadows;
    this.sun.castShadow = prof.shadows;
    if (prof.shadows) {
      this.sun.shadow.mapSize.set(prof.shadowMapSize, prof.shadowMapSize);
      this.sun.shadow.map?.dispose();
      this.sun.shadow.map = null;
    }
    this.views.setBlobShadows(!prof.shadows);
    this.fx.level = prof.fxLevel;
    this.fx.add.density = this.fx.norm.density = prof.particleDensity;
    this.iso.shakeScale = prof.shake;
    // Low: gentle sway only (no gusts, flutter or golem push).
    windUniforms.uWindDetail.value = prof.fxLevel > 0 ? 1 : 0;
    waterUniforms.uWaterDetail.value = prof.fxLevel > 0 ? 1 : 0;
    windUniforms.uWindStrength.value = prof.fxLevel > 0 ? 0.11 : 0.07;
    this.applyClouds();
    if (densityChanged) this.rebuildEnvironment();
    this.scene.traverse((o) => {
      const m = (o as THREE.Mesh).material as THREE.Material | undefined;
      if (m && 'needsUpdate' in m) m.needsUpdate = true;
    });
  }

  /** Dynamic resolution (settings toggle): called once per played frame with the real frame time. */
  readonly dynRes = new DynamicResolution();

  updateDynRes(dtSec: number, targetFps: number): void {
    if (!this.dynRes.enabled) return;
    const r = this.dynRes.update(dtSec, targetFps);
    if (r !== null) this.applyRatio(r, 'dynres');
  }

  /** New run: back to full resolution with fresh windows. */
  resetDynRes(): void {
    this.dynRes.setEnabled(this.dynRes.enabled);
    this.applyRatio(this.dynRes.ratio, 'reset');
  }

  setDynRes(on: boolean): void {
    if (this.dynRes.enabled === on) return;
    this.dynRes.setEnabled(on);
    this.applyRatio(this.dynRes.ratio, 'setting');
  }

  // ---------------------------------------------------------------- resize measurement

  /** Every canvas resize (measurement: benchmark JSON). */
  onResize: ((e: ResizeRecord) => void) | null = null;
  /** A frame was drawn since the last endFrame(): a resize now clears it before it is shown. */
  private drewThisFrame = false;
  private inApply = false;

  /** Call at the end of each animation frame (after everything that may resize). */
  endFrame(): void {
    this.drewThisFrame = false;
  }

  /**
   * Resizing the canvas clears its drawing buffer. Done after the frame's draw, the
   * browser shows that cleared buffer (black flash), so every size / ratio change is
   * only queued here and applied at the start of the next render(), before drawing.
   */
  private pendingRatio: { ratio: number; source: ResizeRecord['source'] } | null = null;
  private sizeDirty = false;
  /** Frames a dynamic-resolution change has waited for a frame without chunk work. */
  private deferFrames = 0;
  private loadsSeen = 0;

  private applyRatio(ratio: number, source: ResizeRecord['source']): void {
    this.pendingRatio = { ratio, source };
  }

  /** Canvas follows the container: queued, applied before the next draw. */
  resize(): void {
    this.sizeDirty = true;
  }

  /**
   * Apply queued size / ratio changes now. A dynamic-resolution step waits (at most
   * MAX_DEFER_FRAMES) while streamed chunks are being attached this frame or were
   * attached last frame, so the two costs do not land on the same frame.
   */
  flushResize(force = true): void {
    const loads = this.env?.chunkStats?.loads ?? 0;
    const chunkBusy = (this.env?.chunks.readyCount ?? 0) > 0 || loads !== this.loadsSeen;
    this.loadsSeen = loads;
    const p = this.pendingRatio;
    if (p && (force || p.source !== 'dynres' || !chunkBusy || this.deferFrames >= MAX_DEFER_FRAMES)) {
      this.pendingRatio = null;
      this.sizeDirty = false;
      this.deferFrames = 0;
      this.inApply = true;
      const rec = this.beginResize(p.source);
      this.renderer.setPixelRatio(p.ratio);
      this.applySize();
      this.inApply = false;
      this.endResize(rec);
      return;
    }
    if (p) this.deferFrames++;
    if (this.sizeDirty) {
      this.sizeDirty = false;
      this.applySize();
    }
  }

  private beginResize(source: ResizeRecord['source']): ResizeRecord {
    const c = this.renderer.domElement;
    return {
      source,
      at: performance.now(),
      oldRatio: this.renderer.getPixelRatio(),
      newRatio: 0,
      oldW: c.width,
      oldH: c.height,
      newW: 0,
      newH: 0,
      cssW: 0,
      cssH: 0,
      ms: 0,
      afterDraw: this.drewThisFrame,
    };
  }

  private endResize(rec: ResizeRecord): void {
    const c = this.renderer.domElement;
    rec.ms = performance.now() - rec.at;
    rec.newRatio = this.renderer.getPixelRatio();
    rec.newW = c.width;
    rec.newH = c.height;
    rec.cssW = this.container.clientWidth;
    rec.cssH = this.container.clientHeight;
    if (rec.newW !== rec.oldW || rec.newH !== rec.oldH || rec.newRatio !== rec.oldRatio) this.onResize?.(rec);
  }

  /** Cloud shadows: theme strength, a bit softer on low quality. */
  private applyClouds(): void {
    const k = this.env?.theme.clouds ?? 0;
    cloudUniforms.uCloudStrength.value = this.quality === 'low' ? 0 : k;
  }

  private applySize(): void {
    const rec = this.inApply ? null : this.beginResize('viewport');
    const w = this.container.clientWidth;
    const h = this.container.clientHeight;
    this.renderer.setSize(w, h, false);
    this.iso.resize(w, h);
    this.showroom?.resize(w, h);
    const pxPerUnit = this.renderer.domElement.height / this.iso.viewHeight;
    this.fx.add.setScale(pxPerUnit);
    this.fx.norm.setScale(pxPerUnit);
    if (this.env) this.env.glowUniforms.uScale.value = pxPerUnit;
    if (rec) this.endResize(rec);
  }

  /** Fresh run: drop old views; the player golem is built from this loadout. */
  startRun(loadout: Loadout): void {
    this.views.clear();
    this.views.loadout = loadout;
  }

  /** Material stacks on the ground (step 6): one instanced mesh. */
  readonly pickups = new Pickups();

  /** Call after each simulation tick. */
  sync(world: World): void {
    this.views.sync(world);
    this.pickups.sync(world.pickups);
  }

  /** Turn simulation events into feedback. */
  handleEvents(events: readonly SimEvent[], world: World, playerId: EntityId | null): void {
    const fx = this.fx;
    for (const ev of events) {
      const gy = 'x' in ev && 'z' in ev ? groundY(ev.x as number, ev.z as number) : 0;
      this.views.dispatch(ev);
      switch (ev.type) {
        case 'damage': {
          const hurtPlayer = ev.target === playerId;
          const y = hurtPlayer ? 2.6 : 2.0;
          this.numbers.show(ev.x, gy + y, ev.z, String(ev.amount), hurtPlayer ? 'hurt' : ev.crit ? 'crit' : 'normal');
          fx.add.burst(ev.crit ? 16 : 8, {
            x: ev.x, y: gy + 1.1, z: ev.z, speed: ev.crit ? 6 : 4, up: 2.5, life: 0.35, size: ev.crit ? 0.32 : 0.22,
            color: hurtPlayer ? 0xff3b2b : ev.crit ? 0xffa21a : 0xffd27a, gravity: -14,
          });
          if (hurtPlayer) this.iso.shake(0.35);
          else if (ev.crit) this.iso.shake(0.12);
          break;
        }
        case 'death': {
          const isPlayer = ev.id === playerId;
          // Skeletons burst into bone chips and grave dust.
          fx.norm.burst(isPlayer ? 26 : 14, { x: ev.x, y: gy + 1, z: ev.z, speed: 3.5, up: 4, life: 0.9, size: 0.22, color: isPlayer ? 0x8c8a86 : 0xd9d0b8, gravity: -14, endSize: 0.8 });
          fx.norm.burst(isPlayer ? 16 : 10, { x: ev.x, y: gy + 0.4, z: ev.z, speed: 1.6, up: 0.6, life: 1.1, size: 0.8, color: 0x6b6257, gravity: 0.4, endSize: 2.2, spread: 0.8 });
          this.iso.shake(isPlayer ? 0.7 : 0.08);
          break;
        }
        case 'windup': {
          if (ev.telegraph) this.telegraphs.show(ev.id, ev.telegraph, ev.x, ev.z, ev.facing, ev.ticks / 30);
          break;
        }
        case 'strike': {
          const e = world.get(ev.id);
          if (e?.attack.telegraph && fx.level > 0) {
            const r = e.attack.telegraph.shape === 'line' ? 1 : e.attack.telegraph.radius * 0.6;
            fx.norm.burst(10, { x: e.pos.x + Math.sin(e.facing) * r, y: e.y + 0.2, z: e.pos.z + Math.cos(e.facing) * r, speed: 2.5, up: 1.5, life: 0.6, size: 0.6, color: 0x6b6257, gravity: -2, endSize: 1.8, spread: 1 });
          }
          break;
        }
        case 'skill': {
          // Existing pooled shockwave rings + particle bursts only (≤ 2 rings per skill).
          if (ev.kind === 'slowField') {
            this.shockwaves.spawn(ev.x, ev.z, ev.radius, 0xd2c6ff, 0.6);
            this.shockwaves.spawn(ev.x, ev.z, ev.radius * 0.55, 0x9c86ff, 0.45);
            fx.add.burst(fx.level > 0 ? 24 : 10, { x: ev.x, y: gy + 0.3, z: ev.z, speed: 5, up: 0.6, life: 0.7, size: 0.3, color: 0xb6a4ff, gravity: 0, spread: 1.2 });
            this.iso.shake(0.15);
            break;
          }
          if (ev.kind === 'guard') {
            this.shockwaves.spawn(ev.x, ev.z, ev.radius, 0xffe7a0, 0.5);
            fx.add.burst(fx.level > 0 ? 22 : 10, { x: ev.x, y: gy + 0.4, z: ev.z, speed: 1.2, up: 4.5, life: 0.9, size: 0.26, color: 0xffd56a, gravity: 0, spread: 1.1 });
            const e = world.get(ev.id);
            if (e && ev.heal) this.numbers.show(e.pos.x, e.y + 3.6, e.pos.z, `+${ev.heal}`, 'heal');
            break;
          }
          if (ev.kind === 'beam' && ev.tx !== undefined && ev.tz !== undefined) {
            // A line of small bursts golem -> target, a flash and one ring at the target.
            const n = fx.level > 0 ? 8 : 4;
            for (let i = 1; i <= n; i++) {
              const k = i / (n + 1);
              fx.add.burst(2, { x: ev.x + (ev.tx - ev.x) * k, y: gy + 1.4, z: ev.z + (ev.tz - ev.z) * k, speed: 0.6, up: 0.4, life: 0.35, size: 0.34, color: 0x8fd8ff, gravity: 0, spread: 0.1 });
            }
            fx.add.burst(fx.level > 0 ? 18 : 8, { x: ev.tx, y: gy + 1, z: ev.tz, speed: 4, up: 2, life: 0.5, size: 0.3, color: 0xbfeaff, gravity: 2, spread: 0.4 });
            this.shockwaves.spawn(ev.tx, ev.tz, 1.4, 0x9fe0ff, 0.3);
            this.iso.shake(0.2);
            break;
          }
          this.shockwaves.spawn(ev.x, ev.z, ev.radius, 0xfff3d6, 0.45);
          this.shockwaves.spawn(ev.x, ev.z, ev.radius * 0.6, 0xffb24a, 0.3);
          fx.norm.burst(30, { x: ev.x, y: gy + 0.2, z: ev.z, speed: 7, up: 1.2, life: 0.8, size: 0.7, color: 0x7a6e60, gravity: -1, endSize: 2, spread: 1.5 });
          fx.norm.burst(16, { x: ev.x, y: gy + 0.3, z: ev.z, speed: 4, up: 6, life: 0.9, size: 0.25, color: 0x8c8a86, gravity: -16, spread: 2 });
          this.iso.shake(0.45);
          break;
        }
        case 'drop':
          fx.add.burst(fx.level > 0 ? 10 : 5, { x: ev.x, y: gy + 0.6, z: ev.z, speed: 1.4, up: 3, life: 0.6, size: 0.2, color: materialHex(ev.material), gravity: 3, spread: 0.4 });
          break;
        case 'pickup':
          if (ev.id === playerId) {
            const m = MATERIALS_BY_ID.get(ev.material);
            const e = world.get(ev.id);
            if (e && m) this.numbers.show(e.pos.x, e.y + 3.6, e.pos.z, `+${ev.count} ${m.name}`, 'loot', '', m.color);
            if (!ev.auto) fx.add.burst(fx.level > 0 ? 8 : 4, { x: ev.x, y: gy + 0.6, z: ev.z, speed: 2, up: 2, life: 0.45, size: 0.18, color: materialHex(ev.material), gravity: 0, spread: 0.3 });
          }
          break;
        case 'materialFull':
          if (ev.id === playerId) {
            const e = world.get(ev.id);
            const m = MATERIALS_BY_ID.get(ev.material);
            if (e) this.numbers.show(e.pos.x, e.y + 3.6, e.pos.z, `${m?.name ?? ''} dolu`, 'hurt');
          }
          break;
        case 'xp':
          if (ev.id === playerId) {
            const e = world.get(ev.id);
            if (e) this.numbers.show(e.pos.x, e.y + 3.3, e.pos.z, `+${ev.amount} XP`, 'xp');
          }
          break;
        case 'levelUp': {
          // Light level-up flourish: golden rings + rising sparks around the golem.
          const e = world.get(ev.id);
          const x = e?.pos.x ?? ev.x, z = e?.pos.z ?? ev.z, y = e?.y ?? gy;
          this.shockwaves.spawn(x, z, 2.6, 0xffe6a0, 0.6);
          this.shockwaves.spawn(x, z, 1.5, 0xbfe8ff, 0.45);
          fx.add.burst(fx.level > 0 ? 34 : 16, { x, y: y + 0.4, z, speed: 2.2, up: 5.5, life: 1.1, size: 0.26, color: 0xffe08a, gravity: 2, spread: 0.9 });
          if (fx.level > 0) fx.add.burst(14, { x, y: y + 1.6, z, speed: 1.2, up: 2.5, life: 0.9, size: 0.34, color: 0xbfe8ff, gravity: 1 });
          if (ev.id === playerId) this.iso.shake(0.12);
          break;
        }
        case 'projectileHit':
          fx.add.burst(12, { x: ev.x, y: gy + 1.1, z: ev.z, speed: 4, up: 2, life: 0.4, size: 0.3, color: 0xc070ff, gravity: -6 });
          break;
        case 'dodge': {
          const e = world.get(ev.id);
          if (e) fx.norm.burst(8, { x: e.pos.x, y: e.y + 0.15, z: e.pos.z, speed: 2, up: 0.6, life: 0.5, size: 0.6, color: 0x7a7060, gravity: 0, endSize: 1.8 });
          break;
        }
      }
    }
    // Remove warnings of attackers that got interrupted or died.
    for (const e of world.entities.values()) {
      if (e.attack.telegraph && e.attack.windupTicks === 0 && this.telegraphs.isActive(e.id)) this.telegraphs.cancel(e.id);
    }
  }

  /** Jump the camera to the golem (after a respawn teleport). */
  snapCamera(): void {
    this.camY = TERRAIN.heightAt(WORLD.respawn.x, WORLD.respawn.z);
  }

  /** CPU time of the last render(): scene updates (animation, fx, camera) and the draw submission. */
  prepMs = 0;
  submitMs = 0;

  render(alpha: number, dt: number, focusId: EntityId | null): void {
    this.flushResize(false); // before anything is drawn this frame
    const t0 = performance.now();
    shaderTime.value += dt;
    if (focusId !== null) this.views.positionOf(focusId, alpha, this.fx.focus);
    this.views.update(alpha, dt);
    this.fx.add.update(dt);
    this.fx.norm.update(dt);
    this.telegraphs.update(dt);
    this.pickups.update(dt);
    this.shockwaves.update(dt);
    this.env?.update(dt);
    if (focusId !== null && this.views.positionOf(focusId, alpha, this.tmp)) {
      this.env?.chunks.update(this.tmp.x, this.tmp.z);
      this.zoneRings.update(this.tmp.x, this.tmp.z);
    }
    cloudUniforms.uCloudTime.value += dt;
    windUniforms.uWindTime.value += dt;
    waterUniforms.uWaterTime.value += dt;
    if (focusId !== null && this.views.positionOf(focusId, alpha, this.focus)) {
      this.camY += (this.focus.y - this.camY) * Math.min(1, dt * 4);
      this.iso.follow(this.focus.x, this.camY, this.focus.z, dt);
      windUniforms.uPusher.value.set(this.focus.x, this.focus.y, this.focus.z);
      // Shadow camera follows the player so shadow resolution stays focused.
      const d = this.env?.theme.sun.dir ?? [12, 25, 6];
      this.sun.position.set(this.focus.x + d[0], this.camY + d[1], this.focus.z + d[2]);
      this.sun.target.position.copy(this.focus);
      this.sun.target.updateMatrixWorld();
    } else {
      this.iso.follow(this.focus.x, this.camY, this.focus.z, dt);
    }
    const t1 = performance.now();
    this.renderer.render(this.scene, this.iso.camera);
    this.drewThisFrame = true;
    const t2 = performance.now();
    this.prepMs = t1 - t0;
    this.submitMs = t2 - t1;
    this.numbers.update(dt, this.iso.camera, this.container.clientWidth, this.container.clientHeight);
  }

  /**
   * Compile every shader program and upload the meshes a run can show
   * (each enemy type, projectile, all golem rarity materials, telegraphs,
   * shockwave, particles, hit-flash materials) while the screen is still
   * hidden. Without this the first appearance of each causes a hitch.
   */
  warmup(): void {
    const at = this.focus.clone();
    const release = this.views.prewarm(
      [
        ...Object.keys(ENEMIES).flatMap((defId) => [{ kind: 'enemy' as const, defId }, { kind: 'enemy' as const, defId, flash: true }]),
        ...[0, 1, 2, 3].map(() => ({ kind: 'projectile' as const, defId: '' })),
      ],
      at,
    );
    // A golem wearing all four rarities compiles all golem material variants.
    const golem = new GolemModel({ head: 'head_rare', chest: 'chest_epic', arm_l: 'arm_l_legendary', arm_r: 'arm_r_common', leg_l: 'leg_l_rare', leg_r: 'leg_r_epic' });
    golem.root.position.copy(at);
    this.scene.add(golem.root);
    golem.prewarmShards();
    const hidePickups = this.pickups.prewarm(at.x, at.y, at.z);
    // Every first-use path of a fight, here and not in the first fight: all telegraph shapes, damage numbers, pools.
    this.telegraphs.show(-1, { shape: 'cone', radius: 2, angle: 90 }, at.x, at.z, 0, 0.01);
    this.telegraphs.show(-2, { shape: 'circle', radius: 2 }, at.x, at.z, 0, 0.01);
    this.telegraphs.show(-3, { shape: 'line', width: 1, length: 3 }, at.x, at.z, 0, 0.01);
    this.numbers.warm();
    this.shockwaves.spawn(at.x, at.z, 1, 0xffffff, 0.01);
    this.fx.add.burst(1, { x: at.x, y: 1, z: at.z, speed: 0, life: 0.01, size: 0.1, color: 0xffffff });
    this.fx.norm.burst(1, { x: at.x, y: 1, z: at.z, speed: 0, life: 0.01, size: 0.1, color: 0xffffff });
    this.renderer.compile(this.scene, this.iso.camera);
    // A real render too: uploads geometry and builds shadow-map programs.
    this.camY = at.y;
    this.iso.follow(at.x, at.y, at.z, 0);
    this.flushResize();
    this.renderer.render(this.scene, this.iso.camera);
    this.scene.remove(golem.root);
    release();
    hidePickups();
  }

  /** Menu background: the character showroom. */
  renderShowroom(dt: number): void {
    if (!this.showroom) return;
    shaderTime.value += dt;
    this.flushResize();
    this.showroom.update(dt);
    this.renderer.render(this.showroom.scene, this.showroom.camera);
  }

  /** Screen pixel of a world point (5f: NPC markers). False when behind / outside the view. */
  screenOf(x: number, y: number, z: number, out: { x: number; y: number }): boolean {
    this.tmp.set(x, y, z).project(this.iso.camera);
    if (this.tmp.z > 1 || Math.abs(this.tmp.x) > 1.05 || Math.abs(this.tmp.y) > 1.05) return false;
    out.x = (this.tmp.x * 0.5 + 0.5) * this.container.clientWidth;
    out.y = (-this.tmp.y * 0.5 + 0.5) * this.container.clientHeight;
    return true;
  }

  /** World position of an entity this frame (for HUD anchoring). */
  screenPos(id: EntityId, out: { x: number; y: number }): boolean {
    if (!this.views.positionOf(id, 1, this.tmp)) return false;
    this.tmp.y = 2.8;
    this.tmp.project(this.iso.camera);
    out.x = (this.tmp.x * 0.5 + 0.5) * this.container.clientWidth;
    out.y = (-this.tmp.y * 0.5 + 0.5) * this.container.clientHeight;
    return true;
  }

  get themes(): string[] {
    return Object.keys(THEMES);
  }

  /** Load all chunks around a point before the first frame (hidden). */
  async primeChunks(x: number, z: number): Promise<void> {
    await this.env?.chunks.prime(x, z);
  }

  get chunkStats() {
    return this.env?.chunkStats ?? null;
  }

  /** GPU resources alive (renderer.info.memory). */
  get geometries(): number {
    return this.renderer.info.memory.geometries;
  }
  get textures(): number {
    return this.renderer.info.memory.textures;
  }
  get qualityLevel(): Quality {
    return this.quality;
  }
  get drawCalls(): number {
    return this.renderer.info.render.calls;
  }
  get triangles(): number {
    return this.renderer.info.render.triangles;
  }
}

/** One canvas resize (benchmark measurement). Sizes are drawing-buffer pixels; css = container size. */
const MAX_DEFER_FRAMES = 30;

export interface ResizeRecord {
  source: 'dynres' | 'viewport' | 'quality' | 'reset' | 'setting';
  /** performance.now() when it started. */
  at: number;
  oldRatio: number;
  newRatio: number;
  oldW: number;
  oldH: number;
  newW: number;
  newH: number;
  cssW: number;
  cssH: number;
  /** setPixelRatio + setSize (+ dependent uniform updates) on the main thread. */
  ms: number;
  /** The canvas was resized after this frame's draw: that frame is shown cleared (black). */
  afterDraw: boolean;
}

/** Material color (materials.json "#rrggbb") as a number, for particle bursts. */
const MATERIAL_HEX = new Map([...MATERIALS_BY_ID].map(([id, m]) => [id, parseInt(m.color.slice(1), 16)]));
function materialHex(id: string): number {
  return MATERIAL_HEX.get(id) ?? 0xffffff;
}
