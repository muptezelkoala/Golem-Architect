import { TICK_RATE } from './constants';
import { quantizeStat, skillRank, SKILLS_BY_ID, type GolemStats, type SkillDef } from './data';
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
  // Skill cooldowns with the golem's rank multipliers (R13).
  for (const sk of e.skills) {
    const def = SKILLS_BY_ID.get(sk.id);
    if (def) sk.cooldownTotal = skillCooldownTicks(e, def);
  }
}

/** Skill cooldown in ticks: skills.json cooldown × the golem's rank cooldown multiplier. */
export const skillCooldownTicks = (e: Entity, def: SkillDef): number =>
  secondsToTicks(def.cooldown * skillRank(def, e.skillRanks?.[def.id] ?? 1).cooldown);
