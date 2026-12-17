extends GutTest
## Aşama 32 baked terrain (tools/terrain): the sim height comes from data/terrain/height.bin.
## - loaded, bilinear (exact at grid nodes, linear between), analytic fallback outside the grid
## - walkable ground (not water / cliff) stays under the slope limit away from the cliff ramps
## - the walkable mask is the analytic layout's (water test on the layout height)

const SLOPE_LIMIT: float = 0.8

var _t: Terrain


func before_all() -> void:
	var w: Dictionary = DataStore.load_json("world")
	_t = Terrain.new(w["terrain"])


func test_loaded_and_bilinear() -> void:
	assert_true(_t.has_heightmap(), "heightmap loaded")
	var h00: float = _t.height_at(10.0, -20.0)
	var h10: float = _t.height_at(10.5, -20.0)
	var hm: float = _t.height_at(10.25, -20.0)
	assert_almost_eq(hm, (h00 + h10) * 0.5, 1e-9, "linear between nodes")
	assert_eq(_t.height_at(10.25, -20.0), hm, "repeatable")
	# outside the grid: analytic
	assert_eq(_t.height_at(400.0, 0.0), _t.analytic_height_at(400.0, 0.0))


func test_walkable_slope() -> void:
	var steep: int = 0
	var n: int = 0
	var worst: float = 0.0
	var z: float = -136.0
	while z < 136.0:
		var x: float = -136.0
		while x < 136.0:
			if not _t.is_solid(x, z) and _t.cliff_f(x, z, 3.0) <= 0.0:
				n += 1
				var gx: float = (_t.height_at(x + 0.5, z) - _t.height_at(x - 0.5, z))
				var gz: float = (_t.height_at(x, z + 0.5) - _t.height_at(x, z - 0.5))
				var s: float = sqrt(gx * gx + gz * gz)
				worst = maxf(worst, s)
				if s > SLOPE_LIMIT:
					steep += 1
			x += 1.0
		z += 1.0
	gut.p("TERRAIN walkable %d, slope > %.2f: %d, worst %.2f" % [n, SLOPE_LIMIT, steep, worst])
	assert_lt(float(steep), n * 0.001, "walkable ground above the slope limit (outside cliff ramps)")


func test_walkable_mask_is_layout() -> void:
	# water is decided on the analytic layout height: the baked grid never moves a bank
	var diff: int = 0
	var z: float = -80.0
	while z < -20.0:
		var x: float = -20.0
		while x < 80.0:
			var w: float = _t.water_surface_at(x, z)
			var a: bool = w != -INF and w - _t.analytic_height_at(x, z) > 0.05
			if a != _t.is_water(x, z):
				diff += 1
			x += 0.5
		z += 0.5
	assert_eq(diff, 0)


func test_splat_bake() -> void:
	var w: Dictionary = DataStore.load_json("world")
	var b: TerrainBake = TerrainBake.load_for(w)
	assert_not_null(b, "splat bake loaded")
	if b == null:
		return
	assert_eq(b.planes.size(), TerrainBake.PLANES)
	assert_eq(b.textures.size(), TerrainBake.PLANES)
	var nl: int = 11
	for p: Vector2 in [Vector2(0, 0), Vector2(19, -56), Vector2(-21, 16), Vector2(100, 100)]:
		var ws: PackedFloat32Array = b.weights(p.x, p.y, nl)
		var s: float = 0.0
		for v: float in ws:
			s += v
		assert_almost_eq(s, 1.0, 0.02, "weights sum at %s" % p)
		assert_gt(b.normal(p.x, p.y).y, 0.3)


func test_low_road_and_moss_distribution() -> void:
	var bake := TerrainBake.load_for(DataStore.load_json("world"))
	var low: Image = (TerrainBake.low_data()["color"] as Texture2D).get_image()
	assert_eq(low.get_width(), bake.n)
	var moss := GroundLayers.new(null).index_of("moss")
	var centres := 0
	var visible := 0
	var shaded := 0
	for j: int in range(0, bake.n, 6):
		for i: int in range(0, bake.n, 6):
			var x := bake.org + i * bake.cell
			var z := bake.org + j * bake.cell
			_t.sample(x, z)
			var growth := bake.weights(x, z, 11)[moss]
			if _t.out_road_d < 0.3 and _t.out_path > 0.95:
				centres += 1
				if low.get_pixel(i, j).a > 0.65 and growth < 0.04:
					visible += 1
			elif growth > 0.25:
				shaded += 1
	assert_gt(centres, 10)
	assert_gt(visible * 10, centres * 9)
	assert_gt(shaded, 10)
