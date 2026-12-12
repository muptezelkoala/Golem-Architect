// Golden data for the Godot port equality check (Aşama 18): seeded, deterministic tables written to docs/golden/*.json.
//   npx tsx tools/dev/golden.ts        (writes)      tests/golden.test.ts regenerates in memory and compares.
import { mkdirSync, writeFileSync } from 'node:fs';
import { computeStats, DEFAULT_LOADOUT, ENEMIES, ECONOMY, SKILLS, skillRank } from '../../src/sim/data';
import { applyGolemStats } from '../../src/sim/golemStats';
import { buyPrice, sellPrice, TRADE_MATERIALS } from '../../src/sim/economy';
import { dealDamage, skillDamage } from '../../src/sim/systems/combat';
import { World } from '../../src/sim/World';
import { PlayBot } from '../bot/bot';

const r2 = (v: number) => Math.round(v * 100) / 100;

/** Bot ideal, seeds 1 and 2: chain times, kills, drops, gold (the port's sim must reproduce these within the tolerance noted in docs/PORT_SPEC.md). */
export function botGolden(): unknown {
  return [1, 2].map((seed) => {
    const r = new PlayBot(seed, 'ideal').run(30);
    return { seed, profile: 'ideal', result: r.result, totalMin: r.totalMin, q1StartMin: r.q1StartMin, q1ReadyMin: r.q1ReadyMin, clearMin: r.clearMin, q2CollectMin: r.q2CollectMin, levelAtClear: r.levelAtClear, levelAtEnd: r.levelAtEnd, deaths: r.deaths, kills: r.kills, dropsByEnemy: r.dropsByEnemy, collected: r.collected, gathered: r.gathered, gold: r.gold, finalTick: r.finalTick, finalPos: r.finalPos };
  });
}

/** Skill raw damage (before variance / crit / armor) per skill, rank and golem level, starting limbs. */
export function skillGolden(): unknown {
  const w = new World(1);
  const out: Record<string, unknown> = {};
  for (const level of [1, 5, 10, 15, 20, 25]) {
    const p = w.spawnPlayer(DEFAULT_LOADOUT, 0, 0, 0, { level, xp: 0 });
    applyGolemStats(p, computeStats(DEFAULT_LOADOUT, level));
    out[`level${level}`] = {
      attackDamage: p.attack.damage,
      skills: Object.fromEntries(SKILLS.map((s) => [s.id, [1, 2, 3].map((rank) => { p.skillRanks = { [s.id]: rank }; return { rank, raw: r2(skillDamage(p, s)), cooldown: r2(s.cooldown * skillRank(s, rank).cooldown), area: skillRank(s, rank).area, duration: skillRank(s, rank).duration }; })])),
    };
    w.despawn(p.id);
  }
  return out;
}

/** Economy: sell / buy price per material, gold per kill range, rank costs. */
export function economyGolden(): unknown {
  return {
    sell: Object.fromEntries(TRADE_MATERIALS().map((m) => [m, sellPrice(m)])),
    buy: Object.fromEntries(TRADE_MATERIALS().map((m) => [m, buyPrice(m)])),
    economy: ECONOMY,
    rankCosts: Object.fromEntries(SKILLS.map((s) => [s.id, s.ranks.map((r) => ({ unlock: r.unlock, cost: r.cost ?? null }))])),
  };
}

/** Enemy HP / damage / armor after enemyBalance and the mean basic-attack hits to kill (level-1 starting golem, 300 seeded kills each). */
export function enemyGolden(): unknown {
  const out: Record<string, unknown> = {};
  for (const [id, d] of Object.entries(ENEMIES)) {
    const w = new World(3);
    const p = w.spawnPlayer(DEFAULT_LOADOUT, 0, 0, 0, { level: 1, xp: 0 });
    let hits = 0;
    const N = 300;
    for (let i = 0; i < N; i++) {
      const e = w.spawnEnemy(id, 1, 0);
      while (w.isAlive(e) && e.hp > 0) (dealDamage(w, p, e, p.attack.damage, 0), hits++);
      w.despawn(e.id);
      p.level = 1;
      p.xp = 0;
      applyGolemStats(p, computeStats(DEFAULT_LOADOUT, 1));
    }
    out[id] = { hp: d.hp, damage: d.attack.damage, armor: d.armor, speed: d.speed, xp: d.xp, level: d.level, meanHitsToKill: r2(hits / N) };
  }
  return out;
}

export const GOLDEN_FILES = { 'bot-ideal.json': botGolden, 'skills.json': skillGolden, 'economy.json': economyGolden, 'enemies.json': enemyGolden } as const;

if (process.argv[1]?.endsWith('golden.ts')) {
  const dir = new URL('../../docs/golden/', import.meta.url);
  mkdirSync(dir, { recursive: true });
  for (const [name, fn] of Object.entries(GOLDEN_FILES)) {
    writeFileSync(new URL(name, dir), JSON.stringify(fn(), null, 1) + '\n');
    console.log('docs/golden/' + name);
  }
}
