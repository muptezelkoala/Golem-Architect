extends GutTest
## Görev 16 long-distance navigation (sim/nav_graph.gd + TravelSys segments) on a synthetic 4 x 4 km world with a
## river (one bridge at z 500) and a cliff wall (x -800, z -1200..600): 1 km / 2 km / corner-to-corner routes,
## detours, bridge and region-border crossings, unreachable goals, cancel + replan, bounded memory, determinism.

const TT := preload("res://tests/test_terrain_tiles.gd")
const HALF: float = 2000.0
const SYN: String = "user://t16_world_h.bin"
const SYN_CLIFF: String = "user://t16_world_cliff.bin"

static var _pack_done: bool = false


func _terrain_def(baked_cliffs: bool = true) -> Dictionary:
	if not _pack_done:
		var tile: PackedByteArray = TT._syn_tile(0, 0)
		var n: int = int(HALF * 2.0 / 0.5) + 1
		assert_eq(TilePack.write(SYN, TilePack.KIND_F32, 1, n, 0.5, -HALF, 128.0, null, func(_cx: int, _cz: int) -> PackedByteArray: return tile), "")
		# Görev 17: the cliff bits baked once (the offline step), as tools/terrain/tile.gd does for real worlds
		var t0: int = Time.get_ticks_msec()
		assert_eq(Terrain.new(_terrain_def_raw()).write_cliff_pack(SYN_CLIFF), "")
		gut.p("T17 cliff pack bake (offline, whole 4 km): %d ms, %d KB" % [Time.get_ticks_msec() - t0, FileAccess.get_file_as_bytes(SYN_CLIFF).size() / 1024])
		_pack_done = true
	var d: Dictionary = _terrain_def_raw()
	if baked_cliffs and _pack_done:
		d["cliffTiles"] = SYN_CLIFF
	return d


func _terrain_def_raw() -> Dictionary:
	return {"heightTiles": SYN, "bitmapHalf": HALF, "seed": 1,
		"rivers": [{"id": "r", "width": 6, "levelStart": 0.0, "levelEnd": 0.0, "points": [[300, -1990], [300, 0], [300, 1990]]}],
		"roads": [{"id": "rd", "width": 3.4, "points": [[200, 500], [300, 500], [400, 500]]}],
		"bridges": [{"road": "rd", "river": "r"}],
		"cliffs": [{"points": [[-800, -1200], [-800, 600]], "halfWidth": 6, "edge": 3, "height": 8, "seed": 3}]}


func _space() -> WorldSpace:
	return WorldSpace.from_data({"id": "syn4k", "halfSize": HALF, "walkHalf": HALF - 10.0, "regionSize": 128.0}, {})


func _world(at: Vector2) -> SimWorld:
	var g: WorldGen = WorldGen.new()
	g.space = _space()
	g.terrain = Terrain.new(_terrain_def())
	g.half_size = HALF
	g.walk_half = HALF - 10.0
	g.base_colliders = Colliders.new()
	g.grid = StaticGrid.new(g.base_colliders)
	var theme: Dictionary = DataStore.load_json("themes")[DataStore.load_json("world")["theme"]]
	g.regions = RegionGen.create(77, g.space, g.terrain, theme, DataStore.load_json("nodes"), DataStore.load_json("colliders")["models"], HALF - 10.0)
	var w: SimWorld = SimWorld.new(5, SimFixture.data())
	w.setup(g, SimFixture.data())
	w.debug_invulnerable = true
	w.spawn_player(GolemStats.DEFAULT_LOADOUT, at.x, at.y)
	return w


func _nav() -> NavGraph:
	return NavGraph.create(Terrain.new(_terrain_def()), _space(), {}, HALF - 10.0)


static func _length(from: Vector2, pts: PackedVector2Array) -> float:
	var l: float = 0.0
	var a: Vector2 = from
	for p: Vector2 in pts:
		l += a.distance_to(p)
		a = p
	return l


## Walk with the sim until the travel ends; returns {events, ticks, river_z (z where x crossed 300), cells}.
func _walk(w: SimWorld, goal: Vector2, max_ticks: int, cmd_extra: Dictionary = {}) -> Dictionary:
	var p: SimEntity = w.get_entity(w.region_focus)
	var cmd: Dictionary = {"type": "Travel", "entity": p.id, "x": goal.x, "z": goal.y}
	cmd.merge(cmd_extra)
	var evs: Array = []
	var river: Array = []
	var cells: Dictionary = {}
	var t: int = 0
	var first: bool = true
	while t < max_ticks:
		var px: float = p.x
		var cs: Array[Dictionary] = []
		if first:
			cs.append(cmd)
		w.step(cs)
		first = false
		t += 1
		if (px - 300.0) * (p.x - 300.0) < 0.0:
			river.append(p.z)
		if (px + 800.0) * (p.x + 800.0) < 0.0:
			river.append(-p.z - 10000.0)  # cliff line crossings, kept apart (< -9000)
		cells[w.space.region_key_at(p.x, p.z)] = true
		for e: Dictionary in w.events:
			if str(e["type"]) == "travel":
				evs.append(e)
				if str(e["what"]) in ["done", "stop"]:
					return {"events": evs, "ticks": t, "river": river, "cells": cells.size()}
	return {"events": evs, "ticks": t, "river": river, "cells": cells.size()}


## Görev 17: the 2 km route along the cliff (Görev 16: ~5 s, cliff bits computed on first read) with and without
## the baked cliff tiles, each from cold tile caches.
func test_cliff_route_with_baked_bits() -> void:
	_terrain_def()
	var ms: Array = []
	for baked: bool in [false, true]:
		TileStore.reset_all()
		TilePack.forget_all()
		var nav: NavGraph = NavGraph.create(Terrain.new(_terrain_def(baked)), _space(), {}, HALF - 10.0)
		var t0: int = Time.get_ticks_msec()
		var r: Dictionary = nav.route(Vector2(-900, -900), Vector2(500, 500))
		ms.append(Time.get_ticks_msec() - t0)
		assert_true(bool(r["reached"]))
		ms.append(r["points"])
	assert_eq(ms[1], ms[3], "same route from baked and computed bits")
	gut.p("T17 ROUTE 2 km by the cliff: computed bits %d ms -> baked bits %d ms" % [ms[0], ms[2]])
	assert_lt(int(ms[2]), int(ms[0]))


func test_routes_1km_2km_corner_and_detour() -> void:
	var nav: NavGraph = _nav()
	var cases: Array = [[Vector2(-200, 300), Vector2(750, 650)], [Vector2(-900, -900), Vector2(500, 500)], [Vector2(-1960, -1960), Vector2(1960, 1960)]]
	for c: Array in cases:
		var t0: int = Time.get_ticks_msec()
		var r: Dictionary = nav.route(c[0], c[1])
		var ms: int = Time.get_ticks_msec() - t0
		var pts: PackedVector2Array = r["points"]
		var straight: float = (c[0] as Vector2).distance_to(c[1])
		assert_true(bool(r["reached"]), "route %s -> %s" % [c[0], c[1]])
		assert_eq(pts[pts.size() - 1], c[1] as Vector2)
		assert_lt(_length(c[0], pts), straight * 1.6, "not a wild detour")
		gut.p("T16 ROUTE %.0f m: %d points, %.0f m, %d expanded, %d ms, %d summaries" % [straight, pts.size(), _length(c[0], pts), nav.expanded, ms, nav.summary_count()])
	assert_lte(nav.summary_count(), NavGraph.MAX_SUMMARIES)
	assert_lt(nav.summary_count(), _space().cell_count() / 2, "only the cells near the routes, not the world")
	assert_true(bool(nav.route(Vector2(-1000, 0), Vector2(-600, 0))["reached"]))
	# the river only at the bridge: coarse crossing points of x 256..384 stay by z 500
	var b: Dictionary = nav.route(Vector2(100, -300), Vector2(500, -300))
	assert_true(bool(b["reached"]))
	var near_bridge: bool = false
	for p: Vector2 in b["points"]:
		if p.y > 380.0 and p.y < 620.0:
			near_bridge = true
	assert_true(near_bridge, "the route goes over the bridge (z 500)")


func test_deterministic_whatever_the_cache() -> void:
	var a: NavGraph = _nav()
	var b: NavGraph = _nav()
	b.route(Vector2(1500, -1500), Vector2(-1500, 1500))  # warm other cells first
	var ra: Dictionary = a.route(Vector2(-900, -900), Vector2(500, 500))
	var rb: Dictionary = b.route(Vector2(-900, -900), Vector2(500, 500))
	assert_eq(ra["points"], rb["points"])
	assert_eq(ra["reached"], rb["reached"])


func test_walk_1km_over_the_bridge_across_region_borders() -> void:
	var w: SimWorld = _world(Vector2(-200, 300))
	var res: Dictionary = _walk(w, Vector2(750, 650), 12000)
	var last: Dictionary = (res["events"] as Array)[-1]
	assert_eq(str(last["what"]), "done", "arrived: %s" % [res["events"]])
	var p: SimEntity = w.get_entity(w.region_focus)
	assert_lt(Vector2(p.x, p.z).distance_to(Vector2(750, 650)), 2.0)
	assert_gt((res["river"] as Array).size(), 0)
	for z: float in res["river"]:
		if z > -9000.0:
			assert_almost_eq(z, 500.0, 4.0, "crossed the river on the bridge")
	assert_gt(int(res["cells"]), 6, "crossed region borders")
	assert_lte(w.nav.summary_count(), 200)
	gut.p("T16 WALK 1 km: %d ticks (%.0f s), %d cells, %d summaries" % [res["ticks"], float(res["ticks"]) / 30.0, res["cells"], w.nav.summary_count()])


func test_unreachable_goal_cancel_and_replan() -> void:
	# goal inside the cliff mass: the route ends next to it, not reached; the walk stops without standing in rock
	var nav: NavGraph = _nav()
	var r: Dictionary = nav.route(Vector2(-1100, 0), Vector2(-800, 0))
	assert_false(bool(r["reached"]))
	assert_false(nav.terrain.is_solid((r["goal"] as Vector2).x, (r["goal"] as Vector2).y))
	var w: SimWorld = _world(Vector2(-1100, 0))
	var res: Dictionary = _walk(w, Vector2(-800, 0), 24000)
	var p: SimEntity = w.get_entity(w.region_focus)
	# it went round the wall's north end (x -800 crossed only beyond z 600), never through the rock
	for c: float in res["river"]:
		if c < -9000.0:
			assert_gt(-(c + 10000.0), 590.0, "crossed the cliff line beyond its end")
	assert_false(w.terrain.is_solid(p.x, p.z))
	assert_false(TravelSys.active(p), "walk over: %s" % [(res["events"] as Array)[-1]])
	assert_eq(bool((res["events"] as Array)[0]["reached"]), false, "start event says unreachable")
	# cancel by the joystick, then a new long walk is planned again and arrives
	var w2: SimWorld = _world(Vector2(-200, 300))
	var g: SimEntity = w2.get_entity(w2.region_focus)
	w2.step([{"type": "Travel", "entity": g.id, "x": 750.0, "z": 650.0}] as Array[Dictionary])
	for i: int in 300:
		w2.step([] as Array[Dictionary])
	assert_true(TravelSys.active(g))
	w2.step([{"type": "MoveDir", "entity": g.id, "x": 1.0, "z": 0.0}] as Array[Dictionary])
	assert_false(TravelSys.active(g), "joystick cancels the long walk")
	assert_eq(g.route.size(), 0)
	w2.step([{"type": "MoveDir", "entity": g.id, "x": 0.0, "z": 0.0}] as Array[Dictionary])
	var res2: Dictionary = _walk(w2, Vector2(750, 650), 12000)
	assert_eq(str((res2["events"] as Array)[-1]["what"]), "done")
	# a route handed over by the map gives the same walk as the sim's own search
	var w3: SimWorld = _world(Vector2(-200, 300))
	var w4: SimWorld = _world(Vector2(-200, 300))
	var mr: Dictionary = _nav().route(Vector2(-200, 300), Vector2(750, 650))
	var flat: Array = []
	for q: Vector2 in mr["points"]:
		flat.append(q.x)
		flat.append(q.y)
	var r3: Dictionary = _walk(w3, Vector2(750, 650), 12000, {"route": flat})
	var r4: Dictionary = _walk(w4, Vector2(750, 650), 12000)
	assert_eq(r3["ticks"], r4["ticks"])
	var p3: SimEntity = w3.get_entity(w3.region_focus)
	var p4: SimEntity = w4.get_entity(w4.region_focus)
	assert_eq(Vector2(p3.x, p3.z), Vector2(p4.x, p4.z), "deterministic walk")


## Görev 17 / 20e: long-route segments are searched on worker threads (Pathfind.start_async) and taken at a fixed
## tick. A 1 km walk (coarse route handed over by the map, as in the game) arrives, twice the same, and no sim tick
## does search work: the worst tick apart from region loads and from waiting for a late worker (this test runs ticks
## back to back, not at 30 Hz, so a worker is often "late") stays far under the 30 Hz budget.
func test_async_segments_keep_search_off_the_sim_tick() -> void:
	var out: Array = []
	for run: int in 2:
		var w: SimWorld = _world(Vector2(-200, 300))
		var p: SimEntity = w.get_entity(w.region_focus)
		var mr: Dictionary = _nav().route(Vector2(-200, 300), Vector2(750, 650))
		var flat: Array = []
		for q: Vector2 in mr["points"]:
			flat.append(q.x)
			flat.append(q.y)
		TravelSys.async_taken = 0
		TravelSys.async_wait_us = 0
		TravelSys.async_max_us = 0
		w.step([{"type": "Travel", "entity": p.id, "x": 750.0, "z": 650.0, "route": flat}] as Array[Dictionary])
		var worst: int = 0
		var done: bool = false
		for t: int in 14000:
			var w0: int = TravelSys.async_wait_us
			var t0: int = Time.get_ticks_usec()
			w.step([] as Array[Dictionary])
			var us: int = Time.get_ticks_usec() - t0 - (TravelSys.async_wait_us - w0)
			if (w.region_diff.get("load", PackedInt64Array()) as PackedInt64Array).is_empty():
				worst = maxi(worst, us)
			for e: Dictionary in w.events:
				if str(e["type"]) == "travel" and str(e["what"]) != "start":
					done = str(e["what"]) == "done"
			if not TravelSys.active(p):
				break
		assert_true(done, "arrived (run %d)" % run)
		assert_gt(TravelSys.async_taken, 3, "segments searched on worker threads")
		out.append([w.tick, p.x, p.z, worst, TravelSys.async_taken, TravelSys.async_wait_us, TravelSys.async_max_us])
	assert_eq([out[0][0], out[0][1], out[0][2]], [out[1][0], out[1][1], out[1][2]], "same walk twice (fixed take tick)")
	gut.p("T20e ASYNC 1 km walk: %d ticks, worst tick without region loads / late waits %.1f ms; %d segments, worst search %.0f ms, waited %.0f ms in all" % [out[0][0], out[0][3] / 1000.0, out[0][4], out[0][6] / 1000.0, out[0][5] / 1000.0])
	assert_lt(int(out[0][3]), 33000)
