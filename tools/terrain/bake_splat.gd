extends SceneTree
## Aşama 32 terrain bake, step 3 (headless): ground layer splat + erosion fields + height normals on the 0.5 m grid.
##   godot --headless --path godot -s ../tools/terrain/bake_splat.gd -- FIELDS.bin
## Reads data/terrain/height.bin (via Terrain) and the erosion fields from tools/terrain/erode.c. Layer weights come
## from data/biomes.json (GroundLayers rules) fed with the erosion data: slope / hollows / moisture from the eroded
## surface, flow, deposit, erosion, debris. Writes data/terrain/splat.bin (zstd): int32 n, float32 cell, float32
## origin, int32 planes, then planes x n x n x RGBA8:
##   0-2 layer weights (biome slots 0-3, 4-7, 8-11; sum 255), 3 fields (R moisture, G flow, B deposit, A erosion),
##   4 surface (R/G normal x/z of the 0.5 m height, B cavity, A debris).
## Aşama 32.1: also data/terrain/low.bin (TerrainBake.low_data): per-layer mean colour (from the biome albedo
## array source) + tone-pull gain (biomes.json tonePull: each layer's mean pulled toward the coverage-weighted mean),
## the Low-quality colour map on the same grid (terrain.gdshader low_path: the layer blend, moisture / deposit /
## channel tones, puddle darkening and cavity of the Medium shader, averaged per texel) and a 256 px detail tile
## (R = luminance ratio of the most covered soft layer, G = of the most covered stony layer). Any texture set:
## re-run this bake after changing the biome layers.

func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var fb: PackedByteArray = FileAccess.get_file_as_bytes(args[0])
	var n: int = fb.decode_s32(0)
	var cell: float = fb.decode_float(4)
	var org: float = fb.decode_float(8)
	var nc: int = fb.decode_s32(12)
	var fl: PackedFloat32Array = fb.slice(16).to_float32_array()
	var nn: int = n * n
	assert(fl.size() == nc * nn)
	var gen: WorldGen = WorldGen.new().build(DataStore.load_json)
	var t: Terrain = gen.terrain
	var gl: GroundLayers = GroundLayers.new(gen)
	var nl: int = gl.layer_count()
	var road := PackedFloat32Array()
	road.resize(nn)
	var planes: Array[PackedByteArray] = []
	for p: int in 5:
		var a: PackedByteArray = PackedByteArray()
		a.resize(nn * 4)
		planes.append(a)
	var hs: PackedFloat32Array = PackedFloat32Array()
	hs.resize(nn)
	for j: int in n:
		for i: int in n:
			hs[j * n + i] = t.height_at(org + i * cell, org + j * cell)
	var t0: int = Time.get_ticks_msec()
	var fl6: PackedFloat32Array = PackedFloat32Array()
	fl6.resize(6)
	for j: int in n:
		var z: float = org + j * cell
		for i: int in n:
			var x: float = org + i * cell
			var k: int = j * n + i
			for c6: int in 6:
				fl6[c6] = fl[c6 * nn + k]
			# Görev 17: the per-sample rule lives in godot/bake/terrain_kit.gd (shared with the regional bake)
			var r: Array = TerrainKit.splat_sample(gl, t, x, z, hs[k], hs[j * n + maxi(i - 1, 0)], hs[j * n + mini(i + 1, n - 1)],
				hs[maxi(j - 1, 0) * n + i], hs[mini(j + 1, n - 1) * n + i], cell, fl6)
			road[k] = r[3]
			var q: PackedInt32Array = r[0]
			for li: int in 12:
				planes[li / 4][k * 4 + (li % 4)] = q[li]
			var f3: PackedByteArray = r[1]
			var s4: PackedByteArray = r[2]
			for c4: int in 4:
				planes[3][k * 4 + c4] = f3[c4]
				planes[4][k * 4 + c4] = s4[c4]
		if j % 100 == 0:
			print("SPLAT row %d/%d %.0f s" % [j, n, (Time.get_ticks_msec() - t0) / 1000.0])
	_bake_low(gl, n, planes, road)
	var out: FileAccess = FileAccess.open_compressed("res://data/terrain/splat.bin", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	out.store_32(n)
	out.store_float(cell)
	out.store_float(org)
	out.store_32(5)
	for p: PackedByteArray in planes:
		out.store_buffer(p)
	out.close()
	print("SPLAT done n=%d layers=%d %.0f s" % [n, nl, (Time.get_ticks_msec() - t0) / 1000.0])
	quit()


func _bake_low(gl: GroundLayers, n: int, planes: Array[PackedByteArray], road: PackedFloat32Array) -> void:
	var nl: int = gl.layer_count()
	# coverage (mean splat weight) of this grid: the tone-pull target
	var cov: PackedFloat32Array = PackedFloat32Array()
	cov.resize(nl)
	var nn: int = n * n
	for k: int in range(0, nn, 7):
		for li: int in nl:
			cov[li] += float(planes[li / 4][k * 4 + (li % 4)])
	var meta: Dictionary = TerrainKit.low_meta(cov)
	var layers: Array = meta["layers"]
	print("LOW target %s soft %s stony %s pull %.2f" % [meta["target"], (layers[int(meta["soft_i"])] as Dictionary)["mat"], (layers[maxi(int(meta["stony_i"]), 0)] as Dictionary)["mat"], meta["pull"]])
	# colour map: the Medium shader's colour terms (terrain.gdshader defaults) on the baked fields
	var col: PackedByteArray = PackedByteArray()
	col.resize(nn * 4)
	for k: int in nn:
		var c4: PackedByteArray = TerrainKit.low_colour(meta, planes, k, road[k])
		for q: int in 4:
			col[k * 4 + q] = c4[q]
	TerrainKit.write_low("res://data/terrain/low.bin", meta, n, col)
	var gains: Array[Vector3] = meta["gains"]
	var gs: Array[String] = []
	for li: int in nl:
		gs.append("%s %.2f/%.2f/%.2f" % [(layers[li] as Dictionary)["mat"], gains[li].x, gains[li].y, gains[li].z])
	print("LOW done: " + ", ".join(gs))
