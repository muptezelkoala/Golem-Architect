// Aşama 17: spawn point by village state (new game + death), safe zone flag (safeZoneFrom),
// well healing (rate, conditions, pause after damage, '+' events).
import { readFileSync } from 'node:fs';
import { computeStats, DEFAULT_LOADOUT, NPCS, VILLAGES, WORLD, type VillageProgress } from '../src/sim/data';
import { TICK_RATE } from '../src/sim/constants';
import { PLACED, safeZonesOf, zoneAt } from '../src/sim/interact';
import { StaticGrid } from '../src/sim/collision';
import { dealDamage } from '../src/sim/systems/combat';
import { World } from '../src/sim/World';
import { forceVillageState, respawnPoint, safeZoneOn, spawnVillages, villageSaves, wellHealPerSec } from '../src/sim/village';
import { villageMix, type WorldLayout } from '../src/world/layout';
import { makeBotWorld } from '../tools/bot/bot';

let bad = 0;
const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} well: ${m}`);
  if (!c) bad++;
};

const V = VILLAGES[0];
const W = V.well!;
const wellX = V.x + W.x, wellZ = V.z + W.z;
const elder = NPCS.find((n) => n.id === 'elder')!;

// 1. Spawn point per state: outside (by the elder's outside spot) until repaired, then by the well.
{
  const states: VillageProgress[] = ['invaded', 'cleared', 'repairing', 'repaired'];
  const base = JSON.parse(readFileSync(new URL('../public/world/meadow.json', import.meta.url), 'utf8')) as WorldLayout;
  for (const s of states) {
    const at = respawnPoint({ [V.id]: s });
    const dv = Math.hypot(at.x - V.x, at.z - V.z);
    const grid = new StaticGrid(villageMix(base, () => s === 'repaired').colliders);
    const free = !grid.hits(at.x, at.z, 0.8);
    if (s === 'repaired') {
      const dw = Math.hypot(at.x - wellX, at.z - wellZ);
      ok(dv < V.safeRadius && dw <= W.radius && free, `${s}: köy içinde kuyu yanında (${at.x.toFixed(1)}, ${at.z.toFixed(1)}; kuyuya ${dw.toFixed(1)} u, engel yok)`);
    } else {
      const de = Math.hypot(at.x - (V.x + elder.outside!.x), at.z - (V.z + elder.outside!.z));
      ok(dv > V.safeRadius + V.exitMargin && de < 4 && free, `${s}: köy dışında Muhtar yanında (köye ${dv.toFixed(1)} u, Muhtar'a ${de.toFixed(1)} u, engel yok)`);
    }
  }
  // New game (bot world = Game.startWorld without a save): starts at the same point.
  const inv = makeBotWorld(1).player.pos, rep = makeBotWorld(1, 'clean').player.pos;
  const a = respawnPoint({ [V.id]: 'invaded' }), b = respawnPoint({ [V.id]: 'repaired' });
  ok(inv.x === a.x && inv.z === a.z && rep.x === b.x && rep.z === b.z, 'yeni oyun: harap köyde dışarıda, onarılmışta kuyu yanında doğar');
}

// 2. Safe zone: from `cleared` by default (unchanged), safeZoneFrom 'repaired' moves it.
{
  ok((V.safeZoneFrom ?? 'cleared') === 'cleared', 'safeZoneFrom varsayılan cleared');
  ok(!safeZoneOn(V, 'invaded') && safeZoneOn(V, 'cleared') && safeZoneOn(V, 'repairing') && safeZoneOn(V, 'repaired'), 'cleared: güvenli bölge cleared ve sonrasında açık');
  const late = { safeZoneFrom: 'repaired' as const };
  ok(!safeZoneOn(late, 'cleared') && !safeZoneOn(late, 'repairing') && safeZoneOn(late, 'repaired'), "safeZoneFrom 'repaired': yalnız onarılınca açık");
  const w = mk('cleared').w;
  ok(zoneAt(w.safeZones, V.x, V.z) >= 0, 'cleared köyde bölge gerçekten açık (dünya)');
}

function mk(state: VillageProgress, at = { x: wellX + 1, z: wellZ }) {
  const w = new World(5);
  w.halfSize = WORLD.halfSize;
  w.walkHalf = WORLD.walkHalf ?? WORLD.halfSize;
  w.safeZones = safeZonesOf(VILLAGES);
  w.interactables = PLACED;
  const p = w.spawnPlayer(DEFAULT_LOADOUT, at.x, at.z, 0, { level: 1, xp: 0 });
  spawnVillages(w, villageSaves({ [V.id]: { state: 'invaded', sec: 0 } }));
  if (state !== 'invaded') forceVillageState(w, V.id, state);
  return { w, p };
}
function heal(w: World, p: { id: number }, sec: number): { total: number; events: number } {
  let total = 0, events = 0;
  for (let i = 0; i < sec * TICK_RATE; i++) {
    w.step([]);
    for (const e of w.events) if (e.type === 'heal' && e.id === p.id) (total += e.amount), events++;
  }
  return { total, events };
}

// 3. Healing rate: starting level-1 golem max HP / fullSec, absolute (a bigger max HP takes longer).
{
  const rate = wellHealPerSec(V);
  const start = computeStats(DEFAULT_LOADOUT, 1).maxHp;
  ok(Math.abs(rate - start / W.fullSec) < 1e-9 && W.fullSec === 30 && W.radius === 3, `hız ${rate.toFixed(2)} can/sn = ${start} / ${W.fullSec} sn`);
  const { w, p } = mk('cleared');
  p.hp = 1;
  const r = heal(w, p, 10);
  ok(Math.abs(r.total - rate * 10) <= rate && r.events >= 9 && r.events <= 10, `10 sn kuyuda: +${r.total} (${r.events} '+' olayı)`);
  const big = mk('repaired');
  big.p.maxHp = 1000;
  big.p.hp = 100;
  const r2 = heal(big.w, big.p, 10);
  ok(Math.abs(r2.total - r.total) <= rate, `mutlak hız: maks. can 1000 iken de +${r2.total} / 10 sn`);
  // full from 1 HP: about fullSec for the starting golem
  const f = mk('repairing');
  f.p.hp = 1;
  let t = 0;
  while (f.p.hp < f.p.maxHp && t < 60 * TICK_RATE) (f.w.step([]), t++);
  ok(Math.abs(t / TICK_RATE - W.fullSec) <= 1.5, `başlangıç golemi 1 candan ${(t / TICK_RATE).toFixed(1)} sn'de dolar`);
}

// 4. Conditions: not while invaded, not outside the radius, not at full HP.
{
  const inv = mk('invaded');
  inv.p.maxHp = inv.p.hp = 1e6;
  inv.p.hp -= 500;
  const r = heal(inv.w, inv.p, 3);
  ok(r.total === 0, 'invaded köyde kuyu iyileştirmez');
  const far = mk('cleared', { x: wellX + W.radius + 0.6, z: wellZ });
  far.p.hp = 10;
  ok(heal(far.w, far.p, 3).total === 0, 'yarıçap dışında iyileşme yok');
  const full = mk('cleared');
  ok(heal(full.w, full.p, 3).events === 0, "can doluyken '+' yok");
}

// 5. Damage pauses it hurtPauseSec.
{
  const { w, p } = mk('cleared');
  w.safeZones = []; // in a cleared village the well is inside the safe zone (no damage there); the pause matters where it is off
  p.hp = 10;
  heal(w, p, 2);
  const enemy = w.spawnEnemy('minion', p.pos.x + 30, p.pos.z);
  dealDamage(w, enemy, p, 3, 0);
  const hp0 = p.hp;
  const pause = heal(w, p, W.hurtPauseSec - 0.2);
  ok(pause.total === 0 && p.hp === hp0, `hasar sonrası ${W.hurtPauseSec} sn duraklama`);
  const after = heal(w, p, 2);
  ok(after.total > 0, `duraklama bitince sürer (+${after.total})`);
}

if (bad) {
  console.log(`${bad} FAIL`);
  process.exit(1);
}
