extends GutTest
## Aşama 23.7 loot change (data/port/sim.json lootMode "direct"): kill drops go straight into the killer's inventory,
## nothing lies on the ground; a full inventory queues the rest (pending, merged by type, capped, saved) and moves it
## in when a place frees up. Same rolls / ids / "drop" events as ground mode (combat golden unchanged).

var none: Array[Dictionary] = []


func _enemy(w: SimWorld, type: String, x: float, z: float) -> SimEntity:
	var e: SimEntity = w.spawn_enemy(type, x, z)
	e.facing = PI
	return e


func _kills(w: SimWorld, g: SimEntity, n: int) -> Array[Dictionary]:
	var evs: Array[Dictionary] = []
	for i: int in n:
		var e: SimEntity = _enemy(w, "warrior", 1.0, 0.0)
		w.events.clear()
		Combat.deal_damage(w, g, e, 100000.0, 0.0)
		evs.append_array(w.events)
	return evs


func _fill(w: SimWorld, g: SimEntity) -> void:
	g.inventory.clear()
	g.materials.clear()
	var limb: String = (w.data.limbs_by_id.keys() as Array)[0]
	for i: int in int(w.data.loot["inventorySlots"]):
		g.inventory.append(limb)


func test_default_mode_is_direct() -> void:
	assert_eq(str(SimFixture.data().k["port"]["lootMode"]), "direct")
	assert_eq(SimFixture.bare_world(1).loot_mode, "direct")


func test_kill_adds_to_inventory_nothing_on_ground() -> void:
	var w: SimWorld = SimFixture.bare_world(21)
	var g: SimEntity = SimFixture.golem(w, 0.0, 0.0)
	var evs: Array[Dictionary] = _kills(w, g, 40)
	assert_eq(w.pickups.size(), 0, "nothing lies on the ground")
	var dropped: Dictionary = {}
	var gained: Dictionary = {}
	for ev: Dictionary in evs:
		if ev["type"] == "drop":
			dropped[ev["material"]] = int(dropped.get(ev["material"], 0)) + int(ev["count"])
		elif ev["type"] == "lootGain":
			gained[ev["material"]] = int(gained.get(ev["material"], 0)) + int(ev["count"])
	assert_gt(dropped.size(), 1)
	assert_eq(gained, dropped, "every drop reaches the inventory")
	for m: String in dropped:
		if m == Loot.GOLD_ID:
			assert_eq(g.gold, int(dropped[m]))
		else:
			assert_eq(int(g.materials.get(m, 0)), int(dropped[m]))


func test_same_drop_events_as_ground_mode() -> void:
	var a: SimWorld = SimFixture.bare_world(22)
	var b: SimWorld = SimFixture.bare_world(22)
	b.loot_mode = "ground"
	var ea: Array[Dictionary] = _kills(a, SimFixture.golem(a, 0.0, 0.0), 30)
	var eb: Array[Dictionary] = _kills(b, SimFixture.golem(b, 0.0, 0.0), 30)
	var da: Array = []
	var db: Array = []
	for ev: Dictionary in ea:
		if ev["type"] == "drop":
			da.append([ev["id"], ev["material"], ev["count"], ev["x"], ev["z"]])
	for ev: Dictionary in eb:
		if ev["type"] == "drop":
			db.append([ev["id"], ev["material"], ev["count"], ev["x"], ev["z"]])
	assert_gt(da.size(), 10)
	assert_eq(da, db, "same rolls, ids and positions")
	assert_eq(a.loot_rng.state, b.loot_rng.state)
	assert_eq(a.next_id, b.next_id)
	assert_gt(b.pickups.size(), 0, "ground mode still drops stacks")


func test_full_inventory_queues_then_transfers() -> void:
	var w: SimWorld = SimFixture.bare_world(23)
	var g: SimEntity = SimFixture.golem(w, 0.0, 0.0)
	_fill(w, g)
	var evs: Array[Dictionary] = _kills(w, g, 20)
	assert_gt(g.pending_loot.size(), 0, "nothing fits: queued")
	var queued: int = 0
	for p: Dictionary in g.pending_loot:
		queued += int(p["n"])
	var seen: Dictionary = {}
	for p: Dictionary in g.pending_loot:
		assert_false(seen.has(p["id"]), "materials merge into one entry")
		seen[p["id"]] = true
	var pend_ev: int = 0
	for ev: Dictionary in evs:
		if ev["type"] == "lootPending":
			pend_ev += int(ev["count"])
	assert_eq(pend_ev, queued)
	# Free two places: the oldest queued types move in on the next transfer tick.
	g.inventory.pop_back()
	g.inventory.pop_back()
	var before: int = g.pending_loot.size()
	w.tick = 0
	w.step(none)
	assert_eq(g.pending_loot.size(), before - 2, "two new types fit")
	g.inventory.clear()
	for i: int in w.pending_every:
		w.step(none)
	assert_eq(g.pending_loot.size(), 0, "all moved in once room exists")


func test_pending_cap_and_limbs() -> void:
	var w: SimWorld = SimFixture.bare_world(24)
	var g: SimEntity = SimFixture.golem(w, 0.0, 0.0)
	_fill(w, g)
	var limb: String = (w.data.limbs_by_id.keys() as Array)[2]
	w.events.clear()
	for i: int in w.pending_max + 3:
		Loot.deliver(w, g, limb, 1)
	assert_eq(g.pending_loot.size(), w.pending_max, "capped (data pendingLootMax)")
	var lost: int = 0
	for ev: Dictionary in w.events:
		if ev["type"] == "lootLost":
			lost += int(ev["count"])
	assert_eq(lost, 3)
	# Materials still merge into an existing entry when the queue is full.
	g.pending_loot[0] = {"id": "bone", "n": 1}
	Loot.deliver(w, g, "bone", 4)
	assert_eq(int(g.pending_loot[0]["n"]), 5)


func test_gather_overflow_goes_to_pending_in_direct_mode() -> void:
	var w: SimWorld = SimFixture.bare_world(25)
	var g: SimEntity = SimFixture.golem(w, 0.0, 0.0)
	_fill(w, g)
	assert_eq(Loot.give_or_drop(w, g, "wood", 3, 5.0, 0.0), 0)
	assert_eq(w.pickups.size(), 0)
	assert_eq(g.pending_loot, [{"id": "wood", "n": 3}])


func test_save_model_round_trip_with_pending() -> void:
	var w: SimWorld = SimFixture.bare_world(26)
	var g: SimEntity = SimFixture.golem(w, 0.0, 0.0)
	g.materials["bone"] = 7
	g.gold = 42
	g.pending_loot.append({"id": "iron", "n": 2})
	g.pending_loot.append({"id": (w.data.limbs_by_id.keys() as Array)[1], "n": 1})
	var txt: String = JSON.stringify(SaveModel.golem_to_dict(g))
	var h: SimEntity = SimFixture.golem(w, 3.0, 0.0)
	SaveModel.apply_golem(h, JSON.parse_string(txt))
	assert_eq(h.materials, {"bone": 7})
	assert_eq(h.gold, 42)
	assert_eq(h.pending_loot, g.pending_loot)
	assert_eq(h.inventory, g.inventory)
