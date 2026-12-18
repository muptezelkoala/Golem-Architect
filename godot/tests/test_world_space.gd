extends GutTest
## Görev 12: big-world foundation. WorldSpace (configurable size, region grid, persistent ids), RegionResidency
## (bounded load / unload diff with hysteresis), windowed pathfinding on large worlds, save world id.


func _big(half: float) -> WorldSpace:
	var wd: Dictionary = {"id": "big", "halfSize": half, "walkHalf": half - 10.0, "chunkSize": 16, "regionSize": 128,
		"regionResident": 1, "regionUnloadSlack": 1}
	var rd: Dictionary = {"regions": [
		{"id": "k1", "world": "big", "parent": "", "rect": [-half, -half, 0, half]},
		{"id": "k1.west", "world": "big", "parent": "k1", "rect": [-half, -half, -1000, half]},
		{"id": "k2", "world": "big", "parent": "", "rect": [0, -half, half, half]},
		{"id": "other", "world": "dungeon_a", "parent": "", "rect": [-10, -10, 10, 10]}],
		"settlements": [{"id": "cap", "kind": "capital", "region": "k2"}], "dungeons": []}
	return WorldSpace.from_data(wd, rd)


func test_default_world_is_valid_and_matches_world_json() -> void:
	var g: WorldGen = SimFixture.gen()
	var s: WorldSpace = g.space
	assert_not_null(s)
	assert_eq(s.id, "meadow")
	assert_eq(s.half_size, g.half_size)
	assert_eq(s.walk_half, g.walk_half)
	assert_eq(s.validate(), PackedStringArray())
	assert_eq(s.region_at(0.0, 0.0), "meadow")
	assert_true(s.has_id("start"))
	assert_eq(str(s.entry("start")["kind"]), "village")
	# 300 m world on origin-aligned 128 m cells: cells -2..1 on each axis (4 x 4).
	assert_eq(s.cell_count(), 16)


func test_cell_keys_round_trip_and_are_stable() -> void:
	for c: Array in [[0, 0], [-1, 5], [-250, 250], [32767, -32768]]:
		var k: int = WorldSpace.cell_key(c[0], c[1])
		assert_eq(WorldSpace.key_x(k), c[0])
		assert_eq(WorldSpace.key_z(k), c[1])
	assert_eq(WorldSpace.cell_key(0, 0), (32768 << 16) | 32768)


func test_regions_ids_and_validation() -> void:
	var s: WorldSpace = _big(2000.0)
	assert_eq(s.validate(), PackedStringArray())
	assert_false(s.has_id("other"), "regions of another world are skipped")
	assert_eq(s.region_at(-1500.0, 0.0), "k1.west")
	assert_eq(s.region_at(-500.0, 0.0), "k1")
	assert_eq(s.region_at(500.0, 0.0), "k2")
	assert_eq(s.region_at(2500.0, 0.0), "")
	var bad: WorldSpace = WorldSpace.from_data({"halfSize": 100, "chunkSize": 16, "regionSize": 100},
		{"regions": [{"id": "a", "rect": [-50, -50, 150, 50]}, {"id": "a", "rect": [-1, -1, 1, 1]}],
		"settlements": [{"id": "s", "region": "nowhere"}]})
	assert_gt(bad.validate().size(), 2)


func test_big_world_never_loads_whole() -> void:
	var s: WorldSpace = _big(2000.0) # 4 x 4 km
	assert_eq(s.cell_count(), 32 * 32)
	var r: RegionResidency = RegionResidency.new(s)
	var first: Dictionary = r.update(0.0, 0.0)
	assert_eq((first["load"] as PackedInt64Array).size(), 9)
	# Walk diagonally across the whole map: resident set stays bounded by (2 (r + slack) + 1)^2.
	var most: int = 0
	var x: float = -1990.0
	while x < 1990.0:
		r.update(x, x * 0.5)
		most = maxi(most, r.resident.size())
		x += 7.0
	assert_lte(most, 25)
	assert_true(r.is_resident(1985.0, 992.0))
	assert_false(r.is_resident(-1985.0, -992.0))


func test_residency_hysteresis_and_determinism() -> void:
	var s: WorldSpace = _big(2000.0)
	var a: RegionResidency = RegionResidency.new(s)
	a.update(10.0, 10.0)
	var d1: Dictionary = a.update(130.0, 10.0) # one cell east: loads a column, unloads nothing (slack)
	assert_eq((d1["load"] as PackedInt64Array).size(), 3)
	assert_eq((d1["unload"] as PackedInt64Array).size(), 0)
	var d2: Dictionary = a.update(10.0, 10.0) # back: nothing new, nothing dropped
	assert_eq((d2["load"] as PackedInt64Array).size(), 0)
	assert_eq((d2["unload"] as PackedInt64Array).size(), 0)
	var d3: Dictionary = a.update(400.0, 10.0) # three cells east: the west column goes
	assert_gt((d3["unload"] as PackedInt64Array).size(), 0)
	var b: RegionResidency = RegionResidency.new(s)
	b.update(10.0, 10.0)
	b.update(130.0, 10.0)
	b.update(10.0, 10.0)
	b.update(400.0, 10.0)
	assert_eq(a.keys(), b.keys())


func test_sim_tracks_resident_regions_around_the_player() -> void:
	var w: SimWorld = SimFixture.world(2)
	var p: SimEntity = SimFixture.golem(w, 0.0, 0.0)
	w.step([])
	assert_eq(w.region_focus, p.id)
	assert_eq(w.residency.resident.size(), 9)
	assert_true(w.residency.is_resident(p.x, p.z))


func test_small_world_path_is_unchanged_and_big_world_grid_is_bounded() -> void:
	var w: SimWorld = SimFixture.world(3)
	var a: Dictionary = Pathfind.find(w, Vector2(-100.0, 60.0), Vector2(110.0, -90.0))
	var pf: Pathfind = Pathfind.new()
	var b: Dictionary = pf._run(w, Vector2(-100.0, 60.0), Vector2(110.0, -90.0))
	assert_eq(pf._ox, -(w.walk_half - 1.0), "small world: full grid as before")
	assert_eq(a["points"], b["points"])
	# Same map pretending to be 4 km: the grid is a window around the route, not the whole world.
	w.walk_half = 2000.0
	var big: Pathfind = Pathfind.new()
	var c: Dictionary = big._run(w, Vector2(-30.0, 20.0), Vector2(40.0, -30.0))
	w.walk_half = SimFixture.gen().walk_half
	var small: Dictionary = Pathfind.find(w, Vector2(-30.0, 20.0), Vector2(40.0, -30.0))
	assert_lte(big._n, int(Pathfind.WINDOW_MAX / Pathfind.CELL))
	assert_lt(big._n * big._n, 4000 * 4000)
	assert_eq(bool(c["reached"]), bool(small["reached"]))
	assert_gt((c["points"] as PackedVector2Array).size(), 0)
