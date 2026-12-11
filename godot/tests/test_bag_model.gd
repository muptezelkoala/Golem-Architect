extends GutTest
## Aşama 24 Bag rules: text list (limbs first by rarity in rarity colour, then materials), info strip (limb stats +
## Equip / Unequip, material name / count / source, never a "no stats" line), equip / unequip / take all commands.

var w: SimWorld
var g: SimEntity


func before_each() -> void:
	w = SimFixture.world(1)
	g = SimFixture.golem(w, 0.0, 0.0)


func test_rows_limbs_first_by_rarity_then_materials() -> void:
	g.inventory.assign(["arm_r_common", "head_legendary", "leg_l_rare", "chest_epic"])
	g.materials = {"stone": 3, "bone": 0, "wood": 5}
	var rows: Array[Dictionary] = BagModel.rows(g.inventory, g.materials, w.data)
	var ids: PackedStringArray = PackedStringArray()
	for r: Dictionary in rows:
		ids.append(str(r["id"]))
	assert_eq(ids.slice(0, 4), PackedStringArray(["head_legendary", "chest_epic", "leg_l_rare", "arm_r_common"]))
	assert_eq(rows[4]["kind"], "material")
	assert_false(ids.has("bone"), "empty stacks are not listed")
	# Materials in materials.json order.
	var order: Array = Array(w.data.materials.keys())
	assert_lt(order.find(ids[4]), order.find(ids[5]))


func test_equip_swaps_and_unequip_needs_a_place() -> void:
	var before: String = str(g.loadout["head"])
	g.inventory.assign(["head_epic"])
	var hp0: int = g.max_hp
	assert_eq(InventoryOps.equip(w, g, 0), "head")
	assert_eq(str(g.loadout["head"]), "head_epic")
	assert_eq(g.inventory[0], before, "old limb back in the same place")
	assert_true(InventoryOps.unequip(w, g, "head"))
	assert_eq(str(g.loadout["head"]), "")
	assert_eq(g.inventory.size(), 2)
	assert_eq(InventoryOps.equip(w, g, 1), "head")
	assert_eq(g.inventory.size(), 1, "equip into an empty slot frees the place")
	# Full inventory: unequip refused, nothing changes.
	for i: int in int(w.data.loot["inventorySlots"]) - 1:
		g.inventory.append("arm_r_common")
	assert_false(InventoryOps.unequip(w, g, "head"))
	assert_eq(str(g.loadout["head"]), "head_epic")
	assert_gt(g.max_hp, 0)
	assert_true(hp0 > 0)


func test_commands_go_through_the_sim() -> void:
	g.inventory.assign(["chest_legendary"])
	var dmg0: float = g.atk_damage
	SimFixture.step(w, 1, [{"type": "Equip", "entity": g.id, "index": 0}] as Array[Dictionary])
	assert_eq(str(g.loadout["chest"]), "chest_legendary")
	SimFixture.step(w, 1, [{"type": "Unequip", "entity": g.id, "slot": "chest"}] as Array[Dictionary])
	assert_eq(str(g.loadout["chest"]), "")
	assert_true(g.inventory.has("chest_legendary"))
	g.pending_loot.append({"id": "stone", "n": 4})
	SimFixture.step(w, 1, [{"type": "TakePending", "entity": g.id}] as Array[Dictionary])
	assert_eq(g.pending_loot.size(), 0)
	assert_eq(int(g.materials.get("stone", 0)), 4)
	assert_true(dmg0 > 0.0)


func test_detail_rules() -> void:
	Sim.start_new(1, false)
	var p: SimEntity = Sim.player()
	p.inventory.assign(["head_rare"])
	p.materials = {"bone": 2}
	var gu: GameUi = GameUi.new()
	add_child_autofree(gu)
	var bag: BagWindow = BagWindow.new(gu)
	add_child_autofree(bag)
	var lim: Dictionary = bag.detail({"kind": "limb", "index": 0}, p)
	assert_eq(lim["action"], "equip")
	assert_gte((lim["lines"] as Array).size(), 3, "name, slot / rarity, stats")
	var eq: Dictionary = bag.detail({"kind": "slot", "slot": "head"}, p)
	assert_eq(eq["action"], "unequip")
	var mat: Dictionary = bag.detail({"kind": "material", "id": "bone"}, p)
	assert_eq(mat["action"], "", "a material has no action")
	var texts: PackedStringArray = PackedStringArray()
	for ln: Array in mat["lines"]:
		texts.append(str(ln[0]))
	var all: String = "\n".join(texts)
	assert_true(all.contains(tr("material.bone")), "name")
	assert_true(all.contains(tr("bag.count") % 2), "count")
	assert_true(all.contains(tr("enemy.minion")), "source enemy")
	assert_false(all.to_lower().contains("stat"), "no stats line for a material")
	# Detail of the empty selection is the hint, no action.
	assert_eq(bag.detail({}, p)["action"], "")


func test_sources() -> void:
	var s: Dictionary = BagModel.sources("stone", w.data, Data.json("nodes"))
	assert_true((s["nodes"] as Array).has("rock"))
	var b: Dictionary = BagModel.sources("bone", w.data, Data.json("nodes"))
	assert_true((b["enemies"] as Array).has("minion"))
