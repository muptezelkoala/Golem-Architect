import { TICK_RATE } from './constants';
import { quantizeStat, type GolemStats } from './data';
import type { Entity } from './entity';

const secondsToTicks = (s: number) => Math.max(1, Math.round(s * TICK_RATE));

/**
 * Golem stats -> entity fields (spawn and every level-up use this, so limbs and
 * level bonus are always summed the same way). Health is left to the caller.
 */
export function applyGolemStats(e: Entity, s: GolemStats): void {
  e.moveSpeed = s.moveSpeed;
  e.maxHp = Math.round(s.maxHp);
  e.armor = quantizeStat(s.armor);
  e.dodge.cooldownTotal = secondsToTicks(s.dodgeCooldown);
  e.attack = {
    kind: 'melee',
    damage: quantizeStat(s.damage),
    range: s.range,
    arc: 140,
    windupTotal: 4,
    windupTicks: e.attack.windupTicks,
    cooldownTotal: secondsToTicks(0.55 / s.attackSpeed),
    cooldownTicks: e.attack.cooldownTicks,
    critChance: s.critChance,
    critMult: s.critMult,
  };
}
