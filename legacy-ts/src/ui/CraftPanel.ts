import { MATERIAL_GLYPHS } from './icons';
import { LIMBS_BY_ID, LOOT, MATERIALS, MATERIALS_BY_ID, NPC_ROLES, RECIPES, SLOTS, VILLAGES_BY_ID, type SlotId } from '../sim/data';
import { PLACED } from '../sim/interact';
import { canCraft, craft } from '../sim/craft';
import { slotsUsed, type Materials } from '../sim/inventory';
import { limbCard, SLOT_SHORT } from './limbCard';

/** Carried materials as chips (color, name, amount / stack). Golem screen and craft screen. */
export function materialChips(mats: Readonly<Materials>, sources?: (id: string) => string[]): string {
  return MATERIALS.map((m) => {
    const src = sources?.(m.id) ?? [];
    const from = src.length ? `<em class="mat-src">Kaynak: ${src.join(', ')}</em>` : '';
    return `<span class="mat-chip${(mats[m.id] ?? 0) === 0 ? ' none' : ''}${sources ? ' with-src' : ''}"><span class="mat-ic" style="color:${m.color}">${MATERIAL_GLYPHS[m.id] ?? ''}</span>${m.name} <b>×${mats[m.id] ?? 0}</b>${from}</span>`;
  }).join('');
}

/**
 * Craft screen ("Atölye", step 6): recipe list with cost vs carried amount and
 * "Üret" (disabled when materials are missing or the limb inventory is full).
 * Self-contained: it only needs a host element, the shared materials and limb
 * inventory, and a callback: it runs at the village craft station (5d) and, with
 * `?devcraft=1`, as a golem-screen tab. Crafting itself is sim/craft.ts (deterministic).
 */
/** Recipe book: the craft stations that can make a recipe (villages.json openCraft interactables). */
export function whereMade(village: string | null): string {
  // Aşama 18 (R22): the smith NPC is the only place to craft (the workshop station is gone).
  const st = PLACED.filter((it) => it.craft && (!village || it.village === village)).map((it) => ({ ...it, label: NPC_ROLES.smith?.label ?? 'Demirci' }));
  return st.length ? st.map((it) => `${it.label} (${VILLAGES_BY_ID.get(it.village)?.name ?? it.village})`).join(', ') : 'henüz yok';
}

export class CraftPanel {
  private filter: SlotId | 'all' = 'all';
  private note = '';

  constructor(
    private readonly el: HTMLElement,
    private readonly mats: Materials,
    private readonly inv: string[],
    private readonly onCrafted: (limbId: string) => void,
    /**
     * 'station': the village workshop in a run (5d); 'menu': the dev golem-screen tab (`?devcraft=1`);
     * 'book' (Aşama 10): the pause menu's read-only recipe book: same cards, no "Üret", plus where it is made.
     */
    readonly where: 'station' | 'menu' | 'book' = 'menu',
  ) {}

  /** Panel opened again (5f): the last "crafted" note belongs to the previous visit. */
  open(): void {
    this.note = '';
    this.render();
  }

  /** Last note shown (tests). */
  get lastNote(): string {
    return this.note;
  }

  render(): void {
    const used = slotsUsed(this.inv, this.mats);
    const full = used >= LOOT.inventorySlots;
    const recipes = RECIPES.filter((r) => {
      const l = LIMBS_BY_ID.get(r.limb);
      return l && (this.filter === 'all' || l.slot === this.filter);
    });
    this.el.innerHTML = `
      <p class="sub small">${
        this.where === 'book'
          ? 'Tarif defteri: ne gerektiğini ve nerede üretildiğini gösterir. Üretim köyde Demirci\'de yapılır.'
          : `Yaratıkların köylerden yağmaladığı materyallerle uzuv üret. Üretilen uzuv envantere girer; ana menüdeki Golem ekranından takılır.${this.where === 'menu' ? ' (Geliştirme: ?devcraft=1)' : ''}`
      }</p>
      <div class="mat-list">${materialChips(this.mats)}</div>
      <div class="inv-filter craft-filter">${(['all', ...SLOTS] as const)
        .map((f) => `<button data-f="${f}" class="${this.filter === f ? 'on' : ''}">${f === 'all' ? 'Tümü' : SLOT_SHORT[f]}</button>`)
        .join('')}</div>
      ${this.note ? `<p class="craft-note">${this.note}</p>` : ''}
      <p class="sub small craft-cap${full ? ' full' : ''}">Envanter yeri ${used} / ${LOOT.inventorySlots}${full ? ' · dolu: üretmek için yer aç' : ''}</p>
      <div class="recipes">${recipes
        .map((r) => {
          const l = LIMBS_BY_ID.get(r.limb)!;
          const check = canCraft(this.mats, this.inv, r.limb);
          const cost = Object.entries(r.cost)
            .map(([id, n]) => {
              const have = this.mats[id] ?? 0;
              const m = MATERIALS_BY_ID.get(id);
              return `<span class="${have >= n ? 'ok' : 'short'}"><span class="mat-ic" style="color:${m?.color ?? '#fff'}">${MATERIAL_GLYPHS[id] ?? ''}</span>${m?.name ?? id} ${have}/${n}</span>`;
            })
            .join('');
          const why = check === 'materials' ? 'Eksik materyal' : check === 'inventoryFull' ? 'Envanter dolu' : '';
          return `<div class="recipe${check === 'ok' ? ' can' : ''}">
            ${limbCard(l, l.slot, 'tabindex="-1"', 'static')}
            <div class="cost">${cost}</div>
            ${
              this.where === 'book'
                ? `<p class="where">Nerede: ${whereMade(r.village)}${check === 'ok' ? ' · <b class="ok">malzeme yeterli</b>' : ''}</p>`
                : `<button class="big craft-btn" data-craft="${r.limb}" ${check === 'ok' ? '' : 'disabled'}>${why || 'Üret'}</button>`
            }
          </div>`;
        })
        .join('')}</div>`;
    this.el.querySelectorAll<HTMLButtonElement>('[data-f]').forEach((b) =>
      b.addEventListener('click', () => {
        this.filter = b.dataset.f as SlotId | 'all';
        this.note = '';
        this.render();
      }),
    );
    if (this.where === 'book') return; // read-only: no craft path at all
    this.el.querySelectorAll<HTMLButtonElement>('[data-craft]').forEach((b) =>
      b.addEventListener('click', () => {
        const id = b.dataset.craft!;
        if (craft(this.mats, this.inv, id) !== 'ok') return;
        this.note = `${LIMBS_BY_ID.get(id)?.name} üretildi, envantere eklendi.`;
        this.onCrafted(id);
        this.render();
      }),
    );
  }
}
