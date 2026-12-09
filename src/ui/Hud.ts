import { MARKER } from '../sim/data';
import { ICONS } from './icons';
import { goldText } from './VillageWindows';
import { TABS, tabIcon, type Rect, type TabId } from './tabBar';

/** In-run HUD: stylized HP bar, banners, stats. */
export class Hud {
  readonly root: HTMLElement;
  private hpFill: HTMLElement;
  private hpTrail: HTMLElement;
  private hpText: HTMLElement;
  private banner: HTMLElement;
  readonly stats: HTMLElement;
  private shown = '';
  private trail = 1;
  private bannerT = 0;
  private readonly fade: HTMLElement;
  private readonly fadeText: HTMLElement;
  private fadeShown = -1;
  private readonly xpFill: HTMLElement;
  private readonly xpText: HTMLElement;
  private readonly lvl: HTMLElement;
  private xpShown = '';

  /** Interaction prompt (5d): shown near an interactable, tap runs its action. */
  readonly interact: HTMLButtonElement;
  private interactShown = '';
  onInteract: () => void = () => {};

  constructor(parent: HTMLElement, onPause: () => void) {
    parent.insertAdjacentHTML(
      'beforeend',
      `<div id="hud" class="hidden">
         <div id="hud-tl">
         <div id="hp">
           <div class="hp-icon">${ICONS.heart}</div>
           <div class="hp-bar"><div class="hp-trail"></div><div class="hp-fill"></div><div class="hp-shine"></div><span class="hp-text"></span></div>
         </div>
         <div id="xp"><span class="lvl"><small>Sv</small><b>1</b></span><div class="xp-bar"><div class="xp-fill"></div><span class="xp-text"></span></div></div>
         <div id="gold"><i></i><span>0</span></div>
         <div id="quest" hidden></div>
         <div id="stats"></div>
         </div>
         <div id="toast"></div>
         <div id="npc-mark" hidden></div>
         <div class="node-mark" hidden></div><div class="node-mark" hidden></div><div class="node-mark" hidden></div>
         <div id="banner"></div>
         <button id="btn-interact" hidden></button>
         <div id="stress" class="hidden"></div>
         <div id="tabbar">${TABS.map((t) => `<button data-tab="${t.id}" aria-label="${t.label}">${tabIcon(t.id)}<span>${t.label}</span></button>`).join('')}</div>
         <button id="btn-pause" aria-label="Duraklat">${ICONS.pause}</button>
       </div>`,
    );
    // Death fade: above the HUD and the controls, below the menus.
    parent.insertAdjacentHTML('beforeend', '<div id="death-fade"><span></span></div>');
    this.fade = parent.querySelector('#death-fade')!;
    this.fadeText = this.fade.querySelector('span')!;
    this.root = parent.querySelector('#hud')!;
    this.hpFill = this.root.querySelector('.hp-fill')!;
    this.hpTrail = this.root.querySelector('.hp-trail')!;
    this.hpText = this.root.querySelector('.hp-text')!;
    this.banner = this.root.querySelector('#banner')!;
    this.xpFill = this.root.querySelector('.xp-fill')!;
    this.xpText = this.root.querySelector('.xp-text')!;
    this.lvl = this.root.querySelector('#xp .lvl b')!;
    this.stats = this.root.querySelector('#stats')!;
    this.root.querySelector('#btn-pause')!.addEventListener('click', onPause);
    this.root.querySelectorAll<HTMLButtonElement>('#tabbar button').forEach((b) =>
      b.addEventListener('pointerdown', (e) => {
        e.preventDefault();
        e.stopPropagation();
        this.onTab(b.dataset.tab as TabId);
      }),
    );
    this.interact = this.root.querySelector('#btn-interact')!;
    // pointerdown like the action buttons: reacts while the other thumb is on the joystick.
    this.interact.addEventListener('pointerdown', (e) => {
      e.preventDefault();
      e.stopPropagation();
      this.onInteract();
    });
  }

  /** Aşama 18 (R21): tab bar buttons open the window (the game pauses). */
  onTab: (t: TabId) => void = () => {};
  /** Place the tab bar (UiLayout.onTabBar). */
  setTabBar(r: Rect): void {
    const el = this.root.querySelector<HTMLElement>('#tabbar')!;
    el.style.left = `${r.x}px`;
    el.style.top = `${r.y}px`;
    el.style.width = `${r.w}px`;
    el.style.height = `${r.h}px`;
  }

  private questShown: string | null = null;
  private toastT = 0;

  /** Active quest, one line under the XP bar (null hides it). DOM touched only on change. */
  setQuest(text: string | null): void {
    if (text === this.questShown) return;
    this.questShown = text;
    const el = this.root.querySelector<HTMLElement>('#quest')!;
    el.hidden = !text;
    // 5h: quest name on top, progress ("Tahta 7/10, Taş 0/8, ...") below in full (no ellipsis).
    const i = text ? text.indexOf(' · ') : -1;
    el.replaceChildren();
    if (!text) return;
    const name = document.createElement('small');
    name.textContent = i >= 0 ? text.slice(0, i) : text;
    el.appendChild(name);
    if (i >= 0) {
      const prog = document.createElement('span');
      prog.textContent = text.slice(i + 3);
      el.appendChild(prog);
    }
  }

  private markShown = '';
  private markStyled = false;
  private markX = -1;
  private markY = -1;

  /** NPC quest marker (5f, "!" / "?"): DOM only, moved with a transform; null hides it. */
  setMarker(kind: string | null, x = 0, y = 0): void {
    const el = this.root.querySelector<HTMLElement>('#npc-mark')!;
    if (!this.markStyled) {
      // size / outline from villages.json (marker), as CSS variables
      this.markStyled = true;
      el.style.setProperty('--mark-size', `${MARKER.sizePx}px`);
      el.style.setProperty('--mark-outline', `${MARKER.outlinePx}px`);
    }
    const k = kind ?? '';
    if (k !== this.markShown) {
      this.markShown = k;
      el.hidden = !kind;
      el.textContent = k;
      el.classList.toggle('turnin', kind === '?');
    }
    if (!kind) return;
    const rx = Math.round(x), ry = Math.round(y);
    if (rx === this.markX && ry === this.markY) return;
    this.markX = rx;
    this.markY = ry;
    el.style.transform = `translate(${rx}px, ${ry}px) translate(-50%, -100%)`;
  }

  /** Short warning near the bottom (1.4 s); repeats while shown are ignored. */
  toast(text: string): void {
    if (this.toastT > 0) return;
    const el = this.root.querySelector<HTMLElement>('#toast')!;
    el.textContent = text;
    el.classList.remove('show');
    void el.offsetWidth;
    el.classList.add('show');
    this.toastT = 1.4;
  }

  private nodeMarks: HTMLElement[] | null = null;
  private gatherShown = -1;

  /**
   * Gathering node marks (R5): up to three small DOM badges over the nearest ready nodes
   * (screen px). `n` = how many of `pts` are used; the rest are hidden.
   */
  setNodeMarks(pts: readonly { x: number; y: number }[], n: number): void {
    const els = (this.nodeMarks ??= [...this.root.querySelectorAll<HTMLElement>('.node-mark')]);
    for (let i = 0; i < els.length; i++) {
      const on = i < n;
      if (els[i].hidden === on) els[i].hidden = !on;
      if (on) els[i].style.transform = `translate(${pts[i].x.toFixed(0)}px, ${pts[i].y.toFixed(0)}px) translate(-50%, -100%)`;
    }
  }

  /** Gather progress ring on the prompt (0..1), null = not gathering. */
  setGather(progress: number | null): void {
    const k = progress === null ? -1 : Math.round(progress * 40) / 40;
    if (k === this.gatherShown) return;
    this.gatherShown = k;
    this.interact.classList.toggle('gathering', k >= 0);
    if (k >= 0) this.interact.style.setProperty('--gp', `${(k * 360).toFixed(0)}deg`);
  }

  /** Prompt text (null hides it). Touches the DOM only when it changes. */
  setInteract(label: string | null): void {
    const k = label ?? '';
    if (k === this.interactShown) return;
    this.interactShown = k;
    this.interact.hidden = !label;
    if (label) this.interact.innerHTML = `<span class="key">●</span>${label}`;
  }

  /** Live stress-test readout (null hides it). */
  setStress(v: { title?: string; left: number; fps: number; avg: number; min: number; hitches: number; quality: string; chunkMs: number; chunkPending: number } | null): void {
    const el = this.root.querySelector<HTMLElement>('#stress')!;
    el.classList.toggle('hidden', !v);
    if (!v) return;
    const c = (fps: number) => (fps >= 50 ? 'ok' : fps >= 30 ? 'mid' : 'bad');
    el.innerHTML =
      `<b>${v.title ?? 'STRES TESTİ'} · ${Math.ceil(v.left)} sn</b>` +
      `<span class="${c(v.fps)}">Anlık ${v.fps.toFixed(0)}</span>` +
      `<span class="${c(v.avg)}">Ort ${v.avg.toFixed(1)}</span>` +
      `<span class="${c(v.min)}">En düşük ${v.min.toFixed(0)}</span>` +
      `<span>Takılma ${v.hitches}</span>` +
      `<span>Chunk ana thread en çok ${v.chunkMs.toFixed(1)} ms · bekleyen ${v.chunkPending}</span>` +
      `<small>${v.quality}</small>`;
  }

  /** Screen blackout (0..1) and the opacity of its line of text. Cheap when unchanged. */
  setFade(black: number, text: number, line?: string): void {
    const key = black <= 0 ? -2 : Math.round(black * 200) * 1000 + Math.round(text * 100);
    if (key === this.fadeShown) return;
    this.fadeShown = key;
    this.fade.style.opacity = String(black);
    this.fade.style.display = black > 0 ? 'flex' : 'none';
    this.fadeText.style.opacity = String(text);
    if (line !== undefined && this.fadeText.textContent !== line) this.fadeText.textContent = line;
  }

  set visible(v: boolean) {
    this.root.classList.toggle('hidden', !v);
  }

  setHp(hp: number, max: number, dt: number): void {
    const k = max > 0 ? hp / max : 0;
    // Trailing "recent damage" bar catches up after a short delay.
    if (k > this.trail) this.trail = k;
    else this.trail += (k - this.trail) * Math.min(1, dt * 3);
    const key = `${Math.ceil(hp)}|${max}|${this.trail.toFixed(3)}`;
    if (key === this.shown) return;
    this.shown = key;
    this.hpFill.style.transform = `scaleX(${k})`;
    this.hpTrail.style.transform = `scaleX(${this.trail})`;
    this.hpText.textContent = `${Math.ceil(hp)} / ${max}`;
    this.root.querySelector('#hp')!.classList.toggle('low', k < 0.3);
  }

  private goldShown = -1;
  /** Aşama 17: carried gold, small line under the XP bar. DOM touched only on change. */
  setGold(n: number): void {
    if (n === this.goldShown) return;
    this.goldShown = n;
    this.root.querySelector<HTMLElement>('#gold span')!.textContent = goldText(n);
  }

  /** Level badge + XP bar (`need` = Infinity at the max level). Cheap when unchanged. */
  setXp(level: number, xp: number, need: number): void {
    const key = `${level}|${xp}|${need}`;
    if (key === this.xpShown) return;
    const up = this.xpShown !== '' && Number(this.xpShown.split('|')[0]) < level;
    this.xpShown = key;
    this.lvl.textContent = String(level);
    const max = !Number.isFinite(need);
    this.xpFill.style.transform = `scaleX(${max ? 1 : Math.min(1, xp / need)})`;
    this.xpText.textContent = max ? 'EN YÜKSEK SEVİYE' : `${xp} / ${need} XP`;
    if (up) {
      const el = this.root.querySelector('#xp')!;
      el.classList.remove('up');
      void (el as HTMLElement).offsetWidth;
      el.classList.add('up');
    }
  }

  showBanner(text: string, sub = ''): void {
    this.banner.innerHTML = `<div>${text}</div>${sub ? `<small>${sub}</small>` : ''}`;
    this.banner.classList.remove('show');
    void this.banner.offsetWidth; // restart the CSS animation
    this.banner.classList.add('show');
    this.bannerT = 2;
  }

  update(dt: number): void {
    if (this.toastT > 0) this.toastT -= dt;
    if (this.bannerT > 0) {
      this.bannerT -= dt;
      if (this.bannerT <= 0) this.banner.classList.remove('show');
    }
  }
}
