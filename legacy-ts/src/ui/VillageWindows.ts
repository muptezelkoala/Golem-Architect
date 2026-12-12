import { MATERIAL_GLYPHS } from './icons';
/**
 * Village windows (Aşama 16): Ticaret (trader, R4), Yetenek Geliştir (master,
 * R13) and the opening story (R11). DOM only; the screens live in Menus' markup
 * (data-screen trade / master / intro), the game passes plain data in and gets
 * the player's choices back through callbacks (trades / upgrades go to the sim
 * as commands). The run stays paused while any of them is open.
 */
const esc = (t: string) => t.replace(/&/g, '&amp;').replace(/</g, '&lt;');

export interface TradeRow {
  id: string;
  name: string;
  color: string;
  have: number;
  /** Aşama 20: a place is free for this material (type already carried or a free inventory place). */
  canTake: boolean;
  stock: number;
  buy: number;
  sell: number;
}
export interface TradeView {
  gold: number;
  restockSec: number;
  rows: TradeRow[];
}
export interface MasterSkillView {
  id: string;
  name: string;
  rank: number;
  max: number;
  unlocked: boolean;
  unlockLevel: number;
  next: { rank: number; level: number; gold: number; mats: { name: string; color: string; have: number; need: number }[] } | null;
  /** Why the upgrade button is off ('' = it can be pressed). */
  why: string;
}
export interface MasterView {
  gold: number;
  level: number;
  skills: MasterSkillView[];
}

export interface VillageWindowCallbacks {
  tradeData(): TradeView | null;
  /** Returns a short refusal text ('' = done). */
  onTrade(material: string, count: number, buy: boolean): string;
  masterData(): MasterView | null;
  onRankUp(skill: string): string;
  onClose(): void;
  onIntroDone(): void;
}

export const goldText = (n: number): string => n.toLocaleString('tr-TR');

export class VillageWindows {
  private buy = true;
  private qty = new Map<string, number>();
  private introPages: { title: string; text: string }[] = [];
  private introAt = 0;
  private readonly trade: HTMLElement;
  private readonly master: HTMLElement;
  private readonly intro: HTMLElement;

  constructor(root: HTMLElement, private readonly cb: VillageWindowCallbacks) {
    this.trade = root.querySelector<HTMLElement>('.trade-body')!;
    this.master = root.querySelector<HTMLElement>('.master-body')!;
    this.intro = root.querySelector<HTMLElement>('[data-screen="intro"] .intro-box')!;
    root.querySelectorAll('[data-act="vw-close"]').forEach((b) => b.addEventListener('click', () => cb.onClose()));
    this.trade.addEventListener('click', (e) => {
      const b = (e.target as HTMLElement).closest<HTMLButtonElement>('button');
      if (!b || b.disabled) return;
      if (b.dataset.mode) {
        this.buy = b.dataset.mode === 'buy';
        this.qty.clear();
        return this.renderTrade();
      }
      const id = b.dataset.m;
      if (!id) return;
      const q = this.qty.get(id) ?? 1;
      if (b.dataset.d) {
        this.qty.set(id, Math.max(1, Math.min(99, q + Number(b.dataset.d))));
        return this.renderTrade();
      }
      const why = cb.onTrade(id, q, this.buy);
      this.renderTrade(why);
    });
    this.master.addEventListener('click', (e) => {
      const b = (e.target as HTMLElement).closest<HTMLButtonElement>('button[data-sk]');
      if (!b || b.disabled) return;
      this.renderMaster(cb.onRankUp(b.dataset.sk!));
    });
    this.intro.addEventListener('click', (e) => {
      const b = (e.target as HTMLElement).closest<HTMLButtonElement>('button[data-intro]');
      if (!b) return;
      if (b.dataset.intro === 'skip' || this.introAt >= this.introPages.length - 1) return cb.onIntroDone();
      this.introAt++;
      this.renderIntro();
    });
  }

  openTrade(): void {
    this.buy = true;
    this.qty.clear();
    this.renderTrade();
  }

  renderTrade(msg = ''): void {
    const d = this.cb.tradeData();
    if (!d) return;
    const rows = d.rows
      .map((r) => {
        const max = this.buy ? Math.min(r.stock, r.canTake ? Number.MAX_SAFE_INTEGER : 0, r.buy > 0 ? Math.floor(d.gold / r.buy) : 0) : r.have;
        let q = Math.max(1, Math.min(this.qty.get(r.id) ?? 1, Math.max(1, max)));
        this.qty.set(r.id, q);
        const price = (this.buy ? r.buy : r.sell) * q;
        const can = max >= 1;
        return `<div class="trade-row"><span class="mat-chip"><span class="mat-ic" style="color:${r.color}">${MATERIAL_GLYPHS[r.id] ?? ''}</span>${esc(r.name)}<small>×${r.have}</small></span>
          <span class="tr-info">${this.buy ? `${r.buy} Altın · stok ${r.stock}` : `${r.sell} Altın`}</span>
          <span class="qty"><button class="qbtn" data-m="${r.id}" data-d="-1">−</button><b>${q}</b><button class="qbtn" data-m="${r.id}" data-d="1">+</button></span>
          <button class="big tr-go" data-m="${r.id}"${can ? '' : ' disabled'}>${this.buy ? 'Al' : 'Sat'} · ${price}</button></div>`;
      })
      .join('');
    this.trade.innerHTML = `<div class="gold-line"><span class="gold-chip">◆ ${goldText(d.gold)} Altın</span><span class="sub small">Stok ${Math.ceil(d.restockSec)} sn sonra yenilenir · oyun duraklatıldı</span></div>
      <div class="seg"><button data-mode="buy" class="${this.buy ? 'on' : ''}">Satın al</button><button data-mode="sell" class="${this.buy ? '' : 'on'}">Sat</button></div>
      <p class="vw-msg">${esc(msg)}</p><div class="trade-list">${rows}</div>`;
  }

  renderMaster(msg = ''): void {
    const d = this.cb.masterData();
    if (!d) return;
    const cards = d.skills
      .map((s) => {
        const nx = s.next;
        const cost = nx
          ? `<div class="sk-meta"><span class="${d.level >= nx.level ? 'ok' : 'no'}">Seviye ${nx.level} (sende ${d.level})</span><span class="${d.gold >= nx.gold ? 'ok' : 'no'}">◆ ${goldText(nx.gold)} Altın</span></div>
             <div class="mat-row">${nx.mats.map((m) => `<span class="mat-chip${m.have >= m.need ? '' : ' none'}"><i style="background:${m.color}"></i>${esc(m.name)}<small>${m.have}/${m.need}</small></span>`).join('')}</div>`
          : '<div class="sk-meta"><span>En yüksek rank</span></div>';
        const label = nx ? `Yükselt → Rank ${nx.rank}` : 'Tamam';
        return `<div class="skill-card${s.unlocked ? '' : ' locked'}"><div class="sk-head"><b>${esc(s.name)}</b><span class="sk-state">Rank ${s.rank}/${s.max}</span></div>${cost}
          <button class="big tr-go" data-sk="${s.id}"${s.why || !nx ? ' disabled' : ''}>${s.why && nx ? esc(s.why) : label}</button></div>`;
      })
      .join('');
    this.master.innerHTML = `<div class="gold-line"><span class="gold-chip">◆ ${goldText(d.gold)} Altın</span><span class="sub small">Oyun duraklatıldı</span></div><p class="vw-msg">${esc(msg)}</p><div class="skill-list">${cards}</div>`;
  }

  openIntro(pages: { title: string; text: string }[]): void {
    this.introPages = pages;
    this.introAt = 0;
    this.renderIntro();
  }

  private renderIntro(): void {
    const p = this.introPages[this.introAt];
    if (!p) return this.cb.onIntroDone();
    const last = this.introAt >= this.introPages.length - 1;
    const dots = this.introPages.map((_, i) => `<i class="${i === this.introAt ? 'on' : ''}"></i>`).join('');
    this.intro.innerHTML = `<h2>${esc(p.title)}</h2><p class="intro-text">${esc(p.text)}</p><div class="intro-dots">${dots}</div>
      <div class="intro-actions"><button class="big alt" data-intro="skip">Geç</button><button class="big" data-intro="next">${last ? 'Başla' : 'İleri'}</button></div>`;
  }
}

/** Refusal texts (sim result codes -> Turkish). */
export const TRADE_WHY: Record<string, string> = {
  gold: 'Yetersiz Altın',
  stock: 'Tüccarın stoğu yetmiyor',
  full: 'Bu kadar taşıyamazsın',
  materials: 'Elinde o kadar yok',
  goldCap: 'Altın üst sınırı dolu',
  count: 'Geçersiz miktar',
  unknown: 'Bu mal alınıp satılmıyor',
};
export const RANK_WHY: Record<string, string> = {
  max: 'En yüksek rank',
  locked: 'Yetenek kilitli',
  level: 'Seviye yetersiz',
  gold: 'Yetersiz Altın',
  materials: 'Malzeme eksik',
  unknown: 'Bilinmeyen yetenek',
};
