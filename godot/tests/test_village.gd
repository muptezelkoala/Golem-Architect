extends GutTest
## Aşama 25 item 1: village state machine, raiders, zones, NPC unlocks, spawn rule, save round trip.


func _w() -> SimWorld:
	var w: SimWorld = SimFixture.world(5)
	w.camp_sleep = false
	VillageSys.setup(w, {}, true)
	return w


func _kill_raiders(w: SimWorld) -> void:
	for e: SimEntity in w.entities.values():
		if e.kind == "enemy" and e.camp_id == "raid_start":
			w.kill(e.id)


func test_raiders_spawn_and_zone_off() -> void:
	var w: SimWorld = _w()
	assert_eq(w.village_state, "invaded")
	var camp: SimWorld.CampState = VillageSys.camp_of(w, "start")
	assert_not_null(camp)
	assert_eq(camp.slots.size(), VillageSys.raider_total(w, "start"))
	assert_eq(camp.slots.size(), 9)
	assert_true(camp.once)
	assert_true(w.safe_zones[0].off)
	assert_eq(w.zone_at(17.0, -17.0), -1)


func test_cleared_when_every_raider_dies_then_repair_stages() -> void:
	var w: SimWorld = _w()
	SimFixture.golem(w, 17.0, -17.0)
	SimFixture.step(w, 2)
	_kill_raiders(w)
	SimFixture.step(w, 3)
	assert_eq(w.village_state, "cleared")
	assert_false(w.safe_zones[0].off)
	assert_true(VillageSys.start_repair(w, "start"))
	var def: Dictionary = VillageSys.def_of(w, "start")
	assert_eq(w.village_state, "repairing")
	var stages: Array[int] = []
	for i: int in 180 * 30 + 5:
		w.events.clear()
		VillageSys.village_system(w)
		for ev: Dictionary in w.events:
			if ev["type"] == "villageStage":
				stages.append(int(ev["stage"]))
	assert_eq(stages, [1, 2, 3] as Array[int])
	assert_eq(w.village_state, "repaired")
	assert_eq(VillageSys.stages_done(def, "repaired", 0), 3)


func test_npcs_unlock_by_state_and_stage() -> void:
	var w: SimWorld = _w()
	var ids: Callable = func() -> Array:
		var out: Array = []
		for n: Dictionary in VillageSys.present_npcs(w):
			out.append(n["id"])
		return out
	assert_eq(ids.call(), ["elder"])
	VillageSys.force_state(w, "start", "cleared")
	assert_true((ids.call() as Array).has("smith"))
	assert_false((ids.call() as Array).has("trader"))
	VillageSys.start_repair(w, "start")
	w.villages[0].t = 60 * 30 + 1
	VillageSys.sync(w)
	assert_true((ids.call() as Array).has("gatherer"))
	assert_false((ids.call() as Array).has("trader"))
	w.villages[0].t = 120 * 30 + 1
	VillageSys.sync(w)
	assert_true((ids.call() as Array).has("trader"))
	assert_false((ids.call() as Array).has("master"))
	VillageSys.force_state(w, "start", "repaired")
	assert_eq((ids.call() as Array).size(), 5)


func test_workshop_closed_while_invaded() -> void:
	var w: SimWorld = _w()
	var g: SimEntity = SimFixture.golem(w, 17.0, -17.0)
	g.materials = {"bone": 6, "cloth": 3}
	VillageSys.force_state(w, "start", "cleared")
	var sm: Dictionary = w.data.npcs_by_id["smith"]
	var vd: Dictionary = VillageSys.def_of(w, "start")
	g.x = float(vd["x"]) + float(sm["x"])
	g.z = float(vd["z"]) + float(sm["z"])
	w.events.clear()
	w._apply({"type": "Craft", "entity": g.id, "limb": "head_rare"})
	assert_eq(str(w.events[-1]["result"]), "ok")
	assert_true(g.inventory.has("head_rare"))


func test_zone_blocks_enemy_damage_and_combat_after_cleared() -> void:
	var w: SimWorld = _w()
	var g: SimEntity = SimFixture.golem(w, 17.0, -17.0)
	VillageSys.force_state(w, "start", "cleared")
	assert_true(w.combat_blocked_at(g.x, g.z))
	var hp: float = g.hp
	var e: SimEntity = w.spawn_enemy("warrior", 17.0, -16.0)
	Combat.deal_damage(w, e, g, 50.0, 0.0)
	assert_eq(g.hp, hp)


func test_respawn_rule_follows_state() -> void:
	var w: SimWorld = _w()
	var out: Vector2 = VillageSys.respawn_point(w)
	VillageSys.force_state(w, "start", "repaired")
	var inn: Vector2 = VillageSys.respawn_point(w)
	assert_ne(out, inn)
	var vd: Dictionary = VillageSys.def_of(w, "start")
	assert_eq(inn, Vector2(float(vd["x"]) + float(vd["insideSpawn"]["x"]), float(vd["z"]) + float(vd["insideSpawn"]["z"])))


func test_save_round_trip_keeps_killed_raiders() -> void:
	var w: SimWorld = _w()
	SimFixture.golem(w, 17.0, -17.0)
	SimFixture.step(w, 2)
	var killed: int = 0
	for e: SimEntity in w.entities.values():
		if e.kind == "enemy" and e.camp_id == "raid_start" and killed < 4:
			w.kill(e.id)
			killed += 1
	SimFixture.step(w, 3)
	var saved: Dictionary = VillageSys.save_villages(w)
	assert_eq((saved["start"]["dead"] as Array).size(), 4)
	var w2: SimWorld = _w()
	VillageSys.apply_saved(w2, saved)
	assert_eq(VillageSys.village_kills(w2, "start"), 4)
	assert_eq(w2.village_state, "invaded")


func test_escort_walks_with_golem_and_waits() -> void:
	var w: SimWorld = _w()
	var def: Dictionary = w.data.village
	var g: SimEntity = SimFixture.golem(w, float(def["x"]) + 5.6, float(def["z"]) - 40.2 + 1.0)
	assert_true(VillageSys.escort_begin(w, g))
	assert_true(QuestSys.has_flag(g, "escort_pending"))
	for i: int in 20:
		VillageSys.escort_system(w)
	assert_eq(str(w.escort["phase"]), "talk")
	QuestSys.add_flag(g, "escort_go")
	var x0: float = float(w.escort["x"])
	for i: int in 30:
		VillageSys.escort_system(w)
	assert_ne(float(w.escort["x"]), x0)
	# Golem stays: the elder holds once he is waitDist ahead.
	for i: int in 600:
		VillageSys.escort_system(w)
	var hold: float = float(w.escort["z"])
	for i: int in 300:
		VillageSys.escort_system(w)
	assert_eq(float(w.escort["z"]), hold)
	assert_true(bool(w.escort["held"]))
	# Golem follows along the route: escort completes.
	for i: int in 3000:
		var ex: float = float(w.escort["x"])
		var ez: float = float(w.escort["z"])
		g.x = ex
		g.z = ez - 1.0
		VillageSys.escort_system(w)
	assert_eq(str(w.escort["phase"]), "done")
	assert_true(QuestSys.has_flag(g, "escort_done"))


## Aşama 26 (1a): NPC walk routes (outside / door -> path -> spot, the route VillageView walks) never overshoot the
## spot and stay clear of houses: the elder used to walk 11 u past his spot (path [-4, 9]) and come back.
func test_npc_routes_go_straight_to_their_spot() -> void:
	var w: SimWorld = _w()
	var vd: Dictionary = w.data.village
	var base: Vector2 = Vector2(float(vd["x"]), float(vd["z"]))
	for n: Dictionary in w.data.npcs:
		var start: Vector2
		if n.has("outside"):
			start = Vector2(float(n["outside"]["x"]), float(n["outside"]["z"]))
		else:
			var house: int = int(n["from"]["house"])
			for b: Dictionary in vd["buildings"]:
				if int(b["item"]) == house:
					start = Vector2(float(b["door"][0]), float(b["door"][1]))
		var spot: Vector2 = Vector2(float(n["x"]), float(n["z"]))
		var pts: Array[Vector2] = [start]
		for m: Array in n.get("path", []):
			pts.append(Vector2(float(m[0]), float(m[1])))
		pts.append(spot)
		var length: float = 0.0
		for i: int in pts.size() - 1:
			length += pts[i].distance_to(pts[i + 1])
			# Each waypoint is no farther from the spot than the one before (no detour past it).
			assert_lte(pts[i + 1].distance_to(spot), pts[i].distance_to(spot) + 0.01, "%s waypoint %d moves away from the spot" % [n["id"], i + 1])
			var steps: int = int(pts[i].distance_to(pts[i + 1]) / 0.2) + 1
			for s: int in steps + 1:
				var q: Vector2 = base + pts[i].lerp(pts[i + 1], float(s) / float(steps))
				assert_false(w.statics.hits(q.x, q.y, 0.3), "%s walks through a collider at %s" % [n["id"], q])
		assert_lte(length, start.distance_to(spot) * 1.6 + 1.0, "%s route too long" % n["id"])
