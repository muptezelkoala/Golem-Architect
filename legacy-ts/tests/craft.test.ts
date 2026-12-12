// Crafting (step 6): recipes / materials data validity, deterministic craft,
// refusals, save v3 with materials and the v1/v2 -> v3 migration.
import { DEFAULT_LOADOUT, ENEMIES, LIMBS, LIMBS_BY_ID, LOOT, MATERIALS, MATERIALS_BY_ID, RECIPES, SLOTS } from '../src/sim/data';
import { canCraft, craft, missingFor } from '../src/sim/craft';
import { sanitizeMaterials } from '../src/sim/inventory';
import { makeSave, parseSave, SAVE_VERSION } from '../src/save/save';

const ok = (c: boolean, m: string) => {
  console.log(`${c ? 'ok  ' : 'FAIL'} craft: ${m}`);
  if (!c) process.exit(1);
};

// 1. JSON validation: materials, recipes, drop tables.
{
  const ids = MATERIALS.map((m) => m.id);
  ok(MATERIALS.length >= 5 && new Set(ids).size === ids.length, `materials: ${ids.length}, unique ids`);
  ok(MATERIALS.every((m) => m.name && /^#[0-9a-f]{6}$/i.test(m.color) && !('stack' in m)), 'materials: name, #rrggbb color, no stack limit (Aşama 20)');
  ok(RECIPES.length >= 8 && new Set(RECIPES.map((r) => r.limb)).size === RECIPES.length, `recipes: ${RECIPES.length}, one per limb`);
  ok(RECIPES.every((r) => LIMBS_BY_ID.has(r.limb)), 'every recipe makes a known limb');
  ok(RECIPES.every((r) => Object.entries(r.cost).length > 0 && Object.entries(r.cost).every(([id, n]) => MATERIALS_BY_ID.has(id) && Number.isInteger(n) && n > 0)), 'every cost: known material, positive whole amount');
  ok(RECIPES.every((r) => r.village === null || typeof r.village === 'string'), 'village field: null or an id');
  const slots = new Set(RECIPES.map((r) => LIMBS_BY_ID.get(r.limb)!.slot));
  const tiers = new Set(RECIPES.map((r) => LIMBS_BY_ID.get(r.limb)!.rarity));
  ok(SLOTS.every((s) => slots.has(s)), 'every slot has a recipe');
  ok(tiers.size >= 3, `rarity tiers with recipes: ${[...tiers].join(', ')}`);
  for (const [enemy, rows] of Object.entries(LOOT.drops)) {
    ok(enemy in ENEMIES && rows.every((d) => MATERIALS_BY_ID.has(d.material) && d.chance > 0 && d.chance <= 1 && Number.isInteger(d.min) && d.min >= 1 && d.max >= d.min), `drop table ${enemy}: known enemy + materials, sane chance / amounts`);
  }
  ok(!LIMBS.some((l) => MATERIALS_BY_ID.has(l.id)), 'limb and material ids do not collide');
}

// 2. Craft: exact cost taken, limb added; refusals change nothing.
{
  const r = RECIPES.find((x) => x.limb === 'arm_r_epic')!;
  const mats: Record<string, number> = {};
  for (const [id, n] of Object.entries(r.cost)) mats[id] = n + 2;
  mats.wood = 7;
  const inv: string[] = [];
  ok(canCraft(mats, inv, 'arm_r_epic') === 'ok', 'enough materials: can craft');
  ok(craft(mats, inv, 'arm_r_epic') === 'ok' && inv.length === 1 && inv[0] === 'arm_r_epic', 'crafted limb goes into the inventory');
  ok(Object.entries(r.cost).every(([id]) => mats[id] === 2) && mats.wood === 7, 'exactly the cost was taken (other materials untouched)');
  const snap = JSON.stringify(mats);
  ok(craft(mats, inv, 'arm_r_epic') === 'materials' && inv.length === 1 && JSON.stringify(mats) === snap, 'missing materials: refused, nothing changes');
  ok(Object.values(missingFor(mats, r)).every((n) => n > 0) && Object.keys(missingFor(mats, r)).length === Object.keys(r.cost).length, 'missingFor lists what is short');
  ok(craft(mats, inv, 'head_common') === 'unknown' && craft(mats, inv, 'nope') === 'unknown', 'no recipe: refused');
  const rich: Record<string, number> = {};
  for (const m of MATERIALS) rich[m.id] = 500;
  const fullInv = Array(LOOT.inventorySlots - MATERIALS.length).fill('head_rare');
  ok(craft(rich, fullInv, 'arm_r_epic') === 'inventoryFull' && rich.iron === 500, 'no free place (limbs + material types = 100): refused, materials kept');
  // The cost may empty a material type: that place is free for the new limb.
  const cost = RECIPES.find((x) => x.limb === 'arm_r_epic')!.cost;
  const tight: Record<string, number> = { ...cost };
  const tightInv = Array(LOOT.inventorySlots - Object.keys(tight).length).fill('head_rare');
  ok(craft(tight, tightInv, 'arm_r_epic') === 'ok' && tightInv.length === LOOT.inventorySlots - Object.keys(cost).length + 1 && Object.keys(tight).length === 0, 'tüm maliyet türleri tükenirse yerleri boşalır: 100/100 iken üretim olur');
  const tight2: Record<string, number> = Object.fromEntries(Object.entries(cost).map(([k, n]) => [k, n + 1]));
  ok(craft(tight2, Array(LOOT.inventorySlots - Object.keys(tight2).length).fill('head_rare'), 'arm_r_epic') === 'inventoryFull', 'türler kalıyorsa yer açılmaz: 100/100 iken üretim reddedilir');
  // Exact amount spends to zero (the key disappears).
  const exact = { ...r.cost };
  craft(exact, [], 'arm_r_epic');
  ok(Object.keys(exact).length === 0, 'spending everything leaves no zero entries');
}

// 3. Save v3: materials kept; v2 (limbs dropped before crafting) and v1 still load.
{
  const lo = { ...DEFAULT_LOADOUT, head: 'head_epic' };
  const s = parseSave(JSON.stringify(makeSave({ level: 4, xp: 12, loadout: lo, inventory: ['chest_rare'], materials: { wood: 12, iron: 3 }, x: 1, z: 2 })))!;
  ok(s.version === SAVE_VERSION && s.golem.materials.wood === 12 && s.golem.materials.iron === 3 && s.golem.inventory[0] === 'chest_rare', 'v3: save -> load keeps materials and limbs');
  const v2 = { version: 2, savedAt: 'x', golem: { level: 5, xp: 7, loadout: lo, inventory: ['leg_l_epic', 'arm_r_legendary'], pos: { x: 3, z: 4 } }, world: { village: 'ruined' } };
  const m2 = parseSave(JSON.stringify(v2))!;
  ok(m2.version === SAVE_VERSION && JSON.stringify(m2.golem.inventory) === JSON.stringify(v2.golem.inventory), 'v2 -> v3: limbs dropped in step 2 stay in the inventory');
  ok(Object.keys(m2.golem.materials).length === 0 && m2.golem.level === 5 && m2.golem.loadout.head === 'head_epic' && m2.world.villages.start.state === 'invaded', 'v2 -> v4: empty materials, rest kept');
  const v1 = { version: 1, savedAt: 'x', golem: { level: 3, xp: 5, loadout: lo, pos: { x: 0, z: 0 } } };
  const m1 = parseSave(JSON.stringify(v1))!;
  ok(m1.version === SAVE_VERSION && m1.golem.inventory.length === 0 && Object.keys(m1.golem.materials).length === 0, 'v1 -> v3: empty inventory and materials');
  const bad = sanitizeMaterials({ wood: 5.7, iron: -3, bone: 9999, nope: 4, cloth: 'x' });
  ok(bad.wood === 5 && !('iron' in bad) && bad.bone === 9999 && !('nope' in bad) && !('cloth' in bad), 'damaged materials: floored, kept whole (no stack cap), unknown dropped');
  ok(Object.keys(sanitizeMaterials([1, 2])).length === 0 && Object.keys(sanitizeMaterials(null)).length === 0, 'non-object materials -> empty');
}
