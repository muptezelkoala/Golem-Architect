extends SceneTree
## Aşama 32 terrain bake, step 3 (headless): ground layer splat + erosion fields + height normals on the 0.5 m grid.
##   godot --headless --path godot -s ../tools/terrain/bake_splat.gd -- FIELDS.bin
## Reads data/terrain/height.bin (via Terrain) and the erosion fields from tools/terrain/erode.c. Layer weights come
## from data/biomes.json (GroundLayers rules) fed with the erosion data: slope / hollows / moisture from the eroded
## surface, flow, deposit, erosion, debris. Writes data/terrain/splat.bin (zstd): int32 n, float32 cell, float32
## origin, int32 planes, then planes x n x n x RGBA8:
##   0-2 layer weights (biome slots 0-3, 4-7, 8-11; sum 255), 3 fields (R moisture, G flow, B deposit, A erosion),
##   4 surface (R/G normal x/z of the 0.5 m height, B cavity, A debris).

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
	for j: int in n:
		var z: float = org + j * cell
		for i: int in n:
			var x: float = org + i * cell
			var k: int = j * n + i
			var hl: float = hs[j * n + maxi(i - 1, 0)]
			var hr: float = hs[j * n + mini(i + 1, n - 1)]
			var hd: float = hs[maxi(j - 1, 0) * n + i]
			var hu: float = hs[mini(j + 1, n - 1) * n + i]
			var nrm: Vector3 = Vector3(hl - hr, 2.0 * cell, hd - hu).normalized()
			t.sample(x, z)
			var cliff: float = t.cliff_f(x, z) if not t.cliffs.is_empty() else 0.0
			var f: PackedFloat32Array = gl.fields(Vector3(x, hs[k], z), nrm, t.out_path, t.out_wet, t.out_road_d, cliff, 0.0)
			var flow: float = fl[k]
			var sed: float = fl[nn + k]
			var ero: float = fl[2 * nn + k]
			var scree: float = fl[3 * nn + k]
			var conc: float = fl[4 * nn + k]
			var moist: float = fl[5 * nn + k]
			# pilot only (until approved): outside, the pre-32 field rules (no erosion data)
			var pw: float = TerrainBake.pilot_weight(gen.world_def, x, z)
			f[GroundLayers.F_CONC] = lerpf(f[GroundLayers.F_CONC], clampf(conc * 6.0, -1.0, 1.0), pw)
			f[GroundLayers.F_DAMP] = lerpf(f[GroundLayers.F_DAMP], clampf(moist + f[GroundLayers.F_FOREST] * 0.12, 0.0, 1.0), pw)
			f[GroundLayers.F_FLOW] = flow * pw
			f[GroundLayers.F_SED] = sed * pw
			f[GroundLayers.F_ERO] = ero * pw
			f[GroundLayers.F_SCREE] = scree * pw
			var w: PackedFloat32Array = gl.weights_from_fields(f)
			# quantize: sum exactly 255 (largest remainder)
			var q: PackedInt32Array = PackedInt32Array()
			q.resize(12)
			var tot: int = 0
			for li: int in nl:
				q[li] = int(floorf(w[li] * 255.0))
				tot += q[li]
			while tot < 255:
				var best: int = 0
				var bv: float = -1.0
				for li: int in nl:
					var r: float = w[li] * 255.0 - float(q[li])
					if r > bv:
						bv = r
						best = li
				q[best] += 1
				w[best] = float(q[best]) / 255.0 - 1.0
				tot += 1
			for li: int in 12:
				planes[li / 4][k * 4 + (li % 4)] = q[li]
			planes[3][k * 4] = clampi(roundi(moist * 255.0), 0, 255)
			planes[3][k * 4 + 1] = clampi(roundi(flow * 255.0), 0, 255)
			planes[3][k * 4 + 2] = clampi(roundi(clampf(sed / 0.6, 0.0, 1.0) * 255.0), 0, 255)
			planes[3][k * 4 + 3] = clampi(roundi(clampf(ero / 1.0, 0.0, 1.0) * 255.0), 0, 255)
			planes[4][k * 4] = clampi(roundi((nrm.x * 0.5 + 0.5) * 255.0), 0, 255)
			planes[4][k * 4 + 1] = clampi(roundi((nrm.z * 0.5 + 0.5) * 255.0), 0, 255)
			planes[4][k * 4 + 2] = clampi(roundi(clampf(0.5 + conc * 1.5, 0.0, 1.0) * 255.0), 0, 255)
			planes[4][k * 4 + 3] = clampi(roundi(clampf(scree / 0.3, 0.0, 1.0) * 255.0), 0, 255)
		if j % 100 == 0:
			print("SPLAT row %d/%d %.0f s" % [j, n, (Time.get_ticks_msec() - t0) / 1000.0])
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
