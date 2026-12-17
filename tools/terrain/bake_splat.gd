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
const STONY: Array[String] = ["gravel", "pebbles", "scree", "paving"]
## fibrous layers never give the soft detail (straw lines on bare camp / road soil)
const NOT_SOFT: Array[String] = ["grass", "dry_heath", "moss", "leaf_litter"]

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
	var moss := gl.index_of("moss")
	var heath := gl.index_of("dry_heath")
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
			# Render-only fields across the world. Use relief from the unchanged height grid.
			var edge := f[GroundLayers.F_EDGE] - 0.5
			var fine := ValueNoise.noise2(x * 0.44, z * 0.44, 149) - 0.5
			var regional := 0.55 * f[GroundLayers.F_ZONE2] + 0.45 * ValueNoise.noise2(x / 26.0, z / 26.0, 151)
			var rim := edge * 0.44 + fine * 0.22
			var rd := t.out_road_d + rim
			road[k] = (1.0 - smoothstep(0.55, 1.12, rd)) * smoothstep(0.0, 0.42, t.out_path)
			f[GroundLayers.F_ROAD] = maxf(road[k], t.out_path * 0.58)
			f[GroundLayers.F_ROAD_EDGE] = smoothstep(0.57, 0.94, rd) * (1.0 - smoothstep(1.04, 1.62 + edge * 0.55, rd))
			f[GroundLayers.F_CONC] = clampf(conc * 6.0, -1.0, 1.0)
			moist = clampf(moist * 0.68 + f[GroundLayers.F_DAMP] * 0.32 + (regional - 0.5) * 0.38 + rim * 0.35 + f[GroundLayers.F_FOREST] * 0.11, 0.0, 1.0)
			f[GroundLayers.F_DAMP] = moist
			f[GroundLayers.F_FLOW] = flow
			f[GroundLayers.F_SED] = sed
			f[GroundLayers.F_ERO] = ero
			f[GroundLayers.F_SCREE] = scree
			var w: PackedFloat32Array = gl.weights_from_fields(f)
			# Redistribute existing weights. Keep the travelled centre free of moss and ash.
			var verge := 1.0 - road[k]
			var roots := maxf(gl.contact_at(x, z), cliff * 0.62)
			var growth := roots * smoothstep(0.28, 0.72, moist) * verge * 0.72
			var burn := smoothstep(0.38, 0.76, 1.0 - regional + rim) * (1.0 - smoothstep(0.32, 0.62, moist)) * verge * 0.68
			w[moss] *= verge
			var total := 0.0
			for li: int in nl:
				total += w[li]
			for li: int in nl:
				w[li] *= (1.0 - growth) * (1.0 - burn) / maxf(total, 0.0001)
			w[heath] += burn * (1.0 - growth)
			w[moss] += growth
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


## Linear mean colour of an sRGB image (downscaled first).
func _mean_lin(img: Image) -> Color:
	var im: Image = img.duplicate()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(64, 64, Image.INTERPOLATE_CUBIC)
	var acc: Color = Color(0, 0, 0, 0)
	for y: int in 64:
		for x: int in 64:
			var c: Color = im.get_pixel(x, y).srgb_to_linear()
			acc += c
	return acc / 4096.0


func _bake_low(gl: GroundLayers, n: int, planes: Array[PackedByteArray], road: PackedFloat32Array) -> void:
	var all: Dictionary = DataStore.load_json("biomes")
	var bid: String = str(all.get("default", "temperate"))
	var b: Dictionary = (all["biomes"] as Dictionary)[bid]
	var layers: Array = b["layers"]
	var nl: int = layers.size()
	var atlas: Image = Image.load_from_file(ProjectSettings.globalize_path("res://assets/materials/biomes/%s_alb.webp" % bid))
	var ts: int = atlas.get_width()
	var means: Array[Color] = []
	var slices: Array[Image] = []
	for i: int in nl:
		var sl: Image = atlas.get_region(Rect2i(0, i * ts, ts, ts))
		slices.append(sl)
		means.append(_mean_lin(sl))
	var rock: Color = _mean_lin(Image.load_from_file(ProjectSettings.globalize_path("res://assets/materials/rock/albedo.webp")))
	# coverage (mean splat weight) and the tone-pull target
	var cov: PackedFloat32Array = PackedFloat32Array()
	cov.resize(nl)
	var nn: int = n * n
	for k: int in range(0, nn, 7):
		for li: int in nl:
			cov[li] += float(planes[li / 4][k * 4 + (li % 4)])
	var ctot: float = 0.0
	for li: int in nl:
		ctot += cov[li]
	var target: Color = Color(0, 0, 0)
	for li: int in nl:
		target += means[li] * (cov[li] / ctot)
	var pull: float = float(b.get("tonePull", 0.0))
	var gains: Array[Vector3] = []
	for li: int in nl:
		var m: Color = means[li]
		# capped: a layer keeps its own character (wet mud stays darker, grass greener)
		var gv: Vector3 = Vector3(lerpf(1.0, target.r / maxf(m.r, 0.002), pull), lerpf(1.0, target.g / maxf(m.g, 0.002), pull), lerpf(1.0, target.b / maxf(m.b, 0.002), pull))
		gains.append(gv.clamp(Vector3(0.8, 0.8, 0.8), Vector3(1.3, 1.3, 1.3)))
	var wet: PackedFloat32Array = PackedFloat32Array()
	var stony: PackedFloat32Array = PackedFloat32Array()
	var soft_i: int = 0
	var stony_i: int = -1
	for li: int in nl:
		var mat: String = str((layers[li] as Dictionary).get("mat", ""))
		wet.append(float((layers[li] as Dictionary).get("wet", 0.0)))
		stony.append(1.0 if mat in STONY else 0.0)
		if mat in STONY:
			if stony_i < 0 or cov[li] > cov[stony_i]:
				stony_i = li
		elif not mat in NOT_SOFT and (cov[li] > cov[soft_i] or stony[soft_i] > 0.0 or str((layers[soft_i] as Dictionary).get("mat", "")) in NOT_SOFT):
			soft_i = li
	print("LOW target %s soft %s stony %s pull %.2f" % [target, (layers[soft_i] as Dictionary)["mat"], (layers[maxi(stony_i, 0)] as Dictionary)["mat"], pull])
	# colour map: the Medium shader's colour terms (terrain.gdshader defaults) on the baked fields
	var col: PackedByteArray = PackedByteArray()
	col.resize(nn * 4)
	for k: int in nn:
		var c: Color = Color(0, 0, 0)
		var wl: float = 0.0
		var st: float = 0.0
		for li: int in nl:
			var w: float = float(planes[li / 4][k * 4 + (li % 4)]) / 255.0
			if w <= 0.0:
				continue
			var g: Vector3 = gains[li]
			c += Color(means[li].r * g.x, means[li].g * g.y, means[li].b * g.z) * w
			wl += w * wet[li]
			st += w * stony[li]
		var moist: float = float(planes[3][k * 4]) / 255.0
		var flow: float = float(planes[3][k * 4 + 1]) / 255.0
		var dep: float = float(planes[3][k * 4 + 2]) / 255.0
		var cav: float = clampf((float(planes[4][k * 4 + 2]) / 255.0 - 0.5) * 4.0, 0.0, 1.0)
		var dt: float = clampf((moist - 0.45) * 2.0, -1.0, 1.0)
		c *= 1.0 - dt * 0.5 * 0.35
		var tint: Color = Color(0.93, 1.0, 0.97) if dt > 0.0 else Color(1.06, 1.0, 0.9)
		var tk: float = absf(dt) * 0.5 * 0.7
		c = Color(c.r * lerpf(1.0, tint.r, tk), c.g * lerpf(1.0, tint.g, tk), c.b * lerpf(1.0, tint.b, tk))
		var chn: float = smoothstep(0.3, 0.85, flow)
		var wetf: float = clampf(wl * 0.9 + chn * 0.5, 0.0, 1.0)
		var silt: float = dep * 0.25
		var sl: float = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
		c = c.lerp(Color(sl * 1.08, sl * 1.04, sl * 0.98), silt)
		c *= 1.0 - wetf * 0.18
		var pud: float = smoothstep(0.5, 0.66, wl * 0.55 + chn * cav * 0.8) * 0.55
		c *= 1.0 - pud * 0.22
		# layer AO + relief cavity (Medium: ao_albedo 0.4 of the layer AO ~0.8 and the cavity)
		c *= lerpf(1.0, 0.82 * (1.0 - cav * 0.25), 0.4)
		# Bake worn road contrast and stone detail into the existing two Low samples.
		c *= 1.0 + 0.38 * road[k]
		st = maxf(st, road[k] * 0.76)
		var s: Color = Color(clampf(c.r, 0.0, 1.0), clampf(c.g, 0.0, 1.0), clampf(c.b, 0.0, 1.0)).linear_to_srgb()
		col[k * 4] = clampi(roundi(s.r * 255.0), 0, 255)
		col[k * 4 + 1] = clampi(roundi(s.g * 255.0), 0, 255)
		col[k * 4 + 2] = clampi(roundi(s.b * 255.0), 0, 255)
		col[k * 4 + 3] = clampi(roundi(clampf(st, 0.0, 1.0) * 255.0), 0, 255)
	# detail tile: luminance ratio (x 0.5) of the most covered soft / stony layer
	var m: int = 256
	var det: PackedByteArray = PackedByteArray()
	det.resize(m * m * 4)
	var srcs: Array[Image] = [slices[soft_i], slices[stony_i if stony_i >= 0 else soft_i]]
	var lum: Array[PackedFloat32Array] = []
	for q: int in 2:
		var im: Image = srcs[q].duplicate()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(m, m, Image.INTERPOLATE_LANCZOS)
		var a: PackedFloat32Array = PackedFloat32Array()
		a.resize(m * m)
		var mean: float = 0.0
		for y: int in m:
			for x: int in m:
				var c: Color = im.get_pixel(x, y).srgb_to_linear()
				var l: float = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
				a[y * m + x] = l
				mean += l
		mean /= float(m * m)
		for i: int in m * m:
			a[i] /= maxf(mean, 0.001)
		lum.append(a)
	for i: int in m * m:
		det[i * 4] = clampi(roundi(clampf(lum[0][i] * 0.5, 0.0, 1.0) * 255.0), 0, 255)
		det[i * 4 + 1] = clampi(roundi(clampf(lum[1][i] * 0.5, 0.0, 1.0) * 255.0), 0, 255)
		det[i * 4 + 2] = 0
		det[i * 4 + 3] = 255
	var f: FileAccess = FileAccess.open_compressed("res://data/terrain/low.bin", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_32(nl)
	for li: int in nl:
		f.store_float(means[li].r)
		f.store_float(means[li].g)
		f.store_float(means[li].b)
		f.store_float(gains[li].x)
		f.store_float(gains[li].y)
		f.store_float(gains[li].z)
	f.store_float(rock.r)
	f.store_float(rock.g)
	f.store_float(rock.b)
	f.store_32(n)
	f.store_buffer(col)
	f.store_32(m)
	f.store_buffer(det)
	f.close()
	var gs: Array[String] = []
	for li: int in nl:
		gs.append("%s %.2f/%.2f/%.2f" % [(layers[li] as Dictionary)["mat"], gains[li].x, gains[li].y, gains[li].z])
	print("LOW done: " + ", ".join(gs))
