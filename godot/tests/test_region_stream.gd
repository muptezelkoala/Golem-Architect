extends GutTest
## Görev 14 regional worldgen (sim/region_gen.gd) and streaming (SimWorld region diff -> StaticGrid add/remove,
## node slots): deterministic per cell whatever the generation / load order, no doubles or gaps at cell borders,
## gathered nodes stay gathered across unload / reload, collisions continuous across borders, memory bounded by the
## resident cells (synthetic 4 x 4 km world).

const TT := preload("res://tests/test_terrain_tiles.gd")
const HALF: float = 2000.0
const SYN: String = "user://t14_world_h.bin"

static var _pack_done: bool = false


func _terrain() -> Terrain:
	if not _pack_done:
		var tile: PackedByteArray = TT._syn_tile(0, 0)
		var n: int = int(HALF * 2.0 / 0.5) + 1
		assert_eq(TilePack.write(SYN, TilePack.KIND_F32, 1, n, 0.5, -HALF, 128.0, null, func(_cx: int, _cz: int) -> PackedByteArray: return tile), "")
		_pack_done = true
	return Terrain.new({"heightTiles": SYN, "bitmapHalf": HALF, "seed": 1})


func _space(region: float = 128.0) -> WorldSpace:
	return WorldSpace.from_data({"id": "syn4k", "halfSize": HALF, "walkHalf": HALF - 10.0, "regionSize": region}, {})


func _gen(seed: int = 77, region: float = 128.0) -> RegionGen:
	var theme: Dictionary = DataStore.load_json("themes")[DataStore.load_json("world")["theme"]]
	return RegionGen.create(seed, _space(region), _terrain(), theme, DataStore.load_json("nodes"), DataStore.load_json("colliders")["models"], HALF - 10.0)


static func _sig(c: RegionGen.Cell) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for it: Layout.Inst in c.instances:
		out.append("%s %.4f %.4f %.4f %.4f %.4f" % [it.model, it.x, it.z, it.y, it.rot_y, it.scale])
	for n: Dictionary in c.nodes:
		out.append("node %s %s %.2f %.2f" % [n["id"], n["type"], n["x"], n["z"]])
	return out


func test_cells_are_deterministic_and_order_independent() -> void:
	var a: RegionGen = _gen()
	var b: RegionGen = _gen()
	var keys: Array[int] = []
	for cz: int in range(2, 5):
		for cx: int in range(-3, 0):
			keys.append(WorldSpace.cell_key(cx, cz))
	var sa: Dictionary = {}
	for k: int in keys:
		sa[k] = _sig(a.acquire(k, "t"))
	keys.reverse()
	for k: int in keys:
		assert_eq(_sig(b.acquire(k, "t")), sa[k], "cell %d same content in reverse order" % k)
	# release + regenerate gives the same content; a different seed a different one
	var k0: int = keys[0]
	a.release(k0, "t")
	assert_eq(_sig(a.acquire(k0, "t")), sa[k0])
	assert_ne(_sig(_gen(78).acquire(k0, "t")), sa[k0])
	var c: RegionGen.Cell = a.acquire(k0, "t")
	assert_gt(c.instances.size(), 50, "decor in a 128 m cell")
	assert_gt(c.circles.size() + c.boxes.size(), 0, "colliders in a 128 m cell")
	gut.p("T14 CELL %d decor, %d nodes, %d circles, %d boxes" % [c.instances.size(), c.nodes.size(), c.circles.size() / 3, c.boxes.size() / 6])


func test_no_doubles_or_gaps_at_cell_borders() -> void:
	# four 128 m cells == one 256 m cell covering the same square (same lattice, same owner rule)
	var small: RegionGen = _gen(5, 128.0)
	var big: RegionGen = _gen(5, 256.0)
	var four: PackedStringArray = PackedStringArray()
	for cz: int in [2, 3]:
		for cx: int in [-4, -3]:
			var c: RegionGen.Cell = small.acquire(WorldSpace.cell_key(cx, cz), "t")
			var x0: float = float(cx) * 128.0
			var z0: float = float(cz) * 128.0
			for it: Layout.Inst in c.instances:
				assert_true(it.x >= x0 and it.x < x0 + 128.0 and it.z >= z0 and it.z < z0 + 128.0, "instance inside its cell")
			four.append_array(_sig(c))
	var one: PackedStringArray = _sig(big.acquire(WorldSpace.cell_key(-2, 1), "t"))
	four.sort()
	one.sort()
	assert_eq(four.size(), one.size())
	assert_eq(four, one, "the 2 x 2 cells hold exactly the content of the covering cell")
	var seen: Dictionary = {}
	for s: String in four:
		assert_false(seen.has(s), "no double: " + s)
		seen[s] = true


## Synthetic streamed world: SimWorld with RegionGen content (no global layout).
func _world(seed: int = 77) -> SimWorld:
	var g: WorldGen = WorldGen.new()
	g.space = _space()
	g.terrain = _terrain()
	g.half_size = HALF
	g.walk_half = HALF - 10.0
	g.base_colliders = Colliders.new()
	g.grid = StaticGrid.new(g.base_colliders)
	g.regions = _gen(seed)
	var w: SimWorld = SimWorld.new(1, SimFixture.data())
	w.setup(g, SimFixture.data())
	w.camp_sleep = false
	return w


func _teleport(w: SimWorld, e: SimEntity, x: float, z: float) -> void:
	e.x = x
	e.z = z
	e.target_x = x
	e.target_z = z
	w.step([])


## Reference grid: the content of the given cells added in key order.
func _ref_grid(gen: RegionGen, keys: PackedInt64Array) -> StaticGrid:
	var g: StaticGrid = StaticGrid.new(Colliders.new())
	for k: int in keys:
		var c: RegionGen.Cell = gen.acquire(k, "ref")
		g.add_set(c.circles, c.cuids, c.boxes, c.buids)
	return g


func test_grid_results_do_not_depend_on_load_order() -> void:
	var gen: RegionGen = _gen()
	var keys: PackedInt64Array = PackedInt64Array()
	for cz: int in range(0, 3):
		for cx: int in range(0, 3):
			keys.append(WorldSpace.cell_key(cx, cz))
	var a: StaticGrid = _ref_grid(gen, keys)
	# b: other order with a cell removed and re-added (slots reused differently)
	var b: StaticGrid = StaticGrid.new(Colliders.new())
	var hs: Dictionary = {}
	for i: int in range(keys.size() - 1, -1, -1):
		var c: RegionGen.Cell = gen.acquire(keys[i], "ref")
		hs[keys[i]] = b.add_set(c.circles, c.cuids, c.boxes, c.buids)
	b.remove_set(hs[keys[4]])
	b.remove_set(hs[keys[1]])
	var c4: RegionGen.Cell = gen.acquire(keys[4], "ref")
	var c1: RegionGen.Cell = gen.acquire(keys[1], "ref")
	b.add_set(c4.circles, c4.cuids, c4.boxes, c4.buids)
	b.add_set(c1.circles, c1.cuids, c1.boxes, c1.buids)
	assert_eq(a.count(), b.count())
	var diff: int = 0
	var hits: int = 0
	for i: int in 160:
		for j: int in 160:
			var x: float = 64.0 + float(i) * 1.6 + 0.13
			var z: float = 64.0 + float(j) * 1.6 + 0.29
			var ha: bool = a.hits(x, z, 0.9)
			hits += 1 if ha else 0
			if ha != b.hits(x, z, 0.9):
				diff += 1
			var pa: bool = a.push(x, z, 0.9)
			var pb: bool = b.push(x, z, 0.9)
			if pa != pb or a.px != b.px or a.pz != b.pz:
				diff += 1
			if a.contact(x, z, 0.9) != b.contact(x, z, 0.9) or a.cnx != b.cnx or a.ccx != b.ccx:
				diff += 1
	assert_gt(hits, 100)
	assert_eq(diff, 0, "same hits / push / contact in any load order")


func test_streaming_walk_return_memory_and_collision_continuity() -> void:
	var w: SimWorld = _world()
	var e: SimEntity = w.spawn_player(GolemStats.DEFAULT_LOADOUT, -HALF + 70.0, -HALF + 70.0)
	assert_gt(w.statics.count(), 0, "colliders of the spawn cells loaded at spawn")
	var max_shapes: int = 0
	var max_cells: int = 0
	var max_slots: int = 0
	var start_sig: PackedStringArray = PackedStringArray()
	var sx: float = e.x
	var sz: float = e.z
	# a gatherable node near the start: gather it, walk away (its cell unloads), come back: still depleted
	var ni: int = ProgressSys.nearest_node(w, sx, sz, 400.0)
	assert_gte(ni, 0, "a node near the start")
	var nid: String = w.nodes[ni]["id"]
	var nx: float = w.nodes[ni]["x"]
	var nz: float = w.nodes[ni]["z"]
	_teleport(w, e, nx + 1.0, nz)
	ni = ProgressSys.nearest_node(w, e.x, e.z, 2.0)
	ProgressSys.start_gather(w, e, ni)
	for i: int in 400:
		w.step([])
		if e.gather_node < 0:
			break
	assert_false(ProgressSys.node_ready(w, ni), "gathered")
	var regrow_at: int = w.node_regrow_at[ni]
	assert_gt(regrow_at, w.tick)
	# corner to corner across the 4 km world and back
	var steps: int = 150
	var path: Array[Vector2] = []
	for k: int in steps + 1:
		path.append(Vector2(lerpf(-HALF + 70.0, HALF - 70.0, float(k) / float(steps)), lerpf(-HALF + 70.0, HALF - 70.0, float(k) / float(steps))))
	var back: Array[Vector2] = path.duplicate()
	back.reverse()
	for p: Vector2 in path + back:
		_teleport(w, e, p.x, p.y)
		max_shapes = maxi(max_shapes, w.statics.count())
		max_cells = maxi(max_cells, w.regions.cached_count())
		max_slots = maxi(max_slots, w.nodes.size())
		# collision continuity: the sim grid == a reference grid of the resident cells near the golem
		if p == path[steps / 2]:
			var ref: StaticGrid = _ref_grid(w.regions, w.residency.keys())
			var bad: int = 0
			for i: int in 40:
				for j: int in 40:
					var x: float = e.x - 60.0 + float(i) * 3.0
					var z: float = e.z - 60.0 + float(j) * 3.0
					if ref.hits(x, z, 0.9) != w.statics.hits(x, z, 0.9):
						bad += 1
			assert_eq(bad, 0, "sim grid == reference grid around the golem (borders included)")
			for k: int in w.residency.keys():
				w.regions.release(k, "ref")
	assert_lte(max_cells, 40, "content of the resident cells + the prefetch ring only")
	assert_lte(max_slots, 25 * 60, "node slots bounded by the resident cells")
	assert_gt(w.regions.released, 50, "far cells released")
	# back at the start: the node is still depleted (same stable id), then regrows at its own tick
	var back_i: int = -1
	for i: int in w.nodes.size():
		if not w.nodes[i].is_empty() and w.nodes[i]["id"] == nid:
			back_i = i
	assert_gte(back_i, 0)
	if w.tick < regrow_at:
		assert_false(ProgressSys.node_ready(w, back_i), "still gathered after unload / reload")
		assert_eq(w.node_regrow_at[back_i], regrow_at)
	gut.p("T14 STREAM 4km: max %d shapes, %d cached cells, %d node slots; released %d, made %d" % [max_shapes, max_cells, max_slots, w.regions.released, w.regions.made])


func test_same_cell_same_result_whatever_the_path() -> void:
	var a: SimWorld = _world()
	var b: SimWorld = _world()
	var ea: SimEntity = a.spawn_player(GolemStats.DEFAULT_LOADOUT, 300.0, 300.0)
	var eb: SimEntity = b.spawn_player(GolemStats.DEFAULT_LOADOUT, -900.0, 1200.0)
	for p: Vector2 in [Vector2(-600, 900), Vector2(-200, 500), Vector2(150, 250), Vector2(300, 300)]:
		_teleport(b, eb, p.x, p.y)
	_teleport(a, ea, 280.0, 310.0)
	_teleport(a, ea, 300.0, 300.0)
	var diff: int = 0
	for i: int in 50:
		for j: int in 50:
			var x: float = 240.0 + float(i) * 2.4
			var z: float = 240.0 + float(j) * 2.4
			if a.statics.hits(x, z, 0.8) != b.statics.hits(x, z, 0.8):
				diff += 1
			if a.statics.push(x, z, 0.8) != b.statics.push(x, z, 0.8) or a.statics.px != b.statics.px:
				diff += 1
	assert_eq(diff, 0)
	var na: Array = []
	var nb: Array = []
	for n: Dictionary in a.nodes:
		if not n.is_empty() and absf(float(n["x"]) - 300.0) < 100.0 and absf(float(n["z"]) - 300.0) < 100.0:
			na.append(n["id"])
	for n: Dictionary in b.nodes:
		if not n.is_empty() and absf(float(n["x"]) - 300.0) < 100.0 and absf(float(n["z"]) - 300.0) < 100.0:
			nb.append(n["id"])
	na.sort()
	nb.sort()
	assert_eq(na, nb)


## Görev 17: region content is generated ahead on worker threads, so a tick that loads cells stays under the 30 Hz
## budget. Real-time paced walk (33 ms ticks, 20 m/s: 4x the golem) across several cell borders.
func test_region_load_ticks_stay_under_budget() -> void:
	var w: SimWorld = _world()
	var e: SimEntity = w.spawn_player(GolemStats.DEFAULT_LOADOUT, -900.0, -300.0)
	var times: Array[int] = []
	var x: float = -900.0
	for t: int in 600:
		x += 0.66
		var t0: int = Time.get_ticks_usec()
		_teleport(w, e, x, -300.0)
		var us: int = Time.get_ticks_usec() - t0
		if not (w.region_diff.get("load", PackedInt64Array()) as PackedInt64Array).is_empty():
			times.append(us)
		OS.delay_usec(maxi(0, 33000 - us))
	var loads: int = times.size()
	assert_gt(loads, 2, "crossed cell borders")
	# one OS preemption can spike a single tick (37 ms seen): the budget is checked on the median and p90; the worst is diagnostic
	times.sort()
	var med: int = times[loads / 2]
	var p90: int = times[mini(loads - 1, int(ceil(loads * 0.9)) - 1)]
	gut.p("T17 REGION LOAD %d loading ticks, median %.1f ms, p90 %.1f ms, worst %.1f ms (prefetched on worker threads)" % [loads, med / 1000.0, p90 / 1000.0, times[loads - 1] / 1000.0])
	assert_lt(med, 33000)
	assert_lt(p90, 33000)


## Görev 20e: region collider sets go in / out in slices (StaticGrid.queue_set / work), queries bring the cells they
## read up to date. A walk across cell borders gives bit-identical golem tracks run twice and against a world that
## applies every set at once (flush each tick), and the sliced grid answers like the reference grid mid-slice.
func test_sliced_region_colliders_match_immediate_and_repeat() -> void:
	var tracks: Array[PackedFloat64Array] = []
	var sliced_ticks: int = 0
	for run: int in 3:
		var w: SimWorld = _world()
		var e: SimEntity = w.spawn_player(GolemStats.DEFAULT_LOADOUT, 100.0, 90.0)
		var tr: PackedFloat64Array = PackedFloat64Array()
		for t: int in 1500:
			var dx: float = 1.0 if t < 1000 else -0.4
			w.step([{"type": "MoveDir", "entity": e.id, "x": dx, "z": 0.35}] as Array[Dictionary])
			if run == 0 and w.statics.pending() > 0:
				sliced_ticks += 1
				if sliced_ticks == 2:
					var ref: StaticGrid = _ref_grid(w.regions, w.residency.keys())
					var bad: int = 0
					for i: int in 60:
						for j: int in 60:
							var x: float = e.x - 180.0 + float(i) * 6.0 + 0.17
							var z: float = e.z - 180.0 + float(j) * 6.0 + 0.31
							if ref.hits(x, z, 0.9) != w.statics.hits(x, z, 0.9) or ref.push(x, z, 0.9) != w.statics.push(x, z, 0.9) or ref.px != w.statics.px:
								bad += 1
					assert_eq(bad, 0, "mid-slice queries == reference grid of the resident cells")
					assert_eq(w.statics.count(), ref.count())
					for k: int in w.residency.keys():
						w.regions.release(k, "ref")
			if run == 2:
				w.statics.flush()
			tr.append(e.x)
			tr.append(e.z)
		tracks.append(tr)
	assert_gt(sliced_ticks, 3, "region sets were applied over several ticks")
	assert_eq(tracks[0], tracks[1], "same seed and input: identical runs")
	assert_eq(tracks[0], tracks[2], "sliced == immediate")
	gut.p("T20e SLICED %d ticks with queued blocks; golem end %.2f, %.2f" % [sliced_ticks, tracks[0][tracks[0].size() - 2], tracks[0][tracks[0].size() - 1]])
