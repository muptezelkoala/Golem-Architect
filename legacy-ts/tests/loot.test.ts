// Loot (step 6): enemies drop materials (never limbs), deterministic per seed,
// ground cap, pickup, stack limits; equip swap + stat recompute.
import { computeStats, DEFAULT_LOADOUT, ENEMIES, LIMBS_BY_ID, LOOT, MATERIALS_BY_ID, type Loadout } from '../src/sim/data';
import { addMaterial, equipFromInventory, previewEquip, slotsUsed } from '../src/sim/inventory';
import { pickupSystem, rollDrop, spawnPickup } from '../src/sim/systems/loot';
import { World } from '../src/sim/World';
import type { SimEvent } from '../src/sim/events';

const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} loot: ${m}`);
  if (!c) process.exit(1);
};

/** Kill `n` enemies of `defId`; returns the drop events in order. */
function drops(seed: number, defId: string, n: number): Extract<SimEvent, { type: 'drop' }>[] {
  const w = new World(seed);
  w.halfSize = 100;
  w.walkHalf = 100;
  const out: Extract<SimEvent, { type: 'drop' }>[] = [];
  for (let i = 0; i < n; i++) {
    const e = w.spawnEnemy(defId, (i % 20) - 10, Math.floor(i / 20) - 10);
    w.events = [];
    rollDrop(w, e);
    for (const ev of w.events) if (ev.type === 'drop') out.push(ev);
    w.pickups.length = 0; // keep the ground cap out of this test
  }
  return out;
}

// 1. Materials only, deterministic, following the table.
{
  for (const id of Object.keys(ENEMIES)) {
    const d = drops(3, id, 300);
    ok(d.every((e) => MATERIALS_BY_ID.has(e.material) && !LIMBS_BY_ID.has(e.material)), `${id}: only materials drop, never limbs (${d.length} stacks)`);
  }
  const a = drops(42, 'warrior', 400), b = drops(42, 'warrior', 400), c = drops(43, 'warrior', 400);
  ok(a.length > 0 && JSON.stringify(a) === JSON.stringify(b), `same seed, same drops (${a.length} stacks from 400 warriors)`);
  ok(JSON.stringify(a) !== JSON.stringify(c), 'another seed, other drops');
  for (const row of LOOT.drops.warrior) {
    const got = a.filter((e) => e.material === row.material);
    const rate = got.length / 400;
    ok(Math.abs(rate - row.chance) < 0.07 && got.every((e) => e.count >= row.min && e.count <= row.max), `warrior ${row.material}: rate ${(rate * 100).toFixed(0)} % ~ ${row.chance * 100} %, amount ${row.min}..${row.max}`);
  }
  const w1 = new World(5), w2 = new World(5);
  const e1 = w1.spawnEnemy('warrior', 0, 0);
  w2.spawnEnemy('warrior', 0, 0);
  for (let i = 0; i < 50; i++) rollDrop(w1, e1);
  ok(w1.rng.state === w2.rng.state, 'drop rolls leave the combat RNG untouched');
  const w3 = new World(9);
  w3.halfSize = 100;
  w3.walkHalf = 100;
  spawnPickup(w3, 'iron', 2, 1, 1);
  w3.lootRng.next();
  const back = World.deserialize(JSON.parse(JSON.stringify(w3.serialize())));
  ok(back.pickups.length === 1 && back.pickups[0].material === 'iron' && back.pickups[0].count === 2 && back.lootRng.state === w3.lootRng.state, 'snapshot round trip keeps pickups + loot RNG');
  const old = { ...w3.serialize(), version: 8, pickups: [{ id: 99, limbId: 'head_rare', x: 0, z: 0, y: 0, born: 0 }] };
  ok(World.deserialize(JSON.parse(JSON.stringify(old)) as never).pickups.length === 0, 'v8 snapshot: old limb pickups are dropped');
  ok(spawnPickup(w3, 'head_rare', 1, 0, 0) === null, 'a limb id cannot be put on the ground');
}

// 2. Ground cap + pickup + stack limit.
{
  const w = new World(1);
  w.halfSize = 100;
  w.walkHalf = 100;
  const p = w.spawnPlayer(DEFAULT_LOADOUT, 50, 50);
  const max = LOOT.pickup.maxOnGround;
  for (let i = 0; i < max + 3; i++) spawnPickup(w, 'wood', 2, -50 + i, -50);
  ok(w.pickups.length === max, `at most ${max} stacks on the ground (${w.pickups.length})`);
  ok(p.materials!.wood === 6, `over the cap the oldest go to the golem (${p.materials!.wood} wood)`);
  w.pickups.length = 0;
  spawnPickup(w, 'cloth', 2, 50.5, 50);
  w.events = [];
  pickupSystem(w);
  ok(w.pickups.length === 0 && p.materials!.cloth === 2 && w.events.some((e) => e.type === 'pickup' && e.count === 2), 'walking over a stack collects it');
  spawnPickup(w, 'cloth', 1, 55, 50);
  pickupSystem(w);
  ok(w.pickups.length === 1, 'a stack out of reach stays on the ground');
  // Aşama 20: no stack limit; a NEW material type needs a free place (100 places: limbs + material types).
  w.pickups.length = 0;
  p.materials!.cloth = 250;
  spawnPickup(w, 'cloth', 3, 50, 50.3);
  w.events = [];
  pickupSystem(w);
  ok(p.materials!.cloth === 253 && w.pickups.length === 0 && !w.events.some((e) => e.type === 'materialFull'), 'yığın sınırsız: 250 + 3 = 253, "dolu" yok');
  const slots = LOOT.inventorySlots;
  p.inventory = Array(slots - Object.values(p.materials!).filter((n) => n > 0).length).fill('head_rare');
  ok(slotsUsed(p.inventory, p.materials!) === slots, `envanter dolu: ${slotsUsed(p.inventory, p.materials!)} / ${slots} yer`);
  delete p.materials!.bone;
  p.inventory.push('head_rare', 'head_rare'); // one place freed by the bone, then 2 limbs: 1 over -> trim
  p.inventory.length = slots - Object.values(p.materials!).filter((n) => n > 0).length;
  spawnPickup(w, 'bone', 4, 50, 50.3);
  w.events = [];
  pickupSystem(w);
  pickupSystem(w);
  ok(!p.materials!.bone && w.pickups.length === 1 && w.pickups[0].count === 4, 'yer yok: yeni tür alınmaz, yığın yerde kalır');
  ok(w.events.filter((e) => e.type === 'materialFull').length === 1, 'yer yok: tek uyarı (her tickte değil)');
  p.inventory.pop();
  pickupSystem(w);
  ok(p.materials!.bone === 4 && w.pickups.length === 0, 'yer açılınca aynı yığın alınır');
  p.materials!.cloth = 100000;
  ok(addMaterial(p.materials!, 'cloth', 7, p.inventory) === 7 && p.materials!.cloth === 100007, 'mevcut türe ekleme: yığın sınırsız (yer gerekmez)');
  const m: Record<string, number> = {};
  ok(addMaterial(m, 'nope', 5) === 0 && addMaterial(m, 'wood', 3) === 3 && addMaterial(m, 'wood', 0) === 0, 'addMaterial: bilinmeyen / sıfır reddedilir, yer varsa alınır');
}

// 3. Equip: swap with the slot, stats recomputed, preview matches.
{
  const lo: Loadout = { ...DEFAULT_LOADOUT };
  const inv = ['leg_l_rare', 'arm_r_legendary'];
  const before = computeStats(lo);
  const pv = previewEquip(lo, 'arm_r_legendary')!;
  const slot = equipFromInventory(lo, inv, 1);
  const after = computeStats(lo);
  const dmg = LIMBS_BY_ID.get('arm_r_legendary')!.stats.damage! - LIMBS_BY_ID.get('arm_r_common')!.stats.damage!;
  ok(slot === 'arm_r' && lo.arm_r === 'arm_r_legendary' && inv[1] === 'arm_r_common', 'equip: into its slot, old limb back in the inventory');
  ok(Math.abs(after.damage - before.damage - dmg) < 1e-9 && Math.abs((pv.diff.damage ?? 0) - dmg) < 1e-9, `damage +${dmg}, preview = real change`);
  ok(equipFromInventory(lo, inv, 9) === null, 'invalid index: nothing happens');
}
