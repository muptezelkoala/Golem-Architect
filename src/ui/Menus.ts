import type { Quality, Settings } from '../settings/Settings';

export type Screen = 'main' | 'pause' | 'settings' | 'none';

export interface MenuCallbacks {
  onPlay(): void;
  onResume(): void;
  onMainMenu(): void;
  onQuality(q: Quality): void;
  onSettingsChanged(): void;
}

const QUALITY_LABELS: Record<Quality, string> = { low: 'Düşük', medium: 'Orta', high: 'Yüksek' };

/** Main menu, pause menu and settings. Plain DOM, big touch targets. */
export class Menus {
  private root: HTMLElement;
  private screen: Screen = 'none';
  /** Where "Geri" in settings returns to. */
  private settingsReturn: Screen = 'main';

  constructor(parent: HTMLElement, private settings: Settings, cb: MenuCallbacks) {
    parent.insertAdjacentHTML(
      'beforeend',
      `
      <div id="menus">
        <div class="overlay" data-screen="main">
          <div class="panel">
            <h1>Golem Architect</h1>
            <p class="sub">Golemini inşa et. Savaş. Güçlen.</p>
            <button class="big" data-act="play">Oyna</button>
            <button class="big alt" data-act="settings">Ayarlar</button>
            <p class="ver">v${__APP_VERSION__} · ${__BUILD_ID__}</p>
          </div>
        </div>
        <div class="overlay" data-screen="pause">
          <div class="panel">
            <h1>Duraklatıldı</h1>
            <button class="big" data-act="resume">Devam Et</button>
            <button class="big alt" data-act="settings">Ayarlar</button>
            <button class="big alt" data-act="main">Ana Menü</button>
          </div>
        </div>
        <div class="overlay" data-screen="settings">
          <div class="panel">
            <h1>Ayarlar</h1>
            <h2>Grafik Kalitesi</h2>
            <div class="seg" id="quality">
              ${(['low', 'medium', 'high'] as Quality[])
                .map((q) => `<button data-q="${q}">${QUALITY_LABELS[q]}</button>`)
                .join('')}
            </div>
            <label class="row"><input type="checkbox" id="chk-stats"> FPS / performans göstergesi</label>
            <button class="big alt" data-act="back">Geri</button>
          </div>
        </div>
      </div>`,
    );
    this.root = parent.querySelector('#menus')!;

    const on = (act: string, fn: () => void) =>
      this.root.querySelectorAll(`[data-act="${act}"]`).forEach((b) => b.addEventListener('click', fn));
    on('play', () => cb.onPlay());
    on('resume', () => cb.onResume());
    on('main', () => cb.onMainMenu());
    on('settings', () => {
      this.settingsReturn = this.screen;
      this.show('settings');
    });
    on('back', () => this.back());

    this.root.querySelectorAll<HTMLButtonElement>('#quality button').forEach((b) =>
      b.addEventListener('click', () => {
        this.settings.quality = b.dataset.q as Quality;
        this.refresh();
        cb.onQuality(this.settings.quality);
        cb.onSettingsChanged();
      }),
    );
    const chk = this.root.querySelector<HTMLInputElement>('#chk-stats')!;
    chk.addEventListener('change', () => {
      this.settings.showStats = chk.checked;
      cb.onSettingsChanged();
    });
    this.refresh();
    this.show('none');
  }

  get current(): Screen {
    return this.screen;
  }

  show(s: Screen): void {
    this.screen = s;
    this.root.querySelectorAll<HTMLElement>('[data-screen]').forEach((el) => {
      el.classList.toggle('hidden', el.dataset.screen !== s);
    });
  }

  /** Settings -> previous screen. Returns false if there is nothing to go back to. */
  back(): boolean {
    if (this.screen === 'settings') {
      this.show(this.settingsReturn);
      return true;
    }
    return false;
  }

  private refresh(): void {
    this.root.querySelectorAll<HTMLButtonElement>('#quality button').forEach((b) => {
      b.classList.toggle('on', b.dataset.q === this.settings.quality);
    });
    this.root.querySelector<HTMLInputElement>('#chk-stats')!.checked = this.settings.showStats;
  }
}
