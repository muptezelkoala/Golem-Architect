extends GutTest
## Görev 17 frontier world (data/worlds/frontier.json + data/worlds/frontier/ packs): builds from data, keeps Orin's
## village (the meadow) stamped exactly at its centre, has its geography slots (home, meeting point, river + bridges,
## ridges, 6 camps) and a walkable long route home -> Orin -> meeting point; the 300 m world stays the default for
## tests and goldens.

static var _gen: WorldGen


static func _json(name: String) -> Dictionary:
	if name == "world":
		return DataStore.load_json("worlds/frontier")
	return DataStore.load_json(name)


func _frontier() -> WorldGen:
	if _gen == null:
		_gen = WorldGen.new().build(_json)
	return _gen


func test_builds_with_its_geography() -> void:
	var g: WorldGen = _frontier()
	assert_eq(g.space.id, "frontier")
	assert_eq(g.space.cell_count(), 256)
	assert_not_null(g.regions, "regional content outside the meadow")
	assert_eq(g.camps.size(), 6)
	assert_eq(g.terrain.bridges.size(), 2, "the meadow brook bridge + the main river bridge")
	assert_gte(g.terrain.cliffs.size(), 7, "the meadow's cliffs + two ridges")
	var kinds: Dictionary = {}
	for s: Dictionary in g.space.settlements:
		kinds[str(s.get("kind", ""))] = true
	assert_true(kinds.has("ruin"), "home village slot")
	assert_eq(g.space.dungeons.size(), 1, "the general's meeting point")
	assert_false(g.terrain.is_solid(float(g.spawn["x"]), float(g.spawn["z"])))
	# the 300 m world is still the default world
	assert_eq(str(DataStore.load_json("world")["id"]), "meadow")


## Görev 18b: every slot has a camps.json type; the threat (hp-weighted members) grows with the distance from Orin,
## the camp towards the meeting point (880, -880) is the hardest.
func test_camp_types_rise_with_distance() -> void:
	var g: WorldGen = _frontier()
	var enemies: Dictionary = DataStore.load_json("enemies")
	var types: Dictionary = DataStore.load_json("camps")["types"]
	var rows: Array = []
	for c: Dictionary in g.camps:
		var d: Dictionary = c["def"]
		assert_true(types.has(str(d.get("type", ""))), "type of " + str(c["id"]))
		var threat: float = 0.0
		var n: int = 0
		for m: Dictionary in d["members"]:
			threat += float(enemies[m["enemy"]].get("maxHp", enemies[m["enemy"]].get("hp", 1))) * int(m["count"])
			n += int(m["count"])
		assert_eq(c["slots"].size(), n, "slots of " + str(c["id"]))
		rows.append([Vector2(float(c["x"]), float(c["z"])).length(), threat, str(c["id"])])
	rows.sort()
	for i: int in range(1, rows.size()):
		if float(rows[i][0]) - float(rows[i - 1][0]) > 100.0:  # the three meadow camps are ~equally near
			assert_gt(float(rows[i][1]), float(rows[i - 1][1]), "%s harder than %s" % [rows[i][2], rows[i - 1][2]])
	var best: String = ""
	var best_dot: float = -INF
	for c: Dictionary in g.camps:
		var dot: float = Vector2(float(c["x"]), float(c["z"])).normalized().dot(Vector2(880, -880).normalized())
		if dot > best_dot:
			best_dot = dot
			best = str(c["id"])
	var hardest: Array = rows[0]
	for r: Array in rows:
		if float(r[1]) > float(hardest[1]):
			hardest = r
	assert_eq(str(hardest[2]), best, "the hardest camp lies towards the meeting point")


func test_meadow_is_stamped_exactly() -> void:
	var g: WorldGen = _frontier()
	var m: Terrain = Terrain.new(DataStore.load_json("world")["terrain"])
	var bad: int = 0
	var worst: float = 0.0
	var z: float = -110.0
	while z < 110.0:
		var x: float = -110.0
		while x < 110.0:
			var d: float = absf(g.terrain.height_at(x, z) - m.height_at(x, z))
			worst = maxf(worst, d)
			if d > 1e-4:
				bad += 1
			x += 3.7
		z += 3.7
	assert_eq(bad, 0, "inside the fade: the meadow's own heights (worst %.5f)" % worst)
	# decor of the meadow layout is there (same village / camps / authored layout)
	var inside: int = 0
	for it: Layout.Inst in g.layout.instances:
		if absf(it.x) < 150.0 and absf(it.z) < 150.0:
			inside += 1
	assert_gt(inside, 1000)


func test_long_route_home_orin_meeting() -> void:
	var g: WorldGen = _frontier()
	var nav: NavGraph = NavGraph.create(Terrain.new(g.terrain.def), g.space, g.regions.statics, g.walk_half)
	var home: Vector2 = Vector2(-620, 620)
	var orin: Vector2 = Vector2(float(g.world_def["village"]["x"]), float(g.world_def["village"]["z"]))
	var meet: Vector2 = Vector2(880, -880)
	for leg: Array in [[home, orin], [orin, meet]]:
		var t0: int = Time.get_ticks_msec()
		var r: Dictionary = nav.route(leg[0], leg[1])
		assert_true(bool(r["reached"]), "route %s -> %s" % [leg[0], leg[1]])
		gut.p("T17F ROUTE %.0f m: %d points, %d ms" % [(leg[0] as Vector2).distance_to(leg[1]), (r["points"] as PackedVector2Array).size(), Time.get_ticks_msec() - t0])
