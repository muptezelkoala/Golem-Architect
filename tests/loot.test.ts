// Loot slice (step 6): deterministic drops, ground cap, pickup, full inventory,
// equip swap + stat recompute, save / load with inventory and old saves.
import { computeStats, DEFAULT_LOADOUT, LIMBS, LIMBS_BY_ID, LOOT, type Loadout } from '../src/sim/data';
import { addToInventory, equipFromInventory, previewEquip, sanitizeInventory } from '../src/sim/inventory';
import { pickupSystem, rollDrop, spawnPickup } from '../src/sim/systems/loot';
import { World } from '../src/sim/World';
import { makeSave, parseSave } from '../src/save/save';

const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} loot: ${m}`);
  if (!c) process.exit(1);
};

/** Kill `n` enemies of `defId` one after another; returns the dropped limb ids in order. */
function drops(seed: number, defId: string, n: number): string[] {
  const w = new World(seed);
  w.halfSize = 100;
  w.walkHalf = 100;
  const out: string[] = [];
  for (let i = 0; i < n; i++) {
    const e = w.spawnEnemy(defId, (i % 20) - 10, Math.floor(i / 20) - 10);
    w.events = [];
    rollDrop(w, e);
    for (const ev of w.events) if (ev.type === 'drop') out.push(ev.limbId);
    w.pickups.length = 0; // keep the ground cap out of this test
  }
  return out;
}

// 1. Determinism: same seed -> same drops; drop rate follows the table.
{
  const a = drops(42, 'warrior', 400);
  const b = drops(42, 'warrior', 400);
  const c = drops(43, 'warrior', 400);
  ok(a.length > 0 && JSON.stringify(a) === JSON.stringify(b), `same seed, same drops (${a.length} of 400 warriors)`);
  ok(JSON.stringify(a) !== JSON.stringify(c), 'another seed, other drops');
  const rate = a.length / 400;
  const want = LOOT.drops.warrior.chance;
  ok(Math.abs(rate - want) < 0.07, `warrior drop rate ${(rate * 100).toFixed(1)} % ~ ${(want * 100).toFixed(0)} %`);
  ok(a.every((id) => LIMBS_BY_ID.has(id)), 'every drop is a known limb');
  const m = drops(7, 'minion', 600).map((id) => LIMBS_BY_ID.get(id)!.rarity);
  ok(!m.includes('legendary'), 'minion table has no legendary: none dropped');
  // Drops use their own RNG stream: combat rolls are not shifted by them.
  const w1 = new World(5), w2 = new World(5);
  const e1 = w1.spawnEnemy('warrior', 0, 0);
  w2.spawnEnemy('warrior', 0, 0);
  for (let i = 0; i < 50; i++) rollDrop(w1, e1);
  ok(w1.rng.state === w2.rng.state, 'drop rolls leave the combat RNG untouched');
  // Snapshot keeps pickups and the loot RNG.
  const w3 = new World(9);
  w3.halfSize = 100;
  w3.walkHalf = 100;
  spawnPickup(w3, 'arm_r_rare', 1, 1);
  w3.lootRng.next();
  const back = World.deserialize(JSON.parse(JSON.stringify(w3.serialize())));
  ok(back.pickups.length === 1 && back.pickups[0].limbId === 'arm_r_rare' && back.lootRng.state === w3.lootRng.state, 'snapshot round trip keeps pickups + loot RNG');
}

// 2. Ground cap + pickup + full inventory.
{
  const w = new World(1);
  w.halfSize = 100;
  w.walkHalf = 100;
  const p = w.spawnPlayer(DEFAULT_LOADOUT, 50, 50);
  p.inventory = [];
  const max = LOOT.pickup.maxOnGround;
  for (let i = 0; i < max + 3; i++) spawnPickup(w, 'head_rare', -50 + i, -50);
  ok(w.pickups.length === max, `at most ${max} pickups on the ground (${w.pickups.length})`);
  ok(p.inventory.length === 3, `over the cap the oldest go to the golem (${p.inventory.length})`);
  // Walk onto one: collected.
  w.pickups.length = 0;
  spawnPickup(w, 'leg_l_epic', 50.5, 50);
  w.events = [];
  pickupSystem(w);
  ok(w.pickups.length === 0 && p.inventory.at(-1) === 'leg_l_epic' && w.events.some((e) => e.type === 'pickup'), 'walking over a pickup collects it');
  // Out of reach: stays.
  spawnPickup(w, 'leg_l_epic', 55, 50);
  pickupSystem(w);
  ok(w.pickups.length === 1, 'a pickup out of reach stays on the ground');
  // Full inventory: stays on the ground, one "full" event only.
  w.pickups.length = 0;
  while (p.inventory.length < LOOT.inventoryCapacity) p.inventory.push('head_common');
  spawnPickup(w, 'chest_epic', 50, 50.3);
  w.events = [];
  pickupSystem(w);
  pickupSystem(w);
  ok(w.pickups.length === 1 && p.inventory.length === LOOT.inventoryCapacity, 'full inventory: the limb stays on the ground');
  ok(w.events.filter((e) => e.type === 'inventoryFull').length === 1, 'full inventory: one message, not one per tick');
  const inv = ['head_common'];
  ok(!addToInventory(inv, 'chest_rare', 1) && inv.length === 1, 'addToInventory refuses past capacity');
  ok(!addToInventory(inv, 'no_such_limb', 5), 'addToInventory refuses unknown limbs');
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
  ok(slot === 'arm_r' && lo.arm_r === 'arm_r_legendary', 'equipped into its own slot');
  ok(inv[1] === 'arm_r_common' && inv.length === 2, 'the old limb went back into the inventory');
  ok(Math.abs(after.damage - before.damage - dmg) < 1e-9, `damage +${dmg} after the swap`);
  ok(Math.abs((pv.diff.damage ?? 0) - dmg) < 1e-9 && Math.abs(pv.after.critChance - after.critChance) < 1e-9, 'preview diff = real change');
  ok(equipFromInventory(lo, inv, 9) === null, 'invalid index: nothing happens');
  // A world golem spawned with the new loadout has the new stats.
  const w = new World(1);
  const p = w.spawnPlayer(lo, 0, 0);
  ok(p.attack.damage === after.damage && p.maxHp === Math.round(after.maxHp), 'spawned golem uses the recomputed stats');
}

// 4. Save / load with the inventory; old saves; damaged data.
{
  const lo: Loadout = { ...DEFAULT_LOADOUT, head: 'head_epic' };
  const inv = ['chest_rare', 'leg_r_legendary'];
  const s = parseSave(JSON.stringify(makeSave({ level: 4, xp: 12, loadout: lo, inventory: inv, x: 1, z: 2 })))!;
  ok(s.version === 2 && s.golem.loadout.head === 'head_epic' && JSON.stringify(s.golem.inventory) === JSON.stringify(inv), 'save -> load keeps loadout and inventory');
  const v1 = { version: 1, savedAt: 'x', golem: { level: 3, xp: 5, loadout: lo, pos: { x: 0, z: 0 } }, world: { village: 'ruined' } };
  const m = parseSave(JSON.stringify(v1))!;
  ok(!!m && m.version === 2 && m.golem.inventory.length === 0 && m.golem.loadout.head === 'head_epic' && m.golem.level === 3, 'v1 save loads: empty inventory, rest kept');
  const bad = parseSave(JSON.stringify({ ...makeSave({ level: 1, xp: 0, loadout: lo, inventory: [], x: 0, z: 0 }), golem: { level: 1, xp: 0, loadout: lo, inventory: ['nope', 5, 'chest_rare', ...Array(40).fill('head_rare')], pos: { x: 0, z: 0 } } }))!;
  ok(bad.golem.inventory[0] === 'chest_rare' && bad.golem.inventory.length === LOOT.inventoryCapacity, 'damaged inventory: unknown entries dropped, capped');
  ok(sanitizeInventory('x').length === 0, 'non-array inventory -> empty');
  ok(LIMBS.every((l) => ['common', 'rare', 'epic', 'legendary'].includes(l.rarity)), 'limb data: 4 rarity tiers');
}
