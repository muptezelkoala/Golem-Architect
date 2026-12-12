// Shared limb display (golem screen, craft screen): names, stat labels, the limb card.
import type { LimbDef, SlotId } from '../sim/data';
import { SLOT_ICONS } from './icons';

export const SLOT_NAMES: Record<SlotId, string> = { head: 'Kafa', chest: 'Göğüs', arm_l: 'Sol Kol', arm_r: 'Sağ Kol', leg_l: 'Sol Bacak', leg_r: 'Sağ Bacak' };
export const SLOT_SHORT: Record<SlotId, string> = { head: 'Kafa', chest: 'Göğüs', arm_l: 'S.Kol', arm_r: 'Sğ.Kol', leg_l: 'S.Bacak', leg_r: 'Sğ.Bacak' };
export const RARITY_NAMES = { common: 'Sıradan', rare: 'Nadir', epic: 'Destansı', legendary: 'Efsanevi' };
export const STAT_LABELS: Record<string, [string, (v: number) => string]> = {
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

/** One limb as a card button (equipped slot, inventory item, craft recipe). */
export function limbCard(l: LimbDef | undefined, slot: SlotId, attrs: string, cls = ''): string {
  const r = l?.rarity ?? 'common';
  const stats = Object.entries(l?.stats ?? {})
    .map(([k, v]) => {
      const [name, fmt] = STAT_LABELS[k] ?? [k, String];
      const val = v as number;
      return `<i>${name} ${val > 0 ? '+' : ''}${k === 'critChance' ? `%${Math.round(val * 100)}` : fmt(val).replace(/^%/, '')}</i>`;
    })
    .join('');
  return `<button class="slot rarity-${r} ${cls}" ${attrs}>
      <span class="slot-icon">${SLOT_ICONS[slot]}</span>
      <span class="slot-info"><small>${SLOT_NAMES[slot]} · ${RARITY_NAMES[r]} · Sv ${l?.level ?? 1}</small><b>${l?.name ?? '-'}</b><em>${stats}</em></span>
    </button>`;
}
