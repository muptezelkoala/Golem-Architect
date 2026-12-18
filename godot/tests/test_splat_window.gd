extends GutTest
## Görev 14 GPU ground streaming (render/splat_window.gd): the sliding window reads exactly the baked splat / Low
## colour numbers (CPU mirror of terrain.gdshader win_read), stays continuous across region cell borders, uploads only
## the cells that enter the window, and its size does not depend on the world size (synthetic 4 km pack).

const SYN: String = "user://t14_splat_%d.bin"
const SYN_LOW: String = "user://t14_low_%d.bin"


func _terrain_def() -> Dictionary:
	return DataStore.load_json("world")["terrain"]


func _low_whole() -> Image:
	return (TerrainBake.low_data()["color"] as Texture2D).get_image()


static func _bilinear(img: Image, fx: float, fz: float) -> Color:
	var ix: int = int(fx)
	var iz: int = int(fz)
	var a: Color = img.get_pixel(ix, iz).lerp(img.get_pixel(ix + 1, iz), fx - float(ix))
	var b: Color = img.get_pixel(ix, iz + 1).lerp(img.get_pixel(ix + 1, iz + 1), fx - float(ix))
	return a.lerp(b, fz - float(iz))


static func _close(a: Color, b: Color, eps: float) -> bool:
	return absf(a.r - b.r) <= eps and absf(a.g - b.g) <= eps and absf(a.b - b.b) <= eps and absf(a.a - b.a) <= eps


func test_window_reads_the_whole_grid_numbers_across_cell_borders() -> void:
	var td: Dictionary = _terrain_def()
	var pk: TilePack = TilePack.open(str(td["splatTiles"]))
	var bake: TerrainBake = TerrainBake.load_for(DataStore.load_json("world"))
	var w: SplatWindow = SplatWindow.create(pk, TilePack.open(str(td["lowTiles"])), true)
	assert_not_null(w)
	w.update(10.0, -20.0, -1)
	assert_eq(w.uploads, 9)
	assert_true(w.pending.is_empty())
	var low: Image = _low_whole()
	var bad: int = 0
	var checked: int = 0
	# points around the cell borders x / z = 0 and +-128 (window cells -1..1) and inside cells
	for x: float in [-127.9, -64.3, -0.26, 0.0, 0.24, 31.7, 127.75, 128.0]:
		for z: float in [-128.0, -100.1, -0.5, 0.0, 0.3, 64.6, 127.9]:
			for p: int in 5:
				checked += 1
				if not _close(w.sample(p, x, z), bake.rgba(p, x, z), 0.5 / 255.0):
					bad += 1
			var fx: float = (x - bake.org) / bake.cell
			var fz: float = (z - bake.org) / bake.cell
			checked += 1
			if not _close(w.sample(SplatWindow.LOW_PLANE, x, z), _bilinear(low, fx, fz), 0.5 / 255.0):
				bad += 1
	assert_eq(bad, 0, "window samples == whole grid samples (%d points)" % checked)
	# continuity: just either side of a cell border
	for p: int in [0, 4, SplatWindow.LOW_PLANE]:
		assert_true(_close(w.sample(p, 127.999, 40.0), w.sample(p, 128.001, 40.0), 2.0 / 255.0))
		assert_true(_close(w.sample(p, -30.0, -0.001), w.sample(p, -30.0, 0.001), 2.0 / 255.0))


## Synthetic periodic RGBA tile (shared edge consistent: value from the global sample index mod 256).
static func _syn_tile(planes: int) -> PackedByteArray:
	var b: PackedByteArray = PackedByteArray()
	b.resize(planes * 257 * 257 * 4)
	for p: int in planes:
		for j: int in 257:
			for i: int in 257:
				var k: int = ((p * 257 + j) * 257 + i) * 4
				b[k] = (i % 256) * 255 / 255
				b[k + 1] = (j % 256)
				b[k + 2] = (p * 40 + 10) & 255
				b[k + 3] = ((i + j) % 256)
	return b


func _syn_packs(half: float) -> Array:
	var n: int = int(half * 2.0 / 0.5) + 1
	var t5: PackedByteArray = _syn_tile(5)
	var t1: PackedByteArray = _syn_tile(1)
	var p: String = SYN % int(half)
	var l: String = SYN_LOW % int(half)
	assert_eq(TilePack.write(p, TilePack.KIND_RGBA8, 5, n, 0.5, -half, 128.0, null, func(_cx: int, _cz: int) -> PackedByteArray: return t5), "")
	assert_eq(TilePack.write(l, TilePack.KIND_RGBA8, 1, n, 0.5, -half, 128.0, null, func(_cx: int, _cz: int) -> PackedByteArray: return t1), "")
	return [TilePack.open(p), TilePack.open(l)]


func test_big_world_window_moves_uploads_only_entering_cells() -> void:
	var half: float = 2000.0
	var packs: Array = _syn_packs(half)
	var w: SplatWindow = SplatWindow.create(packs[0], packs[1], true)
	assert_not_null(w)
	var x0: float = -half + 60.0
	w.update(x0, 50.0, -1)
	assert_eq(w.uploads, 9)
	# walk east 3.6 km along z = 50 (one cell row): each recentre uploads exactly the 3 cells that entered
	var steps: int = 0
	var x: float = x0
	while x < half - 60.0:
		x += 4.0
		var before: int = w.uploads
		var moved: bool = w.update(x, 50.0, -1)
		if moved:
			steps += 1
			assert_eq(w.uploads - before, 3, "recentre at x %.0f uploads 3 cells" % x)
		else:
			assert_eq(w.uploads, before)
	assert_gt(steps, 20)
	# hysteresis: crossing back and forth over a border by less than HYST does not move the window
	var m: int = w.moves
	for k: int in 20:
		w.update(w.org0 + float(w.center.x) * w.region + (-10.0 if k % 2 == 0 else 10.0), 50.0, -1)
	assert_eq(w.moves, m)
	# window contents after the walk: every window cell holds its own key, samples continuous
	for k: int in w.keys():
		assert_eq(w.slot_key[SplatWindow.slot_of(k)], k)
	var bx: float = w.org0 + float(w.center.x) * w.region
	assert_true(_close(w.sample(0, bx - 0.001, 60.0), w.sample(0, bx + 0.001, 60.0), 2.0 / 255.0))
	# a diagonal move uploads 5 cells
	var before2: int = w.uploads
	w.update(w.org0 + float(w.center.x + 1) * w.region + 64.0, w.org0 + float(w.center.y + 1) * w.region + 64.0, -1)
	assert_eq(w.uploads - before2, 5)
	# frame budget: one cell per call, nearest first
	w.update(x0, 50.0, 1)
	assert_eq(w.pending.size(), 8)
	assert_eq(w.slot_key[SplatWindow.slot_of(WorldSpace.cell_key(w.cell_of(x0), w.cell_of(50.0)))], WorldSpace.cell_key(w.cell_of(x0), w.cell_of(50.0)))
	# the GPU array is K^2 x 6 layers whatever the world size; the tile stores keep only window + LRU tiles
	assert_eq(w.tex.get_layers(), SplatWindow.K * SplatWindow.K * SplatWindow.PLANES)
	assert_lte((packs[0] as TilePack).store.tile_count(), 9 + 8)
	gut.p("T14 WIN 4km: %d moves, %d cell uploads, array %d layers of %d px" % [w.moves, w.uploads, w.tex.get_layers(), w.side])
