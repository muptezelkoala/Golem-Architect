import type { Quality, Settings } from '../settings/Settings';

export interface HudCallbacks {
  onQuality(q: Quality): void;
  onToggleStats(on: boolean): void;
  onPauseRequest(): void;
  onResumeRequest(): void;
}

const QUALITY_LABELS: Record<Quality, string> = { low: 'Düşük', medium: 'Orta', high: 'Yüksek' };

/** DOM overlay: stats, pause button, pause/settings panel, rotate hint. */
export class Hud {
  private stats: HTMLElement;
  private pausePanel: HTMLElement;
  private frames = 0;
  private acc = 0;

  constructor(root: HTMLElement, private settings: Settings, cb: HudCallbacks) {
    root.insertAdjacentHTML(
      'beforeend',
      `
      <div id="hud" class="safe">
        <div id="stats"></div>
        <button id="btn-pause" class="hud-btn" aria-label="Duraklat">❚❚</button>
      </div>
      <div id="pause" class="overlay hidden">
        <div class="panel">
          <h1>Golem Architect</h1>
          <p class="sub">Duraklatıldı</p>
          <button id="btn-resume" class="big">Devam Et</button>
          <h2>Grafik Kalitesi</h2>
          <div class="seg" id="quality">
            ${(['low', 'medium', 'high'] as Quality[])
              .map((q) => `<button data-q="${q}">${QUALITY_LABELS[q]}</button>`)
              .join('')}
          </div>
          <label class="row"><input type="checkbox" id="chk-stats"> FPS / performans göstergesi</label>
          <p class="ver">v${__APP_VERSION__} · ${__BUILD_ID__}</p>
        </div>
      </div>
      <div id="rotate" class="overlay"><div class="panel"><p>📱↻ Lütfen cihazı yatay çevir</p></div></div>
      `,
    );
    this.stats = root.querySelector('#stats')!;
    this.pausePanel = root.querySelector('#pause')!;

    root.querySelector('#btn-pause')!.addEventListener('click', () => cb.onPauseRequest());
    root.querySelector('#btn-resume')!.addEventListener('click', () => cb.onResumeRequest());
    root.querySelectorAll<HTMLButtonElement>('#quality button').forEach((b) =>
      b.addEventListener('click', () => {
        const q = b.dataset.q as Quality;
        this.settings.quality = q;
        this.refresh();
        cb.onQuality(q);
      }),
    );
    const chk = root.querySelector<HTMLInputElement>('#chk-stats')!;
    chk.addEventListener('change', () => {
      this.settings.showStats = chk.checked;
      this.refresh();
      cb.onToggleStats(chk.checked);
    });
    this.refresh();
  }

  private refresh(): void {
    this.pausePanel.querySelectorAll<HTMLButtonElement>('#quality button').forEach((b) => {
      b.classList.toggle('on', b.dataset.q === this.settings.quality);
    });
    this.pausePanel.querySelector<HTMLInputElement>('#chk-stats')!.checked = this.settings.showStats;
    this.stats.style.display = this.settings.showStats ? '' : 'none';
  }

  setPaused(paused: boolean): void {
    this.pausePanel.classList.toggle('hidden', !paused);
  }

  get isPaused(): boolean {
    return !this.pausePanel.classList.contains('hidden');
  }

  /** Call every frame; text updates twice a second. */
  frame(dt: number, info: () => string): void {
    if (!this.settings.showStats) return;
    this.frames++;
    this.acc += dt;
    if (this.acc >= 0.5) {
      const fps = Math.round(this.frames / this.acc);
      this.stats.textContent = `${fps} FPS · ${info()}`;
      this.frames = 0;
      this.acc = 0;
    }
  }
}
