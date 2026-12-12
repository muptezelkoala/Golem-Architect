// Aşama 17: enemy HP / damage (levels.json enemyBalance), hits to kill for a level-1 golem, Ground Slam
// never kills alone, camps (warriors) + drop chances, iron mine nodes (gather / regrow / placement),
// decor clean-up (no non-gatherable rocks / logs) + node reachability, NPC prompt labels.
import { readFileSync } from 'node:fs';
import { ACTIVATION, CAMPS, DEFAULT_LOADOUT, ENEMIES, ENEMIES_RAW, LEVELS, LOOT, NPC_ROLES, NPCS, VILLAGES, WORLD } from '../src/sim/data';
import { TICK_RATE } from '../src/sim/constants';
import { npcInteractables } from '../src/sim/interact';
import { StaticGrid } from '../src/sim/collision';
import { dealDamage, skillDamage } from '../src/sim/systems/combat';
import { gatherTicks, NODES, NODES_DATA, nodeSiteProblem, defaultPlacementCtx, placeNodes, respawnTicks } from '../src/sim/nodes';
import { World } from '../src/sim/World';
import { applyGolemStats } from '../src/sim/golemStats';
import { computeStats, SKILLS_BY_ID } from '../src/sim/data';
import { villageMix, type WorldLayout } from '../src/world/layout';
import themes from '../src/data/themes.json' with { type: 'json' };
import villageJson from '../src/data/village.json' with { type: 'json' };

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} balance: ${m}`);
  if (!c) bad++;
};

const TYPES = ['mage', 'rogue', 'minion', 'warrior'] as const;

// 1. HP order, mage damage, XP untouched.
{
  const hp = (t: string) => ENEMIES[t].hp;
  ok(hp('warrior') > hp('minion') && hp('minion') > hp('rogue') && hp('rogue') > hp('mage'), `can sırası savaşçı ${hp('warrior')} > er ${hp('minion')} > haydut ${hp('rogue')} > büyücü ${hp('mage')}`);
  const others = ['minion', 'rogue', 'warrior'].map((t) => ENEMIES[t].attack.damage);
  const avg = others.reduce((a, b) => a + b, 0) / others.length;
  const k = ENEMIES.mage.attack.damage / avg;
  ok(k > 1.15 && k < 1.35, `büyücü hasarı ${ENEMIES.mage.attack.damage} = diğerlerinin ort. ${avg.toFixed(1)} × ${k.toFixed(2)}`);
  ok(TYPES.every((t) => ENEMIES[t].xp === ENEMIES_RAW[t].xp && ENEMIES[t].level === ENEMIES_RAW[t].level), 'XP / seviye değişmedi');
  ok(LEVELS.enemyBalance?.hpScale === 1 && TYPES.every((t) => ENEMIES[t].hp === Math.round(ENEMIES_RAW[t].hp * LEVELS.enemyBalance!.hpScale * (LEVELS.enemyBalance!.hp[t] ?? 1))), 'can = ham × hpScale × tür çarpanı (levels.json)');
}

function golemWorld(seed: number) {
  const w = new World(seed);
  const p = w.spawnPlayer(DEFAULT_LOADOUT, 0, 0, 0, { level: 1, xp: 0 });
  return { w, p };
}

// 2. Basic-attack hits to kill (level-1 starting golem), seeded: mage ~4, rogue ~5, minion ~7, warrior ~12.
{
  const want: Record<string, [number, number]> = { mage: [3.5, 4.6], rogue: [4.5, 5.5], minion: [6.4, 7.5], warrior: [11, 13] };
  const { w, p } = golemWorld(3);
  for (const t of TYPES) {
    let hits = 0;
    const N = 300;
    for (let i = 0; i < N; i++) {
      const e = w.spawnEnemy(t, 1, 0);
      while (w.isAlive(e) && e.hp > 0) (dealDamage(w, p, e, p.attack.damage, 0), hits++);
      w.despawn(e.id);
      // the kill XP levels the golem up: back to the level-1 starting golem
      p.level = 1;
      p.xp = 0;
      applyGolemStats(p, computeStats(DEFAULT_LOADOUT, 1));
    }
    const m = hits / N;
    ok(m >= want[t][0] && m <= want[t][1], `${t}: ort. ${m.toFixed(2)} vuruş (hedef ${want[t].join('–')})`);
  }
}

// 3. Ground Slam alone never kills (even a forced crit at the top of the damage spread).
{
  const { p } = golemWorld(4);
  const def = SKILLS_BY_ID.get('groundSlam')!;
  const max = Math.round(skillDamage(p, def) * 1.1 * p.attack.critMult);
  for (const t of TYPES) ok(max - ENEMIES[t].armor < ENEMIES[t].hp, `${t}: Yer Vuruşu en çok ${max - ENEMIES[t].armor} < can ${ENEMIES[t].hp}`);
  let died = 0;
  for (let s = 1; s <= 200; s++) {
    const g = golemWorld(s);
    for (const t of TYPES) {
      const e = g.w.spawnEnemy(t, 1 + (TYPES.indexOf(t) % 2), 1);
      dealDamage(g.w, g.p, e, skillDamage(g.p, def), 0, true);
      if (!g.w.isAlive(e) || e.hp <= 0) died++;
    }
  }
  ok(died === 0, `200 seed × 4 tür, zorunlu kritik Yer Vuruşu: ${died} ölüm`);
  // a stronger golem is not limited by this (sanity: level 20 with the same limbs one-shots a mage on a crit)
  const strong = golemWorld(9).p;
  applyGolemStats(strong, computeStats(DEFAULT_LOADOUT, 20));
  ok(skillDamage(strong, def) > skillDamage(p, def), 'seviyeyle Yer Vuruşu güçlenir (sınır yalnız Sv 1 başlangıç)');
}

// 4. Camps: warriors 3 at the east camp, spread to the others, cap respected; drop chances.
{
  const count = (id: string, enemy: string) => CAMPS.camps.find((c) => c.id === id)?.members.find((m) => m.enemy === enemy)?.count ?? 0;
  ok(count('east', 'warrior') === 3 && count('west', 'warrior') === 1 && count('southwest', 'warrior') === 1, 'savaşçı: Doğu 3, Batı 1, Güneybatı 1');
  const camps = CAMPS.camps.reduce((s, c) => s + c.members.reduce((n, m) => n + m.count, 0), 0);
  const raiders = VILLAGES.reduce((s, v) => s + (v.raiders?.members.reduce((n, m) => n + m.count, 0) ?? 0), 0);
  ok(camps + raiders <= ACTIVATION.maxActive && CAMPS.camps.every((c) => c.members.reduce((n, m) => n + m.count, 0) <= 8), `kamp yaratıkları ${camps} + yağmacı ${raiders} ≤ ${ACTIVATION.maxActive}, kamp başına ≤ 8`);
  const ch = (e: string, m: string) => LOOT.drops[e].find((d) => d.material === m)?.chance;
  ok(ch('minion', 'wood') === 0.25 && ch('rogue', 'wood') === 0.15, `Tahta düşüşü: er ${ch('minion', 'wood')}, haydut ${ch('rogue', 'wood')}`);
  const iron = (e: string) => LOOT.drops[e].find((d) => d.material === 'iron');
  ok(iron('warrior')?.chance === 0.5 && iron('warrior')?.max === 2 && iron('mage')?.chance === 0.1, 'Demir düşüşü değişmedi (savaşçı 0,5 × 1-2, büyücü 0,1)');
}

// 5. Iron mines: 8 nodes, rock model, gather 1.5 s / regrow 240 s / 1-2 Demir Hurdası, deterministic placement.
{
  const t = NODES_DATA.types.iron;
  ok(t && t.material === 'iron' && t.model === NODES_DATA.types.rock.model && t.yield[0] === 1 && t.yield[1] === 2, 'demir madeni: kaya modeli, Demir Hurdası 1-2');
  ok(gatherTicks('iron') === Math.round(1.5 * TICK_RATE) && respawnTicks('iron') === 240 * TICK_RATE && gatherTicks('log') === Math.round(NODES_DATA.gatherSec * TICK_RATE), 'toplama 1,5 sn, yeniden oluşma 240 sn (diğer türler ortak değerde)');
  const irons = NODES.filter((n) => n.type === 'iron');
  ok(irons.length === 8, `8 demir madeni (${irons.length})`);
  const ctx = defaultPlacementCtx();
  ok(irons.every((n) => !nodeSiteProblem(n.x, n.z, { ...NODES_DATA.placement }, ctx)), 'yol/köy/kamp savaş alanı/su dışında');
  const nearCamp = irons.filter((n) => CAMPS.camps.some((c) => Math.hypot(n.x - c.x, n.z - c.z) < 30)).length;
  const far = irons.filter((n) => Math.hypot(n.x, n.z) > 45).length;
  ok(nearCamp >= 3 && far >= 4, `kamp çevresinde ${nearCamp}, orta/uzak bölgede ${far}`);
  ok(JSON.stringify(placeNodes(NODES_DATA, ctx, WORLD.walkHalf ?? WORLD.halfSize)) === JSON.stringify(NODES), 'yerleşim deterministik');
  // gather + regrow in the sim
  const { w, p } = golemWorld(6);
  w.spawnNodes();
  const i = w.nodes.findIndex((n) => n.type === 'iron');
  p.pos.x = w.nodes[i].x + 1;
  p.pos.z = w.nodes[i].z;
  w.step([{ type: 'Gather', entityId: p.id, node: i }]);
  let got = 0, ticks = 0;
  while (got === 0 && ticks < 120) {
    w.step([]);
    ticks++;
    for (const e of w.events) if (e.type === 'gather' && e.what === 'done') got = e.count;
  }
  ok(got >= 1 && got <= 2 && (p.materials?.iron ?? 0) === got && Math.abs(ticks + 1 - gatherTicks('iron')) <= 1, `toplama ${ticks + 1} tick, +${got} Demir Hurdası`);
  const at = w.nodeState[i].regrowAt;
  ok(at - w.tick >= 240 * TICK_RATE - 2 && at - w.tick <= 240 * TICK_RATE, `tükendi, ${((at - w.tick) / TICK_RATE).toFixed(0)} sn sonra yeniden oluşur`);
  ok(NODES.length <= 45, `toplam düğüm ${NODES.length} ≤ 45`);
}

// 6. Decor clean-up: no stand-alone rocks / logs / stumps; every node reachable after the re-bake.
{
  const banned = /^k_(log|stump|stone_(large|small))/;
  const decor = (themes as unknown as Record<string, { decor: { id: string }[] }>)[WORLD.theme].decor.map((d) => d.id);
  ok(!decor.some((d) => banned.test(d)), `tema dekorunda kaya/kütük yok (${decor.length} kural)`);
  ok(!villageJson.items.some((i) => /^k_stone_small|^k_planks/.test(i.model)), 'köy molozu (taş, tahta yığını) yok');
  const base = JSON.parse(readFileSync(new URL('../public/world/meadow.json', import.meta.url), 'utf8')) as WorldLayout;
  for (const rep of [false, true]) {
    const g = new StaticGrid(villageMix(base, () => rep).colliders);
    const blocked = NODES.filter((n) => {
      // an approach spot within reach (range - 0.3) free for a golem-sized body
      for (let a = 0; a < 16; a++) {
        const r = NODES_DATA.range - 0.3;
        if (!g.hits(n.x + Math.cos((a * Math.PI) / 8) * r, n.z + Math.sin((a * Math.PI) / 8) * r, 0.7)) return false;
      }
      return true;
    });
    ok(blocked.length === 0, `${rep ? 'onarılmış' : 'harap'} köy: her düğüme yanaşılabilir${blocked.length ? ' — kapalı: ' + blocked.map((n) => n.id).join(',') : ''}`);
  }
}

// 7. NPC prompt by role; the smith opens "Üret" directly.
{
  const label = new Map(npcInteractables().map((i) => [i.npc, i.label]));
  const by = (role: string) => NPCS.filter((n) => n.role === role).map((n) => label.get(n.id));
  ok(by('smith').every((l) => l === 'Üret') && by('trader').every((l) => l === 'Ticaret') && by('master').every((l) => l === 'Yetenek Geliştir'), 'Demirci "Üret", Tüccar "Ticaret", Usta "Yetenek Geliştir"');
  ok(by('elder').every((l) => l === 'Konuş') && by('gatherer').every((l) => l === 'Konuş'), 'diğerleri "Konuş"');
  ok(NPC_ROLES.smith.direct === true && NPCS.find((n) => n.role === 'smith')?.open === 'craft' && NPC_ROLES.trader.direct === true && NPC_ROLES.master.direct === true, 'Demirci, Tüccar, Usta diyaloğu atlar (Aşama 18)');
}

if (bad) {
  console.log(`${bad} FAIL`);
  process.exit(1);
}
