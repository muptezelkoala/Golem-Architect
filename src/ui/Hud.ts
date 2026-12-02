import { ICONS } from './icons';

/** In-run HUD: stylized HP bar, wave counter, banners, stats. */
export class Hud {
  readonly root: HTMLElement;
  private hpFill: HTMLElement;
  private hpTrail: HTMLElement;
  private hpText: HTMLElement;
  private wave: HTMLElement;
  private banner: HTMLElement;
  readonly stats: HTMLElement;
  private shown = '';
  private trail = 1;
  private bannerT = 0;

  constructor(parent: HTMLElement, onPause: () => void) {
    parent.insertAdjacentHTML(
      'beforeend',
      `<div id="hud" class="hidden">
         <div id="hp">
           <div class="hp-icon">${ICONS.heart}</div>
           <div class="hp-bar"><div class="hp-trail"></div><div class="hp-fill"></div><div class="hp-shine"></div><span class="hp-text"></span></div>
         </div>
         <div id="wave"></div>
         <div id="stats"></div>
         <div id="banner"></div>
         <button id="btn-pause" aria-label="Duraklat">${ICONS.pause}</button>
         <div id="vignette"></div>
       </div>`,
    );
    this.root = parent.querySelector('#hud')!;
    this.hpFill = this.root.querySelector('.hp-fill')!;
    this.hpTrail = this.root.querySelector('.hp-trail')!;
    this.hpText = this.root.querySelector('.hp-text')!;
    this.wave = this.root.querySelector('#wave')!;
    this.banner = this.root.querySelector('#banner')!;
    this.stats = this.root.querySelector('#stats')!;
    this.root.querySelector('#btn-pause')!.addEventListener('click', onPause);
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

  setWave(index: number, total: number, enemies: number): void {
    this.wave.innerHTML = index < 0 ? '' : `<b>Dalga ${index + 1}/${total}</b><span>${ICONS.skull}${enemies}</span>`;
  }

  showBanner(text: string, sub = ''): void {
    this.banner.innerHTML = `<div>${text}</div>${sub ? `<small>${sub}</small>` : ''}`;
    this.banner.classList.remove('show');
    void this.banner.offsetWidth; // restart the CSS animation
    this.banner.classList.add('show');
    this.bannerT = 2;
  }

  update(dt: number): void {
    if (this.bannerT > 0) {
      this.bannerT -= dt;
      if (this.bannerT <= 0) this.banner.classList.remove('show');
    }
  }
}
