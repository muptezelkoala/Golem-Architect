class_name TerrainKit
extends RefCounted
## Görev 17 terrain bake kit (offline tools only; excluded from the APK): the per-sample ground splat and Low colour
## of tools/terrain/bake_splat.gd (moved here unchanged, so the 300 m bake and the regional bake share one rule) and
## the regional assembly (tools/terrain/region_bake.gd): every region cell is generated in a window (cell + margin),
## and a global sample takes the windows' values with a partition-of-unity cross-fade around the cell borders. The
## blended value depends only on the windows that contain the sample, each computed on its own: generation order
## cannot change it, neighbour tiles share their edge samples exactly, and height, slope, normal, water and
## material stay continuous across borders and corners.

const STONY: Array[String] = ["gravel", "pebbles", "scree", "paving"]
## fibrous layers never give the soft detail (straw lines on bare camp / road soil)
const NOT_SOFT: Array[String] = ["grass", "dry_heath", "moss", "leaf_litter"]


# --- regional cross-fade ---

## 1D weight of the window whose core is [c0, c1] at coordinate v: 1 inside, smooth fall to 0 across a band of
## `band` centred on each core edge (the neighbour's weight rises the same way: the two sum to 1).
static func weight_1d(c0: float, c1: float, band: float, v: float) -> float:
	var h: float = band * 0.5
	var a: float = clampf((v - (c0 - h)) / band, 0.0, 1.0)
	var b: float = clampf(((c1 + h) - v) / band, 0.0, 1.0)
	return (a * a * (3.0 - 2.0 * a)) * (b * b * (3.0 - 2.0 * b))


## Blend weight of region cell (cx, cz) (size r) at world (x, z).
static func weight(cx: int, cz: int, r: float, band: float, x: float, z: float) -> float:
	return weight_1d(float(cx) * r, float(cx + 1) * r, band, x) * weight_1d(float(cz) * r, float(cz + 1) * r, band, z)


# --- splat (one sample of bake_splat.gd) ---

## Planes of one bake sample: [q (12 layer weights, sum 255), fields RGBA, surface RGBA, road]. t: the layout terrain
## (sampled at x, z first: t.sample()); hs: centre / left / right / down / up heights; fl: flow, sed, ero, scree,
## conc, moist.
static func splat_sample(gl: GroundLayers, t: Terrain, x: float, z: float, hc: float, hl: float, hr: float, hd: float, hu: float, cell: float, fl: PackedFloat32Array) -> Array:
	var nl: int = gl.layer_count()
	var moss: int = gl.index_of("moss")
	var heath: int = gl.index_of("dry_heath")
	var nrm: Vector3 = Vector3(hl - hr, 2.0 * cell, hd - hu).normalized()
	t.sample(x, z)
	var cliff: float = t.cliff_f(x, z) if not t.cliffs.is_empty() else 0.0
	var f: PackedFloat32Array = gl.fields(Vector3(x, hc, z), nrm, t.out_path, t.out_wet, t.out_road_d, cliff, 0.0)
	var flow: float = fl[0]
	var sed: float = fl[1]
	var ero: float = fl[2]
	var scree: float = fl[3]
	var conc: float = fl[4]
	var moist: float = fl[5]
	# Render-only fields across the world. Use relief from the unchanged height grid.
	var edge := f[GroundLayers.F_EDGE] - 0.5
	var fine := ValueNoise.noise2(x * 0.44, z * 0.44, 149) - 0.5
	var regional := 0.55 * f[GroundLayers.F_ZONE2] + 0.45 * ValueNoise.noise2(x / 26.0, z / 26.0, 151)
	var rim := edge * 0.44 + fine * 0.22
	var rd := t.out_road_d + rim
	var road: float = (1.0 - smoothstep(0.55, 1.12, rd)) * smoothstep(0.0, 0.42, t.out_path)
	f[GroundLayers.F_ROAD] = maxf(road, t.out_path * 0.58)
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
	var verge := 1.0 - road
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
	var f3: PackedByteArray = PackedByteArray([clampi(roundi(moist * 255.0), 0, 255), clampi(roundi(flow * 255.0), 0, 255),
		clampi(roundi(clampf(sed / 0.6, 0.0, 1.0) * 255.0), 0, 255), clampi(roundi(clampf(ero / 1.0, 0.0, 1.0) * 255.0), 0, 255)])
	var s4: PackedByteArray = PackedByteArray([clampi(roundi((nrm.x * 0.5 + 0.5) * 255.0), 0, 255), clampi(roundi((nrm.z * 0.5 + 0.5) * 255.0), 0, 255),
		clampi(roundi(clampf(0.5 + conc * 1.5, 0.0, 1.0) * 255.0), 0, 255), clampi(roundi(clampf(scree / 0.3, 0.0, 1.0) * 255.0), 0, 255)])
	return [q, f3, s4, road]


# --- Low colour (bake_splat.gd _bake_low) ---

## Linear mean colour of an sRGB image (downscaled first).
static func mean_lin(img: Image) -> Color:
	var im: Image = img.duplicate()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(64, 64, Image.INTERPOLATE_CUBIC)
	var acc: Color = Color(0, 0, 0, 0)
	for y: int in 64:
		for x: int in 64:
			var c: Color = im.get_pixel(x, y).srgb_to_linear()
			acc += c
	return acc / 4096.0


## World Low meta: layer means (biome albedo), tone-pull gains toward the coverage-weighted mean (cov: mean weight per
## layer; a regional world passes a fixed coverage, not one measured over a whole grid), rock mean, wet / stony
## flags, the soft / stony detail layers and the 256 px detail tile.
static func low_meta(cov: PackedFloat32Array) -> Dictionary:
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
		means.append(mean_lin(sl))
	var rock: Color = mean_lin(Image.load_from_file(ProjectSettings.globalize_path("res://assets/materials/rock/albedo.webp")))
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
	# detail tile: luminance ratio (x 0.5) of the most covered soft / stony layer
	var m2: int = 256
	var det: PackedByteArray = PackedByteArray()
	det.resize(m2 * m2 * 4)
	var srcs: Array[Image] = [slices[soft_i], slices[stony_i if stony_i >= 0 else soft_i]]
	var lum: Array[PackedFloat32Array] = []
	for q: int in 2:
		var im: Image = srcs[q].duplicate()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(m2, m2, Image.INTERPOLATE_LANCZOS)
		var a: PackedFloat32Array = PackedFloat32Array()
		a.resize(m2 * m2)
		var mean: float = 0.0
		for y: int in m2:
			for x: int in m2:
				var c: Color = im.get_pixel(x, y).srgb_to_linear()
				var l: float = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
				a[y * m2 + x] = l
				mean += l
		mean /= float(m2 * m2)
		for i: int in m2 * m2:
			a[i] /= maxf(mean, 0.001)
		lum.append(a)
	for i: int in m2 * m2:
		det[i * 4] = clampi(roundi(clampf(lum[0][i] * 0.5, 0.0, 1.0) * 255.0), 0, 255)
		det[i * 4 + 1] = clampi(roundi(clampf(lum[1][i] * 0.5, 0.0, 1.0) * 255.0), 0, 255)
		det[i * 4 + 2] = 0
		det[i * 4 + 3] = 255
	return {"nl": nl, "layers": layers, "means": means, "gains": gains, "rock": rock, "wet": wet, "stony": stony,
		"soft_i": soft_i, "stony_i": stony_i, "target": target, "pull": pull, "det": det, "m": m2}


## Low colour (sRGB rgb + stony share) of one sample from its planes (k: sample index in planes) and road weight.
static func low_colour(meta: Dictionary, planes: Array, k: int, road: float) -> PackedByteArray:
	var nl: int = meta["nl"]
	var means: Array[Color] = meta["means"]
	var gains: Array[Vector3] = meta["gains"]
	var wet: PackedFloat32Array = meta["wet"]
	var stony: PackedFloat32Array = meta["stony"]
	var c: Color = Color(0, 0, 0)
	var wl: float = 0.0
	var st: float = 0.0
	for li: int in nl:
		var w: float = float((planes[li / 4] as PackedByteArray)[k * 4 + (li % 4)]) / 255.0
		if w <= 0.0:
			continue
		var g: Vector3 = gains[li]
		c += Color(means[li].r * g.x, means[li].g * g.y, means[li].b * g.z) * w
		wl += w * wet[li]
		st += w * stony[li]
	var p3: PackedByteArray = planes[3]
	var p4: PackedByteArray = planes[4]
	var moist: float = float(p3[k * 4]) / 255.0
	var flow: float = float(p3[k * 4 + 1]) / 255.0
	var dep: float = float(p3[k * 4 + 2]) / 255.0
	var cav: float = clampf((float(p4[k * 4 + 2]) / 255.0 - 0.5) * 4.0, 0.0, 1.0)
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
	c *= 1.0 + 0.38 * road
	st = maxf(st, road * 0.76)
	var s: Color = Color(clampf(c.r, 0.0, 1.0), clampf(c.g, 0.0, 1.0), clampf(c.b, 0.0, 1.0)).linear_to_srgb()
	return PackedByteArray([clampi(roundi(s.r * 255.0), 0, 255), clampi(roundi(s.g * 255.0), 0, 255), clampi(roundi(s.b * 255.0), 0, 255),
		clampi(roundi(clampf(st, 0.0, 1.0) * 255.0), 0, 255)])


## low.bin layout (TerrainBake.low_data): meta + colour grid (n x n RGBA8; n 0 = none: the regional world's colour
## lives in its Low tiles) + detail tile.
static func write_low(path: String, meta: Dictionary, n: int, col: PackedByteArray) -> void:
	var nl: int = meta["nl"]
	var means: Array[Color] = meta["means"]
	var gains: Array[Vector3] = meta["gains"]
	var rock: Color = meta["rock"]
	var f: FileAccess = FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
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
	f.store_32(int(meta["m"]))
	f.store_buffer(meta["det"])
	f.close()

# --- base channels (dump_base.gd) ---

## The 11 constraint channels of tools/terrain/dump_base.gd on n x n samples from (ox, oz), CELL 0.5: t / tf the
## layout terrain with / without hills, settle [[x, z, r]], pilot {x0, z0, x1, z1, fade}.
static func dump(t: Terrain, tf: Terrain, def: Dictionary, settle: Array, pilot: Dictionary, ox: float, oz: float, n: int) -> Array[PackedFloat32Array]:
	const CELL: float = 0.5
	var ch: int = 11
	var data: Array[PackedFloat32Array] = []
	for c: int in ch:
		var a: PackedFloat32Array = PackedFloat32Array()
		a.resize(n * n)
		data.append(a)
	for j: int in n:
		var z: float = oz + float(j) * CELL
		for i: int in n:
			var x: float = ox + float(i) * CELL
			var k: int = j * n + i
			data[0][k] = t.height_at(x, z)
			data[1][k] = tf.height_at(x, z)
			var rd: float = t.road_d(x, z)
			data[2][k] = minf(rd, 99.0)
			data[3][k] = t.road_half_w()
			var nv: Terrain.Nearest = t._river_idx.nearest(x, z, Terrain.Nearest.new()) if not t.rivers.is_empty() else null
			data[4][k] = (nv.d - t.rivers[nv.poly].half_w) if nv != null and nv.poly >= 0 else 99.0
			data[5][k] = t.cliff_f(x, z)
			var s: float = 0.0
			for st: Array in settle:
				var d: float = Vector2(x - float(st[0]), z - float(st[1])).length() / float(st[2])
				s = maxf(s, 1.0 - smoothstep(0.75, 1.35, d))
			data[6][k] = s
			var bz: float = 0.0
			for b: Terrain.Bridge in t.bridges:
				var rx: float = x - b.x
				var rz: float = z - b.z
				var u: float = absf(rx * b.dx + rz * b.dz)
				var v: float = absf(-rx * b.dz + rz * b.dx)
				bz = maxf(bz, (1.0 - smoothstep(b.half_len + 1.0, b.half_len + 5.0, u)) * (1.0 - smoothstep(b.half_wid + 1.0, b.half_wid + 4.0, v)))
			data[7][k] = bz
			var pd: float = 0.0
			for p: Dictionary in def.get("ponds", []):
				var dx: float = x - float(p["x"])
				var dz: float = z - float(p["z"])
				var r: float = Terrain.pond_radius(p, atan2(dz, dx))
				pd = maxf(pd, 1.0 - smoothstep(1.0, 1.8, sqrt(dx * dx + dz * dz) / r))
			data[8][k] = pd
			var fd: float = float(pilot["fade"])
			var pw: float = minf(minf(x - float(pilot["x0"]), float(pilot["x1"]) - x), minf(z - float(pilot["z0"]), float(pilot["z1"]) - z))
			data[9][k] = smoothstep(0.0, fd, pw)
			data[10][k] = 1.0 if t.is_solid(x, z) else 0.0
	return data
