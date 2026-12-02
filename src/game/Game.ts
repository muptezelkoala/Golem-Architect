import { GameRenderer } from '../render/GameRenderer';
import { InputController } from '../input/InputController';
import { installLifecycle, minimizeApp } from '../platform/lifecycle';
import { isPortrait } from '../platform/screen';
import { loadSettings, saveSettings } from '../settings/Settings';
import type { Command } from '../sim/commands';
import type { EntityId } from '../sim/entity';
import { Simulation } from '../sim/Simulation';
import { World } from '../sim/World';
import { Hud } from '../ui/Hud';
import { GameLoop } from './GameLoop';

/**
 * Wires the layers together:
 *   Input --(Command)--> Simulation --(World state)--> Renderer
 * Nothing but the Simulation mutates game state.
 */
export class Game {
  private readonly settings = loadSettings();
  private readonly sim: Simulation;
  private readonly renderer: GameRenderer;
  private readonly input: InputController;
  private readonly hud: Hud;
  private readonly loop: GameLoop;
  private playerId: EntityId | null = null;

  constructor(root: HTMLElement) {
    const world = new World(20260101);
    this.sim = new Simulation(world);
    const player = world.spawn({ kind: 'player', visual: 'golem.base', x: 0, z: 0, radius: 0.6, moveSpeed: 5.5, ownerId: 0 });
    this.playerId = player.id;

    this.renderer = new GameRenderer(root, this.settings.quality);
    this.renderer.sync(world);

    this.input = new InputController({
      element: this.renderer.renderer.domElement,
      screenToGround: (x, y) => this.renderer.screenToGround(x, y),
      emit: (cmd) => this.dispatch(cmd),
      onMoveFeedback: (p) => this.renderer.marker.show(p.x, p.z),
      getControlledId: () => this.playerId,
    });

    this.hud = new Hud(root, this.settings, {
      onQuality: (q) => {
        this.renderer.setQuality(q);
        saveSettings(this.settings);
        this.renderOnce();
      },
      onToggleStats: () => saveSettings(this.settings),
      onPauseRequest: () => this.pause(),
      onResumeRequest: () => this.resume(),
    });

    this.loop = new GameLoop(
      () => this.tick(),
      (alpha, dt) => this.frame(alpha, dt),
    );

    installLifecycle({
      onPause: () => this.pause(),
      // Coming back from background: stay paused, player taps "Devam Et".
      onResume: () => this.renderOnce(),
      onBack: () => (this.hud.isPaused ? minimizeApp() : this.pause()),
    });

    const onResize = () => {
      this.renderer.resize();
      document.body.classList.toggle('portrait', isPortrait());
      if (!this.loop.isRunning) this.renderOnce();
    };
    window.addEventListener('resize', onResize);
    window.visualViewport?.addEventListener('resize', onResize);
    onResize();

    // Debug handle for the browser console (read-only use please).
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
    this.hud.frame(dt, () => `${this.renderer.drawCalls} draw · ${(this.renderer.triangles / 1000).toFixed(1)}k tri`);
  }

  private renderOnce(): void {
    this.renderer.render(1, 0, this.playerId);
  }

  start(): void {
    this.loop.start();
  }

  pause(): void {
    if (!this.loop.isRunning) return;
    this.loop.stop();
    this.input.cancel();
    this.input.enabled = false;
    this.hud.setPaused(true);
  }

  resume(): void {
    this.hud.setPaused(false);
    this.input.enabled = true;
    this.loop.start();
  }
}
