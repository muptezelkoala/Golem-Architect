import { computeStats, LIMBS, LIMBS_BY_ID, SLOTS, STAGES, type Loadout, type SlotId } from '../sim/data';
import type { Quality, Settings } from '../settings/Settings';
import { ICONS, SLOT_ICONS } from './icons';

export type Screen = 'loading' | 'main' | 'stages' | 'golem' | 'settings' | 'pause' | 'result' | 'report' | 'none';

export interface MenuCallbacks {
  onPlayStage(stageId: string): void;
  onResume(): void;
  onMainMenu(): void;
  onRetry(): void;
  onStress(): void;
  onQuality(q: Quality): void;
  onSettingsChanged(): void;
  onEquip(slot: SlotId, limbId: string): void;
  onScreen(s: Screen): void;
}

const QUALITY_LABELS: Record<Quality, string> = { low: 'Düşük', medium: 'Orta', high: 'Yüksek' };
const SLOT_NAMES: Record<SlotId, string> = { head: 'Kafa', chest: 'Göğüs', arm_l: 'Sol Kol', arm_r: 'Sağ Kol', leg_l: 'Sol Bacak', leg_r: 'Sağ Bacak' };
const RARITY_NAMES = { common: 'Sıradan', rare: 'Nadir', epic: 'Destansı', legendary: 'Efsanevi' };
const STAT_LABELS: Record<string, [string, (v: number) => string]> = {
  maxHp: ['Can', (v) => `${Math.round(v)}`],
  armor: ['Zırh', (v) => `${Math.round(v)}`],
  damage: ['Hasar', (v) => `${Math.round(v)}`],
  attackSpeed: ['Saldırı Hızı', (v) => `${v.toFixed(2)}x`],
  moveSpeed: ['Hız', (v) => v.toFixed(1)],
  critChance: ['Kritik', (v) => `%${Math.round(v * 100)}`],
  critMult: ['Kritik Hasar', (v) => `${v.toFixed(1)}x`],
  range: ['Menzil', (v) => v.toFixed(1)],
  dodgeCooldown: ['Atılma Bekleme', (v) => `${v.toFixed(1)}s`],
};
const THEME_ART: Record<string, string> = {
  meadow: 'linear-gradient(135deg,#3f8f3a,#1d4a2a 55%,#3a7fb8)',
};

/** All menu screens. Plain DOM, big touch targets, rarity-colored frames. */
export class Menus {
  private root: HTMLElement;
  private screen: Screen = 'none';
  private back: Screen[] = [];

  constructor(parent: HTMLElement, private settings: Settings, private loadout: Loadout, private cb: MenuCallbacks) {
    parent.insertAdjacentHTML(
      'beforeend',
      `<div id="menus">
        <div class="screen" data-screen="loading">
          <div class="loading"><h1 class="logo" lang="en">Golem Architect</h1><div class="bar"><i></i></div><p>Taşlar uyanıyor…</p></div>
        </div>

        <div class="screen side" data-screen="main">
          <div class="side-panel">
            <h1 class="logo" lang="en">Golem<br>Architect</h1>
            <p class="sub">Golemini inşa et. Savaş. Güçlen.</p>
            <button class="big" data-act="stages">Oyna</button>
            <button class="big alt" data-act="golem">Golem</button>
            <button class="big alt" data-act="settings">Ayarlar</button>
            <button class="big alt stress-btn" data-act="stress">Stres Testi (geçici)</button>
            <p class="ver">v${__APP_VERSION__} · ${__BUILD_ID__}</p>
          </div>
          <p class="hint">Golemi döndürmek için sürükle</p>
        </div>

        <div class="screen side" data-screen="stages">
          <div class="side-panel wide">
            <div class="head"><button class="icon-btn" data-act="back">‹</button><h2>Stage Seç</h2></div>
            <div class="stage-list">
              ${STAGES.map(
                (s, i) => `
                <button class="stage-card ${s.locked ? 'locked' : ''}" data-stage="${s.id}" ${s.locked ? 'disabled' : ''} style="--art:${THEME_ART[s.theme] ?? THEME_ART.meadow}">
                  <span class="num">${i + 1}</span>
                  <span class="info"><b>${s.name}</b><small>${s.locked ? 'Kilitli · Yakında' : `${s.description} · ${s.waves.length} dalga`}</small></span>
                  <span class="go">${s.locked ? ICONS.lock : '▶'}</span>
                </button>`,
              ).join('')}
            </div>
          </div>
        </div>

        <div class="screen side" data-screen="golem">
          <div class="side-panel wide">
            <div class="head"><button class="icon-btn" data-act="back">‹</button><h2>Golem</h2></div>
            <p class="sub small">Bir slota dokun: o slot için sıradaki uzvu tak.</p>
            <div class="slots"></div>
            <div class="stat-sheet"></div>
          </div>
        </div>

        <div class="screen center" data-screen="settings">
          <div class="panel">
            <div class="head"><button class="icon-btn" data-act="back">‹</button><h2>Ayarlar</h2></div>
            <h3>Grafik Kalitesi</h3>
            <div class="seg" id="quality">
              ${(['low', 'medium', 'high'] as Quality[]).map((q) => `<button data-q="${q}">${QUALITY_LABELS[q]}</button>`).join('')}
            </div>
            <p class="sub small">Düşük: daha az efekt ve dekor, yarı çözünürlük. Yüksek: gerçek gölgeler.</p>
            <label class="row"><input type="checkbox" id="chk-stats"> FPS / performans göstergesi</label>
            <label class="row"><input type="checkbox" id="chk-fps30"> 30 FPS sınırı (zayıf cihazlar, daha az ısınma)</label>
          </div>
        </div>

        <div class="screen center" data-screen="pause">
          <div class="panel">
            <h2>Duraklatıldı</h2>
            <button class="big" data-act="resume">Devam Et</button>
            <button class="big alt" data-act="settings">Ayarlar</button>
            <button class="big alt" data-act="main">Ana Menü</button>
          </div>
        </div>

        <div class="screen center" data-screen="report">
          <div class="panel report">
            <h2 class="report-title">Stres Testi Sonucu</h2>
            <textarea class="report-text" readonly></textarea>
            <button class="big" data-act="copy">Kopyala</button>
            <button class="big alt" data-act="stress">Tekrar Çalıştır</button>
            <button class="big alt" data-act="main">Ana Menü</button>
          </div>
        </div>

        <div class="screen center" data-screen="result">
          <div class="panel result">
            <h2 class="result-title"></h2>
            <p class="result-sub"></p>
            <button class="big" data-act="retry">Tekrar Oyna</button>
            <button class="big alt" data-act="main">Ana Menü</button>
          </div>
        </div>
      </div>`,
    );
    this.root = parent.querySelector('#menus')!;

    const on = (act: string, fn: () => void) =>
      this.root.querySelectorAll(`[data-act="${act}"]`).forEach((b) => b.addEventListener('click', fn));
    on('stages', () => this.push('stages'));
    on('golem', () => this.push('golem'));
    on('settings', () => this.push('settings'));
    on('back', () => this.goBack());
    on('resume', () => cb.onResume());
    on('main', () => cb.onMainMenu());
    on('retry', () => cb.onRetry());
    on('stress', () => cb.onStress());
    on('copy', () => {
      const ta = this.root.querySelector<HTMLTextAreaElement>('.report-text')!;
      const btn = this.root.querySelector<HTMLButtonElement>('[data-act="copy"]')!;
      const done = () => {
        btn.textContent = 'Kopyalandı ✓';
        setTimeout(() => (btn.textContent = 'Kopyala'), 1800);
      };
      // Clipboard API can be unavailable in some WebViews: fall back to execCommand.
      navigator.clipboard?.writeText(ta.value).then(done, () => {
        ta.select();
        document.execCommand('copy');
        done();
      }) ?? (ta.select(), document.execCommand('copy'), done());
    });
    this.root.querySelectorAll<HTMLButtonElement>('[data-stage]').forEach((b) =>
      b.addEventListener('click', () => cb.onPlayStage(b.dataset.stage!)),
    );

    this.root.querySelectorAll<HTMLButtonElement>('#quality button').forEach((b) =>
      b.addEventListener('click', () => {
        this.settings.quality = b.dataset.q as Quality;
        this.refreshSettings();
        cb.onQuality(this.settings.quality);
        cb.onSettingsChanged();
      }),
    );
    const fps30 = this.root.querySelector<HTMLInputElement>('#chk-fps30')!;
    fps30.addEventListener('change', () => {
      this.settings.fps30 = fps30.checked;
      cb.onSettingsChanged();
    });
    const chk = this.root.querySelector<HTMLInputElement>('#chk-stats')!;
    chk.addEventListener('change', () => {
      this.settings.showStats = chk.checked;
      cb.onSettingsChanged();
    });
    this.refreshSettings();
    this.renderSlots();
    this.show('loading');
  }

  get current(): Screen {
    return this.screen;
  }

  setLoading(k: number): void {
    this.root.querySelector<HTMLElement>('.loading .bar i')!.style.width = `${Math.round(k * 100)}%`;
  }

  show(s: Screen, keepHistory = false): void {
    if (!keepHistory) this.back = [];
    this.screen = s;
    this.root.querySelectorAll<HTMLElement>('[data-screen]').forEach((el) => {
      el.classList.toggle('active', el.dataset.screen === s);
    });
    this.root.classList.toggle('open', s !== 'none');
    this.cb.onScreen(s);
  }

  private push(s: Screen): void {
    const from = this.screen;
    this.show(s, true);
    this.back.push(from);
  }

  /** Returns false when there is no previous screen. */
  goBack(): boolean {
    const prev = this.back.pop();
    if (!prev) return false;
    this.show(prev, true);
    return true;
  }

  showReport(text: string, pass: boolean): void {
    const p = this.root.querySelector('.report')!;
    p.classList.toggle('win', pass);
    p.querySelector('.report-title')!.textContent = pass ? 'Stres Testi: GEÇTİ' : 'Stres Testi: KALDI';
    p.querySelector<HTMLTextAreaElement>('.report-text')!.value = text;
    this.show('report');
  }

  showResult(win: boolean, detail: string): void {
    const p = this.root.querySelector('.result')!;
    p.classList.toggle('win', win);
    p.querySelector('.result-title')!.textContent = win ? 'Stage Temizlendi!' : 'Golem Parçalandı';
    p.querySelector('.result-sub')!.textContent = detail;
    this.show('result');
  }

  /** Character screen: 6 slots with rarity frames + total stats. */
  private renderSlots(): void {
    const wrap = this.root.querySelector('.slots')!;
    wrap.innerHTML = SLOTS.map((slot) => {
      const l = LIMBS_BY_ID.get(this.loadout[slot]);
      const r = l?.rarity ?? 'common';
      const stats = Object.entries(l?.stats ?? {})
        .map(([k, v]) => {
          const [name, fmt] = STAT_LABELS[k] ?? [k, String];
          const val = v as number;
          return `<i>${name} ${val > 0 ? '+' : ''}${k === 'critChance' ? `%${Math.round(val * 100)}` : fmt(val).replace(/^%/, '')}</i>`;
        })
        .join('');
      return `<button class="slot rarity-${r}" data-slot="${slot}">
          <span class="slot-icon">${SLOT_ICONS[slot]}</span>
          <span class="slot-info"><small>${SLOT_NAMES[slot]} · ${RARITY_NAMES[r]} · Sv ${l?.level ?? 1}</small><b>${l?.name ?? '-'}</b><em>${stats}</em></span>
        </button>`;
    }).join('');
    wrap.querySelectorAll<HTMLButtonElement>('[data-slot]').forEach((b) =>
      b.addEventListener('click', () => {
        const slot = b.dataset.slot as SlotId;
        const options = LIMBS.filter((l) => l.slot === slot);
        const i = options.findIndex((l) => l.id === this.loadout[slot]);
        const next = options[(i + 1) % options.length];
        this.loadout[slot] = next.id;
        this.cb.onEquip(slot, next.id);
        this.renderSlots();
      }),
    );
    const s = computeStats(this.loadout);
    this.root.querySelector('.stat-sheet')!.innerHTML = (['maxHp', 'armor', 'damage', 'attackSpeed', 'moveSpeed', 'critChance', 'critMult', 'dodgeCooldown'] as const)
      .map((k) => `<div><span>${STAT_LABELS[k][0]}</span><b>${STAT_LABELS[k][1](s[k])}</b></div>`)
      .join('');
  }

  private refreshSettings(): void {
    this.root.querySelectorAll<HTMLButtonElement>('#quality button').forEach((b) => {
      b.classList.toggle('on', b.dataset.q === this.settings.quality);
    });
    this.root.querySelector<HTMLInputElement>('#chk-stats')!.checked = this.settings.showStats;
    this.root.querySelector<HTMLInputElement>('#chk-fps30')!.checked = this.settings.fps30;
  }
}
