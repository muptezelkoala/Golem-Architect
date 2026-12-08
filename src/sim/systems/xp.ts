import { ENEMIES, LEVELS, MAX_LEVEL, quantizeStat, xpForKill, xpToNext } from '../data';
import type { Entity } from '../entity';
import type { World } from '../World';

/**
 * XP and levels (step 3c). A dead enemy gives its XP (enemies.json `xp`,
 * scaled by the level difference, levels.json `levelDiff`) to every living
 * golem within `shareRange`. Enough XP raises the level: the stats grow by
 * `perLevel`, health refills, and a `levelUp` event plays the effect and the
 * "Seviye N" announcement.
 */
export function grantKillXp(world: World, enemy: Entity): void {
  const def = ENEMIES[enemy.defId];
  if (!def?.xp) return;
  const r2 = LEVELS.shareRange * LEVELS.shareRange;
  for (const p of world.entities.values()) {
    if (p.kind !== 'player' || !world.isAlive(p)) continue;
    const dx = p.pos.x - enemy.pos.x, dz = p.pos.z - enemy.pos.z;
    if (dx * dx + dz * dz > r2) continue;
    addXp(world, p, xpForKill(def.xp, enemy.level, p.level));
  }
}

/** Add XP to a golem and apply every level it earns. */
export function addXp(world: World, p: Entity, amount: number): void {
  if (p.level >= MAX_LEVEL) return;
  p.xp = (p.xp ?? 0) + amount;
  world.events.push({ type: 'xp', id: p.id, amount, x: p.pos.x, z: p.pos.z });
  while (p.level < MAX_LEVEL && p.xp >= xpToNext(p.level)) {
    p.xp -= xpToNext(p.level);
    p.level++;
    const g = LEVELS.perLevel;
    p.maxHp += g.maxHp ?? 0;
    p.attack.damage = quantizeStat(p.attack.damage + (g.damage ?? 0));
    p.armor = quantizeStat(p.armor + (g.armor ?? 0));
    if (LEVELS.levelUpHeal) p.hp = p.maxHp;
    world.events.push({ type: 'levelUp', id: p.id, level: p.level, x: p.pos.x, z: p.pos.z });
  }
  if (p.level >= MAX_LEVEL) p.xp = 0;
}
