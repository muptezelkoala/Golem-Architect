import { models } from '../assets/ModelLibrary';
import { TouchInput } from '../input/TouchInput';
import { installLifecycle, minimizeApp } from '../platform/lifecycle';
import { GameRenderer } from '../render/GameRenderer';
import { Showroom } from '../render/Showroom';
import { windUniforms } from '../render/wind';
import { loadSettings, saveSettings } from '../settings/Settings';
import type { Command } from '../sim/commands';
import { TICK_RATE } from '../sim/constants';
import { DEFAULT_LOADOUT, LIMBS_BY_ID, SLOTS, STAGES, type Loadout } from '../sim/data';
import type { EntityId } from '../sim/entity';
import { Simulation } from '../sim/Simulation';
import { World } from '../sim/World';
import { Hud } from '../ui/Hud';
import { Menus, type Screen } from '../ui/Menus';
import { GameLoop } from './GameLoop';
import { deviceInfo, STRESS, StressDriver, StressMetrics } from './StressTest';

const LOADOUT_KEY = 'golem.loadout.v1';

function loadLoadout(): Loadout {
  const l = { ...DEFAULT_LOADOUT };
  try {
    const raw = localStorage.getItem(LOADOUT_KEY);
    if (raw) {
      const saved = JSON.parse(raw) as Partial<Loadout>;
      for (const s of SLOTS) if (saved[s] && LIMBS_BY_ID.get(saved[s]!)?.slot === s) l[s] = saved[s]!;
    }
  } catch {
    /* ignore */
  }
  return l;
}

type Mode = 'loading' | 'menu' | 'playing' | 'paused' | 'ended';

/**
 * Wires the layers together:
 *   TouchInput --(Command)--> Simulation --(World state + events)--> Renderer / HUD
 * Nothing but the Simulation mutates game state.
 */
export class Game {
  private readonly settings = loadSettings();
  private readonly loadout = loadLoadout();
  private sim: Simulation | null = null;
  private renderer!: GameRenderer;
  private input!: TouchInput;
  private hud!: Hud;
  private readonly menus: Menus;
  private loop!: GameLoop;
  private mode: Mode = 'loading';
  private playerId: EntityId | null = null;
  private stageId = STAGES[0].id;
  private endTimer = -1;
  private runTicks = 0;
  private kills = 0;
  private frames = 0;
  private statAcc = 0;
  private menuRaf = 0;
  /** Temporary stress test run (2a decision gate). */
  private stress: { driver: StressDriver; metrics: StressMetrics; uiAcc: number } | null = null;
  private menuLast = 0;

  constructor(private readonly root: HTMLElement) {
    this.menus = new Menus(root, this.settings, this.loadout, {
      onPlayStage: (id) => this.startStage(id),
      onResume: () => this.resume(),
      onMainMenu: () => this.toMainMenu(),
      onRetry: () => this.startStage(this.stageId),
      onStress: () => this.startStress(),
      onQuality: (q) => {
        this.renderer?.setQuality(q);
        if (this.sim) this.renderer.warmup(); // shadow on/off changes shader variants
        if (this.mode === 'paused') this.renderOnce();
      },
      onSettingsChanged: () => {
        saveSettings(this.settings);
        if (this.loop) this.loop.cap30 = this.settings.fps30;
        if (this.hud) this.hud.stats.style.display = this.settings.showStats ? '' : 'none';
      },
      onEquip: (slot, id) => {
        this.renderer?.showroom?.setLimb(slot, id);
        try {
          localStorage.setItem(LOADOUT_KEY, JSON.stringify(this.loadout));
        } catch {
          /* ignore */
        }
      },
      onScreen: (s) => this.onScreen(s),
    });
  }

  async init(): Promise<void> {
    await models.load((k) => this.menus.setLoading(k));

    this.renderer = new GameRenderer(this.root, this.settings.quality);
    this.renderer.showroom = new Showroom(this.loadout);
    this.hud = new Hud(this.root, () => this.pause());
    this.root.appendChild(document.getElementById('menus')!); // keep menus above canvas + HUD
    this.hud.stats.style.display = this.settings.showStats ? '' : 'none';
    this.input = new TouchInput(this.hud.root, (cmd) => this.dispatch(cmd), () => this.playerId);
    this.input.enabled = false;

    this.loop = new GameLoop(
      () => this.tick(),
      (alpha, dt) => this.frame(alpha, dt),
    );
    this.loop.cap30 = this.settings.fps30;

    installLifecycle({
      onPause: () => {
        if (this.mode === 'playing') this.pause();
        this.stopMenuLoop();
      },
      onResume: () => {
        if (this.mode === 'menu') this.startMenuLoop();
        else this.renderOnce();
      },
      onBack: () => this.onBack(),
    });

    const onResize = () => {
      this.renderer.resize();
      if (this.mode === 'paused' || this.mode === 'ended') this.renderOnce();
    };
    window.addEventListener('resize', onResize);
    onResize();
    this.installShowroomDrag();

    // Debug handle for tests / console.
    const self = this;
    (window as unknown as { golem: unknown }).golem = {
      game: this,
      wind: windUniforms,
      get sim() {
        return self.sim;
      },
    };
    this.toMainMenu();
  }

  // ------------------------------------------------------------------ flow

  private startStage(id: string): void {
    const def = STAGES.find((s) => s.id === id);
    if (!def || def.locked) return;
    this.stageId = id;
    const world = new World((Date.now() & 0x7fffffff) | 1);
    const p = world.spawnPlayer(this.loadout);
    this.playerId = p.id;
    world.startStage(id);
    this.sim = new Simulation(world);
    this.renderer.setTheme(def.theme, null);
    this.stress = null;
    this.hud.setStress(null);
    this.renderer.startRun(this.loadout);
    this.renderer.sync(world);
    this.renderer.warmup(); // compile shaders + upload meshes before the first frame
    this.runTicks = 0;
    this.kills = 0;
    this.endTimer = -1;
    this.input.resetState();
    this.hud.setWave(-1, def.waves.length, 0);
    this.hud.showBanner(def.name, 'Bütün dalgaları temizle');
    this.stopMenuLoop();
    this.menus.show('none');
    this.mode = 'paused';
    this.resume();
  }

  /** Worst-case benchmark: dense streamed decor, 32 enemies, auto-run, 2 minutes. */
  private startStress(): void {
    const world = new World(424242);
    const p = world.spawnPlayer(this.loadout);
    this.playerId = p.id;
    this.sim = new Simulation(world);
    this.renderer.setTheme('meadow', STRESS.stream);
    this.renderer.startRun(this.loadout);
    this.renderer.sync(world);
    this.renderer.warmup(); // compile shaders + upload meshes before the first frame
    this.runTicks = 0;
    this.kills = 0;
    this.endTimer = -1;
    this.input.resetState();
    this.hud.setWave(-1, 0, 0);
    this.hud.showBanner('Stres Testi', '2 dakika · dokunmana gerek yok');
    this.stress = { driver: new StressDriver(p.id), metrics: new StressMetrics(this.settings.fps30 ? STRESS.hitchMsCapped : STRESS.hitchMs), uiAcc: 0 };
    this.stopMenuLoop();
    this.menus.show('none');
    this.mode = 'paused';
    this.resume();
    this.input.enabled = false; // the bot drives; the pause button still works
  }

  private finishStress(): void {
    const st = this.stress!;
    this.mode = 'ended';
    this.loop.stop();
    this.hud.visible = false;
    const r = this.renderer;
    const report = st.metrics.report(
      {
        Kalite: { low: 'Düşük', medium: 'Orta', high: 'Yüksek' }[this.settings.quality],
        '30 FPS sınırı': this.settings.fps30 ? 'açık' : 'kapalı',
        'Düşman sayısı': STRESS.enemies,
        Sürüm: `v${__APP_VERSION__} · ${__BUILD_ID__}`,
        ...deviceInfo(r.renderer.domElement, r.renderer.getContext()),
      },
      r.streamStats,
    );
    this.menus.showReport(report.text, report.pass);
    this.renderOnce();
  }

  pause(): void {
    if (this.mode !== 'playing') return;
    this.mode = 'paused';
    this.loop.stop();
    this.input.enabled = false;
    this.dispatchStop();
    this.menus.show('pause');
    this.renderOnce();
  }

  resume(): void {
    if (this.mode !== 'paused' || !this.sim) return;
    this.menus.show('none');
    this.hud.visible = true;
    this.input.enabled = !this.stress;
    this.stress?.metrics.resetClock();
    this.mode = 'playing';
    this.loop.start();
  }

  toMainMenu(): void {
    this.loop?.stop();
    this.input && (this.input.enabled = false);
    this.hud && (this.hud.visible = false);
    this.sim = null;
    this.playerId = null;
    if (this.stress) {
      this.stress = null;
      this.hud?.setStress(null);
      this.renderer.setTheme('meadow', null); // drop the streamed stress world
    }
    this.mode = 'menu';
    this.renderer.showroom?.setLoadout(this.loadout);
    this.menus.show('main');
    this.startMenuLoop();
  }

  private endRun(win: boolean): void {
    this.mode = 'ended';
    this.loop.stop();
    this.input.enabled = false;
    this.hud.visible = false;
    const t = this.runTicks / TICK_RATE;
    const time = `${Math.floor(t / 60)}:${String(Math.floor(t % 60)).padStart(2, '0')}`;
    this.menus.showResult(win, `Süre ${time} · ${this.kills} düşman yok edildi`);
    this.renderOnce();
  }

  private onScreen(s: Screen): void {
    const sr = this.renderer?.showroom;
    if (!sr) return;
    // Character preview stands to the right of the side panels.
    sr.screenX = s === 'golem' || s === 'stages' ? 0.72 : 0.66;
    this.renderer.resize();
  }

  // ------------------------------------------------------------------ loops

  /** Single entry point for commands. In multiplayer this would also send them to the server. */
  private dispatch(cmd: Command): void {
    this.sim?.enqueue(cmd);
  }

  private dispatchStop(): void {
    if (this.playerId !== null) this.sim?.enqueue({ type: 'MoveDir', entityId: this.playerId, x: 0, z: 0 });
    this.input.resetState();
  }

  private tick(): void {
    const sim = this.sim!;
    if (this.stress) this.stress.driver.tick(sim.world, (c) => this.dispatch(c));
    else this.input.update();
    sim.step();
    this.runTicks++;
    const world = sim.world;
    this.renderer.sync(world);
    this.renderer.handleEvents(world.events, world, this.playerId);
    const def = STAGES.find((s) => s.id === this.stageId)!;
    for (const ev of world.events) {
      if (ev.type === 'wave') this.hud.showBanner(`Dalga ${ev.index + 1}`, ev.index + 1 === ev.total ? 'Son dalga!' : '');
      if (ev.type === 'death' && ev.id !== this.playerId) this.kills++;
      if (ev.type === 'stageClear') {
        this.hud.showBanner('Zafer!', 'Stage temizlendi');
        this.endTimer = TICK_RATE * 2;
      }
      if (ev.type === 'playerDied') {
        this.input.enabled = false;
        this.endTimer = Math.round(TICK_RATE * 2.2);
      }
    }
    let alive = 0;
    for (const e of world.entities.values()) if (e.kind === 'enemy' && e.deadTicks === 0) alive++;
    const st = world.stage;
    if (st) this.hud.setWave(st.wave, def.waves.length, alive + st.pending.length);
    if (this.endTimer > 0 && --this.endTimer === 0) this.endRun(!!st?.cleared && !this.isPlayerDead());
  }

  private isPlayerDead(): boolean {
    const p = this.playerId !== null ? this.sim?.world.get(this.playerId) : undefined;
    return !p || p.deadTicks > 0;
  }

  private frame(alpha: number, dt: number): void {
    this.renderer.render(alpha, dt, this.playerId);
    this.updateHud(dt);
    const st = this.stress;
    if (st) {
      const r = this.renderer;
      st.metrics.frame(r.drawCalls, r.triangles);
      st.uiAcc += dt;
      if (st.uiAcc >= 0.25) {
        st.uiAcc = 0;
        const m = st.metrics;
        this.hud.setStress({
          left: Math.max(0, STRESS.durationSec - m.seconds),
          fps: m.instFps,
          avg: m.avgFps,
          min: m.minFps,
          hitches: m.hitches,
          quality: { low: 'Düşük', medium: 'Orta', high: 'Yüksek' }[this.settings.quality] + (this.settings.fps30 ? ' · 30 FPS sınırı' : ''),
          chunkMs: r.streamStats?.lastMs ?? 0,
        });
      }
      if (st.metrics.seconds >= STRESS.durationSec) this.finishStress();
    }
    if (this.settings.showStats) {
      this.frames++;
      this.statAcc += dt;
      if (this.statAcc >= 0.5) {
        const r = this.renderer;
        this.hud.stats.textContent = `${Math.round(this.frames / this.statAcc)} FPS · ${r.drawCalls} draw · ${(r.triangles / 1000).toFixed(1)}k tri`;
        this.frames = 0;
        this.statAcc = 0;
      }
    }
  }

  /** HUD reads (never writes) simulation state. */
  private updateHud(dt: number): void {
    const p = this.playerId !== null ? this.sim?.world.get(this.playerId) : undefined;
    this.hud.update(dt);
    if (!p) return;
    this.hud.setHp(p.hp, p.maxHp, dt);
    const b = this.input.buttons;
    const d = p.dodge;
    b.set('dodge', { locked: false, cooldown: d.cooldownTicks / d.cooldownTotal, seconds: d.cooldownTicks / TICK_RATE });
    const a = p.attack;
    b.set('attack', { locked: false, cooldown: a.cooldownTicks / a.cooldownTotal, seconds: 0 });
    const s = p.skills[0];
    if (s) b.set('skill1', { locked: false, cooldown: s.cooldownTicks / s.cooldownTotal, seconds: s.cooldownTicks / TICK_RATE });
    for (const id of ['skill2', 'skill3', 'skill4'] as const) b.set(id, { locked: true, cooldown: 0, seconds: 0 });
  }

  private renderOnce(): void {
    if (this.sim) this.renderer.render(1, 0, this.playerId);
  }

  private startMenuLoop(): void {
    if (this.menuRaf) return;
    this.menuLast = performance.now();
    const step = (now: number) => {
      const dt = Math.min(0.1, (now - this.menuLast) / 1000);
      this.menuLast = now;
      if (this.mode === 'menu') this.renderer.renderShowroom(dt);
      this.menuRaf = requestAnimationFrame(step);
    };
    this.menuRaf = requestAnimationFrame(step);
  }

  private stopMenuLoop(): void {
    cancelAnimationFrame(this.menuRaf);
    this.menuRaf = 0;
  }

  /** Drag on the empty part of the menu to spin the golem. */
  private installShowroomDrag(): void {
    let lastX: number | null = null;
    const el = document.getElementById('menus')!;
    el.addEventListener('pointerdown', (e) => {
      if (this.mode !== 'menu' || (e.target as HTMLElement).closest('.side-panel, .panel')) return;
      lastX = e.clientX;
    });
    el.addEventListener('pointermove', (e) => {
      if (lastX === null) return;
      this.renderer.showroom?.rotateBy((e.clientX - lastX) * 0.012);
      lastX = e.clientX;
    });
    const up = () => (lastX = null);
    el.addEventListener('pointerup', up);
    el.addEventListener('pointercancel', up);
  }

  /** Android back button. */
  private onBack(): void {
    if (this.mode === 'playing') return this.pause();
    if (this.menus.goBack()) return;
    switch (this.menus.current) {
      case 'pause':
        this.resume();
        break;
      case 'result':
      case 'report':
        this.toMainMenu();
        break;
      case 'main':
        minimizeApp();
        break;
    }
  }
}
