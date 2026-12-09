import type { QuestView } from '../sim/quests';
import { computeStats, levelBonus, LIMBS_BY_ID, LOOT, SLOTS, type Loadout, type SlotId } from '../sim/data';
import { equipFromInventory, previewEquip, type Materials } from '../sim/inventory';
import type { Quality, Settings } from '../settings/Settings';
import { CraftPanel, materialChips } from './CraftPanel';
import { MapView, type MapState } from './MapView';
import type { MapDecor } from '../game/mapTerrain';
import { observedSources, type Codex } from '../sim/codex';
import { ENEMIES, MATERIALS, MATERIALS_BY_ID, SKILLS, skillRank } from '../sim/data';
import { limbCard, SLOT_NAMES, SLOT_SHORT, STAT_LABELS } from './limbCard';

export type Screen = 'loading' | 'main' | 'golem' | 'settings' | 'screeninfo' | 'pause' | 'report' | 'station' | 'dialog' | 'quests' | 'map' | 'codex' | 'skills' | 'book' | 'trade' | 'master' | 'intro' | 'none';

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
  /** Plain-text screen / safe-area / canvas report. */
  screenInfo(): string;
  onEquip(slot: SlotId, limbId: string): void;
  /** A limb was crafted (materials spent, limb added to the inventory): persist. */
  onCraft(limbId: string): void;
  /** Village craft station (5d): a limb was crafted in a run (the game sends it to the sim too). */
  onStationCraft(limbId: string): void;
  /** Village craft station closed: back to the run. */
  onStationClose(): void;
  /** Dialog (5e): choice `i` of the shown node picked / dialog closed. */
  onDialogChoice(i: number): void;
  onDialogClose(): void;
  /** Quests screen data (5f): the run golem's log in a run, the saved one from the main menu. */
  questData(): { active: QuestView[]; done: QuestView[] };
  /** Golem level (stat sheet: level bonus share). */
  golemLevel(): number;
  /** Skill ranks of the golem (R13 groundwork; missing = 1). */
  skillRanks?(): Readonly<Record<string, number>>;
  /** Pause menu windows (Aşama 10): read-only views of the paused run. */
  codexData(): Codex | undefined;
  mapState(): MapState | null;
  /** Trees / rocks for the map image (baked layout; null until loaded). */
  mapDecor(): MapDecor | null;
  onScreen(s: Screen): void;
  /** Settings: show the opening story again (Aşama 16). */
  onReplayIntro?(): void;
  /** Carried gold (Aşama 16; inventory). */
  gold?(): number;
}

/**
 * Crafting happens at a village station (5d). `?devcraft=1` brings back the
 * golem screen's "Atölye" tab (testing without walking to a village).
 */
export const DEV_CRAFT = new URLSearchParams(location.search).get('devcraft') === '1';

const QUALITY_LABELS: Record<Quality, string> = { low: 'Düşük', medium: 'Orta', high: 'Yüksek' };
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

  constructor(
    parent: HTMLElement,
    private settings: Settings,
    private loadout: Loadout,
    /** Unequipped limbs, shared with Game (mutated here when equipping / crafting). */
    private inventory: string[],
    /** Carried materials, shared with Game (spent here when crafting). */
    private materials: Materials,
    private cb: MenuCallbacks,
  ) {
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
            <button class="big alt" data-act="quests">Görevler</button>
            <button class="big alt" data-act="settings">Ayarlar</button>
            <button class="big alt stress-btn" data-act="stress">Stres Testi (geçici)</button>
            <p class="ver">v${__APP_VERSION__} · ${__BUILD_ID__}</p>
          </div>
          <p class="hint">Golemi döndürmek için sürükle</p>
        </div>

        <div class="screen side" data-screen="golem">
          <div class="side-panel wide">
            <div class="head"><button class="icon-btn" data-act="back">‹</button><h2 class="golem-title">Golem</h2></div>
            <div class="seg golem-tabs"${DEV_CRAFT ? '' : ' hidden'}><button data-tab="golem" class="on">Golem</button><button data-tab="craft">Atölye</button></div>
            <div class="tab-golem">
              <p class="sub small golem-sub">Takılı uzuvlar. Bir slota dokun: envanteri o slota göre süz. Bir uzva dokun: stat farkını gör, "Tak".</p>
              <div class="slots"></div>
              <h3 class="inv-head stat-head"></h3>
              <div class="stat-sheet"></div>
              <h3 class="inv-head">Materyaller</h3>
              <div class="mat-list"></div>
              <h3 class="inv-head">Envanter <span class="inv-count"></span></h3>
              <div class="inv-filter"></div>
              <div class="inv-list slots"></div>
              <div class="inv-preview" hidden></div>
            </div>
            <div class="tab-craft" hidden></div>
          </div>
        </div>

        <div class="screen side" data-screen="station">
          <div class="side-panel wide">
            <div class="head"><button class="icon-btn" data-act="station-close">‹</button><h2>Atölye</h2></div>
            <p class="sub small station-sub"></p>
            <div class="station-craft"></div>
          </div>
        </div>

        <div class="screen dialog" data-screen="dialog">
          <div class="dialog-box">
            <div class="head"><button class="icon-btn" data-act="dialog-close">‹</button><h2 class="dlg-speaker"></h2></div>
            <p class="dlg-text"></p>
            <div class="dlg-hint" hidden><b></b><ul></ul></div>
            <div class="dlg-choices"></div>
          </div>
        </div>

        <div class="screen side" data-screen="trade">
          <div class="side-panel wide">
            <div class="head"><button class="icon-btn" data-act="vw-close">‹</button><h2 class="vw-title">Ticaret</h2></div>
            <div class="trade-body"></div>
          </div>
        </div>

        <div class="screen side" data-screen="master">
          <div class="side-panel wide">
            <div class="head"><button class="icon-btn" data-act="vw-close">‹</button><h2 class="vw-title">Yetenek Geliştir</h2></div>
            <div class="master-body"></div>
          </div>
        </div>

        <div class="screen center" data-screen="intro">
          <div class="panel intro-box"></div>
        </div>

        <div class="screen center" data-screen="quests">
          <div class="panel quests-panel">
            <div class="head"><button class="icon-btn" data-act="back">‹</button><h2>Görevler</h2></div>
            <div class="quest-list"></div>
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
            <button class="big alt" data-act="intro-replay">Girişi yeniden izle</button>
            <button class="big alt" data-act="screen-info">Ekran bilgisi</button>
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
            <div class="pause-grid">
              <button class="big alt" data-act="map">Harita</button>
              <button class="big alt" data-act="inventory">Envanter</button>
              <button class="big alt" data-act="codex">Codex</button>
              <button class="big alt" data-act="skills">Yetenekler</button>
              <button class="big alt" data-act="quests">Görevler</button>
              <button class="big alt" data-act="book">Üretim</button>
            </div>
            <button class="big alt" data-act="settings">Ayarlar</button>
            <button class="big alt" data-act="main">Ana Menü</button>
          </div>
        </div>

        <div class="screen map-screen" data-screen="map">
          <div class="map-head"><button class="icon-btn" data-act="back">‹</button><h2>Harita</h2><span class="sub small">Sürükle · iki parmakla yakınlaştır · kırmızı noktaya dokun</span></div>
          <div class="map-host"></div>
        </div>

        <div class="screen side" data-screen="codex">
          <div class="side-panel wide">
            <div class="head"><button class="icon-btn" data-act="back">‹</button><h2>Codex</h2></div>
            <div class="seg codex-tabs"><button data-ctab="enemies" class="on">Yaratıklar</button><button data-ctab="materials">Malzemeler</button></div>
            <p class="sub small">Yalnız gördüklerin: bir yaratığı öldürünce adı, ganimetini toplayınca loot satırı açılır.</p>
            <div class="codex-list"></div>
          </div>
        </div>

        <div class="screen side" data-screen="skills">
          <div class="side-panel wide">
            <div class="head"><button class="icon-btn" data-act="back">‹</button><h2>Yetenekler</h2></div>
            <div class="skill-list"></div>
          </div>
        </div>

        <div class="screen side" data-screen="book">
          <div class="side-panel wide">
            <div class="head"><button class="icon-btn" data-act="back">‹</button><h2>Üretim · tarif defteri</h2></div>
            <div class="book-craft"></div>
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
    on('golem', () => {
      this.inRun = false;
      this.renderSlots(); // materials may have grown during the last run
      if (!this.root.querySelector<HTMLElement>('.tab-craft')!.hidden) this.craft.render();
      this.push('golem');
    });
    this.craft = new CraftPanel(this.root.querySelector<HTMLElement>('.tab-craft')!, this.materials, this.inventory, (id) => {
      cb.onCraft(id);
      this.renderSlots();
    });
    // Village craft station (5d): same panel, its own host; crafting there also goes to the sim.
    this.stationCraft = new CraftPanel(this.root.querySelector<HTMLElement>('.station-craft')!, this.materials, this.inventory, (id) => {
      cb.onStationCraft(id);
      this.renderSlots();
    }, 'station');
    on('station-close', () => cb.onStationClose());
    on('dialog-close', () => cb.onDialogClose());
    this.root.querySelector('.dlg-choices')!.addEventListener('click', (e) => {
      const b = (e.target as HTMLElement).closest<HTMLButtonElement>('button[data-i]');
      // The "Konuş" prompt reacts on pointerdown: the same touch's click must not pick a choice.
      if (b && performance.now() - this.dialogShownAt > 400) cb.onDialogChoice(Number(b.dataset.i));
    });
    this.root.querySelectorAll<HTMLButtonElement>('.golem-tabs [data-tab]').forEach((b) =>
      b.addEventListener('click', () => this.golemTab(b.dataset.tab as 'golem' | 'craft')),
    );
    on('settings', () => this.push('settings'));
    // Pause menu windows (Aşama 10). The run stays paused under all of them; "‹" / back gesture returns here.
    on('inventory', () => {
      this.inRun = true;
      this.renderSlots();
      this.push('golem');
    });
    this.mapView = new MapView(this.root.querySelector<HTMLElement>('.map-host')!, () => cb.mapDecor());
    on('map', () => {
      const st = cb.mapState();
      if (!st) return;
      this.push('map'); // visible first: the canvas needs its size
      this.mapView.open(st);
    });
    on('codex', () => {
      this.renderCodex();
      this.push('codex');
    });
    this.root.querySelectorAll<HTMLButtonElement>('.codex-tabs [data-ctab]').forEach((b) =>
      b.addEventListener('click', () => {
        this.codexTab = b.dataset.ctab as 'enemies' | 'materials';
        this.renderCodex();
      }),
    );
    on('skills', () => {
      this.renderSkills();
      this.push('skills');
    });
    this.book = new CraftPanel(this.root.querySelector<HTMLElement>('.book-craft')!, this.materials, this.inventory, () => {}, 'book');
    on('book', () => {
      this.book.render();
      this.push('book');
    });
    on('quests', () => {
      this.renderQuests(cb.questData());
      this.push('quests');
    });
    on('back', () => this.goBack());
    on('edit-ui', () => cb.onEditLayout());
    on('intro-replay', () => cb.onReplayIntro?.());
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

  /** Quests screen (5f): active quests with objective progress, then done ones. */
  renderQuests(d: { active: QuestView[]; done: QuestView[] }): void {
    const esc = (t: string) => t.replace(/&/g, '&amp;').replace(/</g, '&lt;');
    const card = (q: QuestView) => `
      <div class="quest-card ${q.status}">
        <div class="q-name">${esc(q.name)}<span class="q-state">${q.status === 'done' ? 'Tamamlandı' : q.status === 'ready' ? 'Teslim edilebilir' : 'Aktif'}</span></div>
        <p class="q-desc">${esc(q.desc)}</p>
        ${q.objectives.map((o) => `<div class="q-obj ${o.done ? 'ok' : ''}"><span>${esc(o.label)}</span><b>${o.have}/${o.need}</b></div>`).join('')}
      </div>`;
    this.root.querySelector('.quest-list')!.innerHTML =
      (d.active.length ? `<h3>Aktif</h3>${d.active.map(card).join('')}` : '<p class="sub small">Aktif görev yok. Köydeki "!" işaretli kişiyle konuş.</p>') +
      (d.done.length ? `<h3>Tamamlanan</h3>${d.done.map(card).join('')}` : '');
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

  /** Golem screen: what the inventory shows (one slot or all) and the selected item (index into the inventory). */
  private invFilter: SlotId | 'all' = 'all';
  private invSel = -1;
  /** Craft screen ("Atölye" tab; a separate component so it can move to a village station). */
  private craft!: CraftPanel;
  private book!: CraftPanel;
  /** Map window (Aşama 10). */
  mapView!: MapView;
  /** Golem screen opened from the pause menu ("Envanter"): no equipping (the run's golem is in the sim), observed sources shown. */
  private inRun = false;
  private codexTab: 'enemies' | 'materials' = 'enemies';

  /** Codex window: enemy types (discovered: name, level, kills, camps, loot) / materials (observed sources); the rest "???". */
  private renderCodex(): void {
    const c = this.cb.codexData();
    const esc = (t: string) => t.replace(/&/g, '&amp;').replace(/</g, '&lt;');
    this.root.querySelectorAll<HTMLButtonElement>('.codex-tabs [data-ctab]').forEach((b) => b.classList.toggle('on', b.dataset.ctab === this.codexTab));
    const list = this.root.querySelector('.codex-list')!;
    if (this.codexTab === 'enemies') {
      list.innerHTML = Object.entries(ENEMIES)
        .map(([id, d]) => {
          const e = c?.enemies[id];
          if (!e?.discovered) return `<div class="codex-card unknown"><b>???</b><span>Bilinmeyen yaratık</span></div>`;
          const drops = Object.entries(e.drops).map(([m, x]) => `<span class="mat-chip"><i style="background:${MATERIALS_BY_ID.get(m)?.color ?? '#fff'}"></i>${esc(MATERIALS_BY_ID.get(m)?.name ?? m)} <b>${x.amount}</b><small> · ${x.times} kez</small></span>`).join('');
          return `<div class="codex-card"><b>${esc(d.name)}</b><span>Seviye ${d.level} · ${e.kills} öldürme${e.camps.length ? ` · kamp: ${e.camps.length}` : ''}${e.first ? ` · ilk: ${e.first.slice(0, 10)}` : ''}</span><div class="mat-list">${drops || '<span class="sub small">Gözlenen loot yok</span>'}</div></div>`;
        })
        .join('');
    } else {
      list.innerHTML = MATERIALS.map((m) => {
        const src = observedSources(c, m.id);
        if (!src.length) return `<div class="codex-card unknown"><b><i class="dot" style="background:${m.color}"></i>${esc(m.name)}</b><span>Kaynak: ???</span></div>`;
        return `<div class="codex-card"><b><i class="dot" style="background:${m.color}"></i>${esc(m.name)}</b><span>Kaynak: ${esc(src.join(', '))}</span></div>`;
      }).join('');
    }
  }

  /** Skills window: skills.json (name, unlock level, cooldown with the rank, text, rank; locked below the level). No tree / points. */
  private renderSkills(): void {
    const lv = this.cb.golemLevel();
    const ranks = this.cb.skillRanks?.() ?? {};
    this.root.querySelector('.skill-list')!.innerHTML = SKILLS.map((s, i) => {
      const open = lv >= s.unlockLevel;
      const r = Math.max(1, Math.min(s.ranks.length, ranks[s.id] ?? 1));
      const cd = Math.round(s.cooldown * skillRank(s, r).cooldown * 10) / 10;
      return `<div class="skill-card${open ? '' : ' locked'}"><div class="sk-head"><b>${i + 1}. ${s.name}</b><span class="sk-state">${open ? 'Açık' : `Kilitli · Seviye ${s.unlockLevel}`}</span></div><p>${s.desc ?? ''}</p><div class="sk-meta"><span>Açılış: Sv ${s.unlockLevel}</span><span>Bekleme: ${String(cd).replace('.', ',')} sn</span><span>Rank ${r}/${s.ranks.length}</span></div></div>`;
    }).join('');
  }
  private stationCraft!: CraftPanel;

  private dialogShownAt = 0;

  /** Dialog (5e): show one node (the game has paused the run). Choices carry their node index. */
  showDialog(speaker: string, text: string, choices: { text: string; index: number }[], hint?: { title: string; lines: string[] } | null): void {
    const esc = (t: string) => t.replace(/&/g, '&amp;').replace(/</g, '&lt;');
    this.root.querySelector('.dlg-speaker')!.textContent = speaker;
    this.root.querySelector('.dlg-text')!.textContent = text;
    // 5h: missing quest materials and where they drop (generated from loot.json + camps.json).
    const h = this.root.querySelector<HTMLElement>('.dlg-hint')!;
    h.hidden = !hint?.lines.length;
    if (hint?.lines.length) {
      h.querySelector('b')!.textContent = hint.title;
      h.querySelector('ul')!.innerHTML = hint.lines.map((l) => `<li>${esc(l)}</li>`).join('');
    }
    this.root.querySelector('.dlg-choices')!.innerHTML = choices.map((c) => `<button class="big alt dlg-choice" data-i="${c.index}">${esc(c.text)}</button>`).join('');
    if (this.screen !== 'dialog') {
      this.dialogShownAt = performance.now();
      this.show('dialog');
    }
  }

  /** Village craft station (5d): show the in-run craft screen (the game has paused the run). */
  openStation(title: string, sub: string): void {
    this.root.querySelector('[data-screen="station"] h2')!.textContent = title;
    this.root.querySelector('[data-screen="station"] .station-sub')!.textContent = sub;
    this.stationCraft.open();
    this.show('station');
    this.root.querySelector('[data-screen="station"] .side-panel')!.scrollTop = 0;
  }

  private golemTab(tab: 'golem' | 'craft'): void {
    this.root.querySelectorAll<HTMLButtonElement>('.golem-tabs [data-tab]').forEach((b) => b.classList.toggle('on', b.dataset.tab === tab));
    this.root.querySelector<HTMLElement>('.tab-golem')!.hidden = tab !== 'golem';
    this.root.querySelector<HTMLElement>('.tab-craft')!.hidden = tab !== 'craft';
    if (tab === 'craft') this.craft.open();
    else this.renderSlots();
    this.root.querySelector('[data-screen="golem"] .side-panel')!.scrollTop = 0;
  }

  /**
   * Golem screen (step 6): the 6 equipped limbs (tap = show only that slot's
   * inventory), the inventory (filter, capacity), and for the selected item the
   * stat change it would make + "Tak" (the old limb goes back to the inventory).
   */
  private renderSlots(): void {
    const inv = this.inventory;
    const g = this.root.querySelector<HTMLElement>('.tab-golem')!;
    const run = this.inRun;
    this.root.querySelector('[data-screen="golem"]')!.classList.toggle('in-run', run);
    this.root.querySelector('.golem-title')!.textContent = run ? 'Envanter' : 'Golem';
    this.root.querySelector('.golem-sub')!.textContent = run
      ? 'Takılı uzuvlar, materyaller (taşınan / yığın sınırı) ve uzuv envanteri. Uzuv takmak ana menüdeki Golem ekranında.'
      : 'Takılı uzuvlar. Bir slota dokun: envanteri o slota göre süz. Bir uzva dokun: stat farkını gör, "Tak".';
    // Sources only as observed by the player (codex), never from the data.
    const gold = this.cb.gold?.() ?? 0;
    g.querySelector('.mat-list')!.innerHTML = `<span class="mat-chip gold-chip"><i style="background:#ffd84a"></i>Altın<small>${gold.toLocaleString('tr-TR')}</small></span>` + materialChips(this.materials, (id) => observedSources(this.cb.codexData(), id));
    if (this.invSel >= inv.length) this.invSel = -1;
    const wrap = g.querySelector('.slots')!;
    wrap.innerHTML = SLOTS.map((slot) =>
      limbCard(LIMBS_BY_ID.get(this.loadout[slot]), slot, `data-slot="${slot}"`, this.invFilter === slot ? 'filter-on' : ''),
    ).join('');
    wrap.querySelectorAll<HTMLButtonElement>('[data-slot]').forEach((b) =>
      b.addEventListener('click', () => {
        const slot = b.dataset.slot as SlotId;
        this.invFilter = this.invFilter === slot ? 'all' : slot;
        this.invSel = -1;
        this.renderSlots();
      }),
    );

    // Inventory: filter buttons, list (newest first), capacity.
    g.querySelector('.inv-count')!.textContent = `${inv.length} / ${LOOT.inventoryCapacity}`;
    const filters = g.querySelector('.inv-filter')!;
    filters.innerHTML = (['all', ...SLOTS] as const)
      .map((f) => {
        const n = f === 'all' ? inv.length : inv.filter((id) => LIMBS_BY_ID.get(id)?.slot === f).length;
        return `<button data-f="${f}" class="${this.invFilter === f ? 'on' : ''}">${f === 'all' ? 'Tümü' : SLOT_SHORT[f]} <small>${n}</small></button>`;
      })
      .join('');
    filters.querySelectorAll<HTMLButtonElement>('[data-f]').forEach((b) =>
      b.addEventListener('click', () => {
        this.invFilter = b.dataset.f as SlotId | 'all';
        this.invSel = -1;
        this.renderSlots();
      }),
    );
    const list = g.querySelector('.inv-list')!;
    const shown = inv
      .map((id, i) => ({ id, i, l: LIMBS_BY_ID.get(id) }))
      .filter((x) => x.l && (this.invFilter === 'all' || x.l.slot === this.invFilter))
      .reverse();
    list.innerHTML = shown.length
      ? shown.map((x) => limbCard(x.l, x.l!.slot, `data-i="${x.i}"`, `item${x.i === this.invSel ? ' sel' : ''}`)).join('')
      : `<p class="sub small inv-empty">${inv.length ? 'Bu slot için uzuv yok.' : 'Envanter boş. Düşmanlar ölünce uzuv düşürebilir; üstünden geçince toplanır.'}</p>`;
    list.querySelectorAll<HTMLButtonElement>('[data-i]').forEach((b) =>
      b.addEventListener('click', () => {
        const i = Number(b.dataset.i);
        this.invSel = this.invSel === i ? -1 : i;
        this.renderSlots();
      }),
    );

    // Selected item: equipped vs new + "Tak".
    const pv = g.querySelector<HTMLElement>('.inv-preview')!;
    const selId = this.invSel >= 0 ? inv[this.invSel] : undefined;
    const sel = selId ? LIMBS_BY_ID.get(selId) : undefined;
    const level = this.cb.golemLevel();
    const preview = sel ? previewEquip(this.loadout, sel.id, level) : null;
    pv.hidden = !sel;
    if (sel && preview) {
      const cur = LIMBS_BY_ID.get(this.loadout[sel.slot]);
      const diffs = Object.entries(preview.diff)
        .map(([k, d]) => {
          const [name, fmt] = STAT_LABELS[k];
          const better = k === 'dodgeCooldown' ? d < 0 : d > 0;
          const txt = k === 'critChance' ? `%${Math.round(Math.abs(d) * 100)}` : fmt(Math.abs(d)).replace(/^%/, '');
          return `<span class="${better ? 'up' : 'down'}">${name} ${d > 0 ? '+' : '−'}${txt}</span>`;
        })
        .join('');
      pv.innerHTML = `<div class="pv-names"><span>${SLOT_NAMES[sel.slot]}:</span> <s class="rarity-${cur?.rarity ?? 'common'}">${cur?.name ?? '-'}</s> → <b class="rarity-${sel.rarity}">${sel.name}</b></div>
        <div class="pv-diff">${diffs || '<span>Stat farkı yok</span>'}</div>
        ${run ? '<p class="sub small">Takmak için: Ana Menü → Golem.</p>' : '<button class="big" data-act-equip>Tak</button>'}`;
      pv.querySelector<HTMLButtonElement>('[data-act-equip]')?.addEventListener('click', () => {
        const slot = equipFromInventory(this.loadout, inv, this.invSel);
        this.invSel = -1;
        if (slot) this.cb.onEquip(slot, this.loadout[slot]);
        this.renderSlots();
      });
    } else pv.innerHTML = '';

    // Totals; with an item selected: current -> new value.
    // Limbs + level bonus; the level's share is shown next to the total ("+N Sv").
    const s = computeStats(this.loadout, level);
    const lb = levelBonus(level);
    g.querySelector('.stat-head')!.innerHTML = `Statlar <small>Seviye ${level}${level > 1 ? ' · <i class="lvl">yeşil</i> = seviyeden gelen' : ''}</small>`;
    g.querySelector('.stat-sheet')!.innerHTML = (['maxHp', 'armor', 'damage', 'attackSpeed', 'moveSpeed', 'critChance', 'critMult', 'range', 'dodgeCooldown'] as const)
      .map((k) => {
        const d = preview?.diff[k];
        const fromLvl = lb[k] ? `<i class="lvl">+${STAT_LABELS[k][1](lb[k]!).replace(/^%/, '%')}</i>` : '';
        if (d === undefined) return `<div><span>${STAT_LABELS[k][0]}</span><b>${STAT_LABELS[k][1](s[k])}${fromLvl}</b></div>`;
        const better = k === 'dodgeCooldown' ? d < 0 : d > 0;
        return `<div><span>${STAT_LABELS[k][0]}</span><b class="${better ? 'up' : 'down'}">${STAT_LABELS[k][1](s[k])} → ${STAT_LABELS[k][1](preview!.after[k])}</b></div>`;
      })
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
    this.root.querySelector<HTMLInputElement>('#chk-stats')!.checked = this.settings.showStats;
    this.root.querySelector<HTMLInputElement>('#chk-fps30')!.checked = this.settings.fps30;
    this.root.querySelector<HTMLInputElement>('#chk-dynres')!.checked = this.settings.dynRes;
  }
}
