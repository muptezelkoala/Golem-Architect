extends GutTest
## Görev 13 regional terrain: region tiles (sim/tile_pack.gd, sim/tile_store.gd) read exactly the numbers of the
## whole files, evict / reload deterministically, never take unreadable ground as walkable, and keep memory bounded
## by the resident cells, not by the world size (synthetic 4 km and 8 km worlds, one repeated tile).

const SYN: String = "user://t13_syn_%d.bin"


func _world() -> Dictionary:
	return DataStore.load_json("world")


func _legacy_terrain_def() -> Dictionary:
	var d: Dictionary = (_world()["terrain"] as Dictionary).duplicate()
	d.erase("heightTiles")
	return d


func test_height_tiles_match_whole_file_bit_exact() -> void:
	var tiled: Terrain = Terrain.new(_world()["terrain"])
	var whole: Terrain = Terrain.new(_legacy_terrain_def())
	assert_not_null(tiled._hp, "world.json heightTiles in use")
	assert_null(whole._hp)
	var bad: int = 0
	var n: int = 0
	# Region edges (x, z = -128, 0, 128) and their neighbourhood, plus a coarse sweep.
	var xs: Array[float] = []
	for e: float in [-128.0, 0.0, 128.0]:
		for d: float in [-0.75, -0.5, -0.25, -0.0001, 0.0, 0.0001, 0.25, 0.5]:
			xs.append(e + d)
	for v: int in range(-151, 152, 7):
		xs.append(float(v) + 0.37)
	for x: float in xs:
		for z: float in xs:
			n += 1
			var a: float = tiled.height_at(x, z)
			var b: float = whole.height_at(x, z)
			if a != b:
				bad += 1
	assert_eq(bad, 0, "%d / %d heights differ" % [bad, n])


func test_cliff_tiles_match_one_whole_bitmap() -> void:
	var tiled: Terrain = Terrain.new(_world()["terrain"])
	var d: Dictionary = _legacy_terrain_def()
	d["regionSize"] = 1024.0  # one tile over the whole bitmap = the old bake
	var whole: Terrain = Terrain.new(d)
	assert_eq(tiled._cs, 256)
	assert_gt(whole._cs, tiled._cs, "coarse lattice: one or two tiles over the bitmap")
	var bad: int = 0
	var rock: int = 0
	for j: int in range(0, tiled._cliff_n, 2):
		for i: int in range(0, tiled._cliff_n, 2):
			var x: float = -150.0 + (float(i) + 0.5) * 0.5
			var z: float = -150.0 + (float(j) + 0.5) * 0.5
			var a: bool = tiled.is_cliff(x, z)
			if a:
				rock += 1
			if a != whole.is_cliff(x, z):
				bad += 1
	assert_gt(rock, 100, "the map has cliffs")
	assert_eq(bad, 0)


func test_splat_tiles_match_whole_file() -> void:
	var w: Dictionary = _world()
	var tiled: TerrainBake = TerrainBake.load_for(w)
	var w2: Dictionary = w.duplicate(true)
	(w2["terrain"] as Dictionary).erase("splatTiles")
	var whole: TerrainBake = TerrainBake.load_for(w2)
	assert_not_null(tiled.pack)
	assert_null(whole.pack)
	assert_eq(tiled.n, whole.n)
	var imgs: Array[Image] = TerrainBake.whole_images(tiled.pack)
	for p: int in TerrainBake.PLANES:
		assert_true(imgs[p].get_data() == whole.planes[p], "plane %d assembled from tiles" % p)
	var bad: int = 0
	for x: float in [-151.9, -128.0, -127.99, -0.01, 0.0, 0.3, 127.99, 128.0, 151.9]:
		for z: float in [-150.0, -128.0, -64.2, 0.0, 128.0, 140.7]:
			for p: int in TerrainBake.PLANES:
				if tiled.rgba(p, x, z) != whole.rgba(p, x, z):
					bad += 1
	assert_eq(bad, 0)


func test_cross_return_evict_reload() -> void:
	var pk: TilePack = TilePack.open(str(_world()["terrain"]["heightTiles"]))
	var st: TileStore = pk.store
	var keep: int = st.extra
	st.extra = 1
	st.set_resident("sim", PackedInt64Array())
	var t: Terrain = Terrain.new(_world()["terrain"])
	var home: PackedInt64Array = PackedInt64Array([WorldSpace.cell_key(0, 0)])
	st.set_resident("t13", home)
	var h_home: float = t.height_at(10.0, 10.0)
	var far_key: int = WorldSpace.cell_key(-2, -2)
	var h_far: float = t.height_at(-140.0, -140.0)
	assert_true(st.has_tile(far_key), "read on demand")
	# Back home: the far tile is not resident; with no extra room it goes on the next residency change.
	st.extra = 0
	t.height_at(10.0, 10.0)
	var unl: int = st.unloads
	st.set_resident("t13", home)
	assert_false(st.has_tile(far_key), "evicted")
	assert_gt(st.unloads, unl)
	var loads: int = st.loads
	var t2: Terrain = Terrain.new(_world()["terrain"])
	assert_eq(t2.height_at(-140.0, -140.0), h_far, "reloaded tile: same value")
	assert_eq(st.loads, loads + 1)
	assert_eq(t2.height_at(10.0, 10.0), h_home)
	st.extra = keep
	st.set_resident("t13", PackedInt64Array())


## Periodic synthetic ground: every tile identical, edges continuous (row 0 = row S of the neighbour).
static func _syn_h(i: int, j: int) -> float:
	return 2.0 * sin(TAU * float(i) / 256.0) + 1.5 * cos(TAU * float(j) / 256.0)


static func _syn_tile(_cx: int, _cz: int) -> PackedByteArray:
	var t: PackedFloat32Array = PackedFloat32Array()
	t.resize(257 * 257)
	for j: int in 257:
		for i: int in 257:
			t[j * 257 + i] = _syn_h(i, j)
	return t.to_byte_array()


func _syn_pack(half: float, bad_cell: Vector2i = Vector2i(9999, 9999)) -> String:
	var path: String = SYN % int(half) + ("_bad" if bad_cell.x != 9999 else "")
	var n: int = int(half * 2.0 / 0.5) + 1
	var tile: PackedByteArray = _syn_tile(0, 0)
	var fn: Callable = func(cx: int, cz: int) -> PackedByteArray:
		return PackedByteArray([1, 2, 3]) if Vector2i(cx, cz) == bad_cell else tile
	assert_eq(TilePack.write(path, TilePack.KIND_F32, 1, n, 0.5, -half, 128.0, null, fn), "")
	return path


func _syn_terrain(path: String, half: float) -> Terrain:
	return Terrain.new({"heightTiles": path, "bitmapHalf": half, "seed": 1})


## Walk corner to corner and back across a synthetic world; returns [peak bytes, max tiles, heights].
func _walk(half: float) -> Array:
	var path: String = _syn_pack(half)
	var t: Terrain = _syn_terrain(path, half)
	var st: TileStore = t._hp.store
	var space: WorldSpace = WorldSpace.from_data({"id": "syn%d" % int(half), "halfSize": half, "walkHalf": half - 10.0}, {})
	var res: RegionResidency = RegionResidency.new(space)
	var max_tiles: int = 0
	var hs: PackedFloat64Array = PackedFloat64Array()
	var steps: int = 120
	for k: int in range(0, steps + 1) + range(steps, -1, -1):
		var f: float = float(k) / float(steps)
		var x: float = lerpf(-half + 20.0, half - 20.0, f)
		var z: float = lerpf(-half + 20.0, half - 20.0, f) * 0.7
		var d: Dictionary = res.update(x, z)
		if not (d["load"] as PackedInt64Array).is_empty() or not (d["unload"] as PackedInt64Array).is_empty():
			st.set_resident("sim", res.keys())
		# the sim's neighbourhood + a render margin of 100 m
		for o: Vector2 in [Vector2.ZERO, Vector2(100, 0), Vector2(-100, 0), Vector2(0, 100), Vector2(0, -100)]:
			hs.append(t.height_at(x + o.x, z + o.y))
		max_tiles = maxi(max_tiles, st.tile_count())
	return [st.peak_bytes, max_tiles, hs, st.loads, st.unloads]


func test_big_world_memory_follows_resident_cells_not_world_size() -> void:
	var r4: Array = _walk(2000.0)
	var r8: Array = _walk(4000.0)
	var tile_bytes: int = 257 * 257 * 4
	var whole4: int = 8001 * 8001 * 4
	# 5 x 5 resident at most (radius 1 + unload slack 1) + 8 extra tiles
	assert_lte(int(r4[1]), 33)
	assert_lte(int(r4[0]), 33 * tile_bytes)
	assert_lte(int(r8[0]), 33 * tile_bytes, "8 km: same bound as 4 km")
	assert_lt(int(r4[0]) * 20, whole4, "far below the whole 4 km grid")
	assert_gt(int(r4[4]), 0, "tiles were released on the way")
	# Walking back: the same heights at the same points (reloaded tiles give the same numbers).
	var hs: PackedFloat64Array = r4[2]
	var steps: int = 120
	var bad: int = 0
	for k: int in steps + 1:
		for o: int in 5:
			if hs[5 * k + o] != hs[5 * ((steps + 1) + (steps - k)) + o]:
				bad += 1
	assert_eq(bad, 0)
	gut.p("T13 MEM 4km peak %d KB (%d tiles, loads %d, unloads %d) | 8km peak %d KB | whole 4 km grid %d KB" % [int(r4[0]) / 1024, int(r4[1]), int(r4[3]), int(r4[4]), int(r8[0]) / 1024, whole4 / 1024])


func test_synthetic_tile_edges_are_continuous() -> void:
	var t: Terrain = _syn_terrain(_syn_pack(2000.0), 2000.0)
	# Edge x = 128 (cell 0 | cell 1): the bilinear value on the line and just across it.
	for z: float in [3.3, 77.7, 130.25]:
		var on: float = t.height_at(128.0, z)
		var left: float = t.height_at(127.9999, z)
		var right: float = t.height_at(128.0001, z)
		assert_almost_eq(left, on, 0.01)
		assert_almost_eq(right, on, 0.01)
	# Grid points: exactly the generating function (row / column shared between tiles).
	assert_eq(t.height_at(128.0, 0.0), _f32(_syn_h(0, 0)))


static func _f32(v: float) -> float:
	return PackedFloat32Array([v])[0]


func test_unreadable_tile_is_not_walkable_ground() -> void:
	var path: String = _syn_pack(2000.0, Vector2i(3, 2))
	var t: Terrain = _syn_terrain(path, 2000.0)
	var x: float = 3.0 * 128.0 + 40.0
	var z: float = 2.0 * 128.0 + 40.0
	assert_false(t.ground_known(x, z))
	assert_push_error("corrupt tile")
	assert_true(t.is_solid(x, z), "unknown ground blocks movement")
	assert_true(is_nan(t._hm_at(x, z)), "no baked height invented")
	assert_true(t.ground_known(x - 128.0, z))
	assert_false(t.is_solid(x - 128.0, z))


func test_concurrent_readers_get_the_same_heights() -> void:
	var w: Dictionary = _world()["terrain"]
	var ref: Terrain = Terrain.new(w)
	var pts: Array[Vector2] = []
	for i: int in 150:
		pts.append(Vector2(-150.0 + float(i * 37 % 300), -150.0 + float(i * 53 % 300)))
	var want: PackedFloat64Array = PackedFloat64Array()
	for p: Vector2 in pts:
		want.append(ref.height_at(p.x, p.y))
	var out: Array = [PackedFloat64Array(), PackedFloat64Array(), PackedFloat64Array(), PackedFloat64Array()]
	var tasks: Array[int] = []
	for k: int in 4:
		tasks.append(WorkerThreadPool.add_task(func() -> void:
			var t: Terrain = Terrain.new(w)
			var r: PackedFloat64Array = PackedFloat64Array()
			for p: Vector2 in pts:
				r.append(t.height_at(p.x, p.y))
				t.is_solid(p.x, p.y)
			out[k] = r))
	# Evict while the workers read.
	for i: int in 20:
		TilePack.open(str(w["heightTiles"])).store.set_resident("t13c", PackedInt64Array([WorldSpace.cell_key(i % 4 - 2, 0)]))
	for id: int in tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	for k: int in 4:
		assert_true(out[k] == want, "worker %d" % k)
	TilePack.open(str(w["heightTiles"])).store.set_resident("t13c", PackedInt64Array())


## Görev 17: a pack bigger than PART_MAX spills into part files and reads back the same tiles.
func test_multi_part_pack_reads_back() -> void:
	var path: String = "user://t17_parts.bin"
	var n: int = 8001
	var fn: Callable = func(cx: int, cz: int) -> PackedByteArray:
		var b: PackedByteArray = PackedByteArray()
		b.resize(257 * 257 * 4)
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = cx * 1000 + cz
		for k: int in range(0, b.size(), 4):
			b.encode_float(k, rng.randf())
		return b
	assert_eq(TilePack.write(path, TilePack.KIND_F32, 1, n, 0.5, -2000.0, 128.0, null, fn), "")
	assert_true(FileAccess.file_exists(path + ".1"), "spilled into a part file")
	TilePack.forget_all()
	var pk: TilePack = TilePack.open(path)
	for c: Vector2i in [Vector2i(-16, -16), Vector2i(0, 0), Vector2i(15, 15), Vector2i(3, -9)]:
		var t: PackedFloat32Array = pk.tile(WorldSpace.cell_key(c.x, c.y))
		assert_eq(t.to_byte_array(), fn.call(c.x, c.y), "tile %s" % c)
