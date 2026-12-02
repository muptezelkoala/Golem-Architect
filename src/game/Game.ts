import { TouchInput } from '../input/TouchInput';
import { installLifecycle, minimizeApp } from '../platform/lifecycle';
import { GameRenderer } from '../render/GameRenderer';
import { loadSettings, saveSettings } from '../settings/Settings';
import type { Command } from '../sim/commands';
import { TICK_RATE } from '../sim/constants';
import type { EntityId } from '../sim/entity';
import { Simulation } from '../sim/Simulation';
import { World } from '../sim/World';
import { Menus } from '../ui/Menus';
import { GameLoop } from './GameLoop';

/**
 * Wires the layers together:
 *   TouchInput --(Command)--> Simulation --(World state)--> Renderer / HUD
 * Nothing but the Simulation mutates game state.
 */
export class Game {
  private readonly settings = loadSettings();
  private readonly sim: Simulation;
  private readonly renderer: GameRenderer;
  private readonly input: TouchInput;
  private readonly menus: Menus;
  private readonly loop: GameLoop;
  private readonly hud: HTMLElement;
  private readonly stats: HTMLElement;
  private playerId: EntityId | null = null;
  private frames = 0;
  private statAcc = 0;

  constructor(root: HTMLElement) {
    const world = new World(20260101);
    this.sim = new Simulation(world);
    const player = world.spawn({
      kind: 'player',
      visual: 'golem.base',
      x: 0,
      z: 0,
      radius: 0.6,
      moveSpeed: 5.5,
      ownerId: 0,
    });
    this.playerId = player.id;

    this.renderer = new GameRenderer(root, this.settings.quality);
    this.renderer.sync(world);

    root.insertAdjacentHTML(
      'beforeend',
      `<div id="hud"><div id="stats"></div><button id="btn-pause" aria-label="Duraklat">❚❚</button></div>`,
    );
    this.hud = root.querySelector('#hud')!;
    this.stats = root.querySelector('#stats')!;
    root.querySelector('#btn-pause')!.addEventListener('click', () => this.pause());

    this.input = new TouchInput(this.hud, (cmd) => this.dispatch(cmd), () => this.playerId);

    this.menus = new Menus(root, this.settings, {
      onPlay: () => this.resume(),
      onResume: () => this.resume(),
      onMainMenu: () => this.toMainMenu(),
      onQuality: (q) => {
        this.renderer.setQuality(q);
        this.renderOnce();
      },
      onSettingsChanged: () => {
        saveSettings(this.settings);
        this.stats.style.display = this.settings.showStats ? '' : 'none';
      },
    });
    this.stats.style.display = this.settings.showStats ? '' : 'none';

    this.loop = new GameLoop(
      () => this.tick(),
      (alpha, dt) => this.frame(alpha, dt),
    );

    installLifecycle({
      onPause: () => this.pause(),
      // Coming back from background: stay paused, the player taps "Devam Et".
      onResume: () => this.renderOnce(),
      onBack: () => this.onBack(),
    });

    const onResize = () => {
      this.renderer.resize();
      if (!this.loop.isRunning) this.renderOnce();
    };
    window.addEventListener('resize', onResize);
    onResize();

    // Debug handle for the browser console.
    (window as unknown as { golem: unknown }).golem = { sim: this.sim, game: this };
  }

  /** Single entry point for commands. In multiplayer this would also send them to the server. */
  private dispatch(cmd: Command): void {
    this.sim.enqueue(cmd);
  }

  private tick(): void {
    this.input.update();
    this.sim.step();
    this.renderer.sync(this.sim.world);
  }

  private frame(alpha: number, dt: number): void {
    this.renderer.render(alpha, dt, this.playerId);
    this.updateButtons();
    if (this.settings.showStats) {
      this.frames++;
      this.statAcc += dt;
      if (this.statAcc >= 0.5) {
        const r = this.renderer;
        this.stats.textContent = `${Math.round(this.frames / this.statAcc)} FPS · ${r.drawCalls} draw · ${(r.triangles / 1000).toFixed(1)}k tri`;
        this.frames = 0;
        this.statAcc = 0;
      }
    }
  }

  /** HUD reads (never writes) simulation state. */
  private updateButtons(): void {
    const p = this.playerId !== null ? this.sim.world.get(this.playerId) : undefined;
    if (!p) return;
    const d = p.dodge;
    this.input.buttons.set('dodge', {
      locked: false,
      cooldown: d.cooldownTotal > 0 ? d.cooldownTicks / d.cooldownTotal : 0,
      seconds: d.cooldownTicks / TICK_RATE,
    });
    // Attack & skills arrive in stage 2.
    for (const id of ['attack', 'skill1', 'skill2', 'skill3', 'skill4'] as const) {
      this.input.buttons.set(id, { locked: true, cooldown: 0, seconds: 0 });
    }
  }

  private renderOnce(): void {
    this.renderer.render(1, 0, this.playerId);
    this.updateButtons();
  }

  /** App starts on the main menu with the scene visible behind it. */
  start(): void {
    this.toMainMenu();
  }

  private stopPlaying(): void {
    this.loop.stop();
    this.input.enabled = false;
    this.dispatchStop();
  }

  private dispatchStop(): void {
    // Make sure the golem doesn't keep walking when we come back.
    if (this.playerId !== null) this.sim.enqueue({ type: 'MoveDir', entityId: this.playerId, x: 0, z: 0 });
  }

  pause(): void {
    if (!this.loop.isRunning) return;
    this.stopPlaying();
    this.hud.classList.add('hidden');
    this.menus.show('pause');
    this.renderOnce();
  }

  resume(): void {
    this.menus.show('none');
    this.hud.classList.remove('hidden');
    this.input.enabled = true;
    this.loop.start();
  }

  toMainMenu(): void {
    this.stopPlaying();
    this.hud.classList.add('hidden');
    this.menus.show('main');
    this.renderOnce();
  }

  /** Android back button. */
  private onBack(): void {
    switch (this.menus.current) {
      case 'none':
        this.pause();
        break;
      case 'pause':
        this.resume();
        break;
      case 'settings':
        this.menus.back();
        break;
      case 'main':
        minimizeApp();
        break;
    }
  }
}
