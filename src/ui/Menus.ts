import { computeStats, LIMBS, LIMBS_BY_ID, SLOTS, type Loadout, type SlotId } from '../sim/data';
import type { Quality, Settings } from '../settings/Settings';
import { SLOT_ICONS } from './icons';

export type Screen = 'loading' | 'main' | 'golem' | 'settings' | 'screeninfo' | 'pause' | 'report' | 'none';

export interface MenuCallbacks {
  onPlay(): void;
  onResume(): void;
  onMainMenu(): void;
  onStress(): void;
  /** 60-second benchmark at a quality level (stress route + enemies, measurement only). */
  onBenchmark(q: Quality, opts: { repeats: number; dynRes: 'setting' | 'on' | 'off' }): void;
  /** Result screen "Tekrar": the same stress test / benchmark again. */
  onRepeat(): void;
  /** Result screen "JSON indir": the last benchmark result as a file. */
  onBenchDownload(): void;
  onQuality(q: Quality): void;
  onSettingsChanged(): void;
  onEditLayout(): void;
  /** Starting village look (test switch until the restoration in step 4). */
  villageState(): 'clean' | 'ruined';
  onVillageState(s: 'clean' | 'ruined'): void;
  /** Plain-text screen / safe-area / canvas report. */
  screenInfo(): string;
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

/** All menu screens. Plain DOM, big touch targets, rarity-colored frames. */
export class Menus {
  private root: HTMLElement;
  private screen: Screen = 'none';
  private back: Screen[] = [];
  /** Benchmark options (this session only). */
  private readonly benchOpts: { repeats: number; dynRes: 'setting' | 'on' | 'off' } = { repeats: 1, dynRes: 'setting' };

  private refreshBenchOpts(): void {
    this.root.querySelectorAll<HTMLButtonElement>('#bench-reps button').forEach((b) => b.classList.toggle('on', Number(b.dataset.v) === this.benchOpts.repeats));
    this.root.querySelectorAll<HTMLButtonElement>('#bench-dyn button').forEach((b) => b.classList.toggle('on', b.dataset.v === this.benchOpts.dynRes));
  }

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
            <button class="big" data-act="play">Oyna</button>
            <button class="big alt" data-act="golem">Golem</button>
            <button class="big alt" data-act="settings">Ayarlar</button>
            <button class="big alt stress-btn" data-act="stress">Stres Testi (geçici)</button>
            <p class="ver">v${__APP_VERSION__} · ${__BUILD_ID__}</p>
          </div>
          <p class="hint">Golemi döndürmek için sürükle</p>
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
            <h3>Joystick konumu</h3>
            <div class="seg" id="joy-side">
              <button data-v="left">Sol</button><button data-v="right">Sağ</button>
            </div>
            <h3>Joystick boyutu</h3>
            <div class="seg" id="joy-size">
              <button data-v="small">Küçük</button><button data-v="medium">Orta</button><button data-v="large">Büyük</button>
            </div>
            <button class="big alt" data-act="edit-ui">Arayüzü düzenle</button>
            <label class="row"><input type="checkbox" id="chk-stats"> FPS / performans göstergesi</label>
            <label class="row"><input type="checkbox" id="chk-fps30"> 30 FPS sınırı (zayıf cihazlar, daha az ısınma)</label>
            <label class="row"><input type="checkbox" id="chk-dynres"> Dinamik çözünürlük (FPS düşünce çözünürlüğü azaltır)</label>
            <button class="big alt" data-act="screen-info">Ekran bilgisi</button>
            <h3>Köy görünümü (test)</h3>
            <div class="seg" id="village-state">
              <button data-v="clean">Temiz</button><button data-v="ruined">Harabe</button>
            </div>
            <p class="sub small">Geçici: köyü onarma (4. aşama) gelene kadar iki görünümü denemek için. Kayda yazılır.</p>
            <h3>Benchmark (60 sn)</h3>
            <div class="seg" id="bench-reps">
              <button data-v="1">1 koşu</button><button data-v="3">3 koşu</button><button data-v="5">5 koşu</button>
            </div>
            <div class="seg" id="bench-dyn">
              <button data-v="setting">Dinamik çöz.: ayar</button><button data-v="on">Açık</button><button data-v="off">Kapalı</button>
            </div>
            <div class="seg" id="bench">
              ${(['low', 'medium', 'high'] as Quality[]).map((q) => `<button data-q="${q}">${QUALITY_LABELS[q]}</button>`).join('')}
            </div>
            <p class="sub small">Önce koşu sayısını ve dinamik çözünürlüğü seç, sonra kaliteye bas. Stres testi rotası ve düşman sayısıyla otomatik koşu; birden çok koşuda medyan. Sonuç tablo + JSON (indirilir, cihazda saklanır). Bitince kalite ve dinamik çözünürlük ayarın geri döner.</p>
          </div>
        </div>

        <div class="screen center" data-screen="screeninfo">
          <div class="panel report info">
            <div class="head"><button class="icon-btn" data-act="back">‹</button><h2>Ekran bilgisi</h2></div>
            <textarea class="report-text info-text" readonly></textarea>
            <div class="seg">
              <button data-act="copy-info">Kopyala</button>
              <button data-act="refresh-info">Yenile</button>
            </div>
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
            <div class="report-actions">
              <button class="big" data-act="copy">Kopyala</button>
              <button class="big alt bench-only" data-act="bench-dl">JSON indir</button>
              <button class="big alt" data-act="repeat">Tekrar</button>
              <button class="big alt" data-act="main">Kapat</button>
            </div>
          </div>
        </div>

      </div>`,
    );
    this.root = parent.querySelector('#menus')!;

    const on = (act: string, fn: () => void) =>
      this.root.querySelectorAll(`[data-act="${act}"]`).forEach((b) => b.addEventListener('click', fn));
    on('play', () => cb.onPlay());
    on('golem', () => this.push('golem'));
    on('settings', () => this.push('settings'));
    on('back', () => this.goBack());
    on('edit-ui', () => cb.onEditLayout());
    on('resume', () => cb.onResume());
    on('main', () => cb.onMainMenu());
    on('stress', () => cb.onStress());
    on('repeat', () => cb.onRepeat());
    on('bench-dl', () => cb.onBenchDownload());
    this.root.querySelectorAll<HTMLButtonElement>('#bench button').forEach((b) => b.addEventListener('click', () => cb.onBenchmark(b.dataset.q as Quality, { ...this.benchOpts })));
    for (const id of ['bench-reps', 'bench-dyn'] as const)
      this.root.querySelectorAll<HTMLButtonElement>(`#${id} button`).forEach((b) =>
        b.addEventListener('click', () => {
          if (id === 'bench-reps') this.benchOpts.repeats = Number(b.dataset.v);
          else this.benchOpts.dynRes = b.dataset.v as 'setting' | 'on' | 'off';
          this.refreshBenchOpts();
        }),
      );
    this.refreshBenchOpts();
    const copyFrom = (sel: string, btnAct: string) => () => {
      const ta = this.root.querySelector<HTMLTextAreaElement>(sel)!;
      const btn = this.root.querySelector<HTMLButtonElement>(`[data-act="${btnAct}"]`)!;
      const label = btn.textContent;
      const done = () => {
        btn.textContent = 'Kopyalandı ✓';
        setTimeout(() => (btn.textContent = label), 1800);
      };
      // Clipboard API can be unavailable in some WebViews: fall back to execCommand.
      const fallback = () => {
        ta.focus();
        ta.select();
        ta.setSelectionRange(0, ta.value.length);
        document.execCommand('copy');
        done();
      };
      if (navigator.clipboard?.writeText) navigator.clipboard.writeText(ta.value).then(done, fallback);
      else fallback();
    };
    on('copy', copyFrom('.report .report-text:not(.info-text)', 'copy'));
    on('copy-info', copyFrom('.info-text', 'copy-info'));
    const fillInfo = () => {
      this.root.querySelector<HTMLTextAreaElement>('.info-text')!.value = cb.screenInfo();
    };
    on('screen-info', () => {
      fillInfo();
      this.push('screeninfo');
    });
    on('refresh-info', fillInfo);

    this.root.querySelectorAll<HTMLButtonElement>('#quality button').forEach((b) =>
      b.addEventListener('click', () => {
        this.settings.quality = b.dataset.q as Quality;
        this.refreshSettings();
        cb.onQuality(this.settings.quality);
        cb.onSettingsChanged();
      }),
    );
    for (const [id, key] of [['joy-side', 'joystickSide'], ['joy-size', 'joystickSize']] as const) {
      this.root.querySelectorAll<HTMLButtonElement>(`#${id} button`).forEach((b) =>
        b.addEventListener('click', () => {
          (this.settings as unknown as Record<string, string>)[key] = b.dataset.v!;
          this.refreshSettings();
          cb.onSettingsChanged();
        }),
      );
    }
    this.root.querySelectorAll<HTMLButtonElement>('#village-state button').forEach((b) =>
      b.addEventListener('click', () => {
        cb.onVillageState(b.dataset.v as 'clean' | 'ruined');
        this.refreshSettings();
      }),
    );
    const fps30 = this.root.querySelector<HTMLInputElement>('#chk-fps30')!;
    fps30.addEventListener('change', () => {
      this.settings.fps30 = fps30.checked;
      cb.onSettingsChanged();
    });
    const dyn = this.root.querySelector<HTMLInputElement>('#chk-dynres')!;
    dyn.addEventListener('change', () => {
      this.settings.dynRes = dyn.checked;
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

  showReport(text: string, pass: boolean, bench?: { title: string }): void {
    const p = this.root.querySelector('[data-screen="report"] .report')!;
    p.classList.toggle('win', pass);
    p.classList.toggle('bench', !!bench);
    p.querySelector('.report-title')!.textContent = bench ? bench.title : pass ? 'Stres Testi: GEÇTİ' : 'Stres Testi: KALDI';
    p.querySelector<HTMLTextAreaElement>('.report-text')!.value = text;
    this.show('report');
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
    for (const [id, key] of [['joy-side', 'joystickSide'], ['joy-size', 'joystickSize']] as const) {
      this.root.querySelectorAll<HTMLButtonElement>(`#${id} button`).forEach((b) =>
        b.classList.toggle('on', b.dataset.v === this.settings[key]),
      );
    }
    const vs = this.cb.villageState();
    this.root.querySelectorAll<HTMLButtonElement>('#village-state button').forEach((b) => b.classList.toggle('on', b.dataset.v === vs));
    this.root.querySelector<HTMLInputElement>('#chk-stats')!.checked = this.settings.showStats;
    this.root.querySelector<HTMLInputElement>('#chk-fps30')!.checked = this.settings.fps30;
    this.root.querySelector<HTMLInputElement>('#chk-dynres')!.checked = this.settings.dynRes;
  }
}
