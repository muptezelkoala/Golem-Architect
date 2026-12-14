extends SceneTree
## Aşama 32.3b-2 LB (baked cover) for the Low quality: the Medium cover placement (CoverWorld + data/art/cover.json,
## the same clusters, seed and ground mapping) rasterised into the Low colour map (data/terrain/low.bin colour plane,
## 0.5 m splat grid). No geometry and no extra texture read at run time: the Low terrain path keeps its two reads, it
## only gets another colour map (data/terrain/low_lb.bin, same layout; chosen by data/art/view.json quality.low.lowMap).
##   godot --headless --path godot -s ../tools/terrain/bake_lb.gd
## Per tuft: a soft top-down footprint (radius from the card's photo aspect x height x footprint), opacity = the atlas
## cell's alpha coverage x the kind weight; colour = the cell's mean kept texel colour x the tuft's base colour (type
## hue, tone, tint jitter) through the card shader's common grade. Per texel: accumulated coverage -> blend weight
## (strength, capped at max) toward the coverage-weighted cover colour. Settings in cover.json "lowbake".
## 32.5: re-run after the Z1-Z6 ground bake (tools/terrain/bake) and the zone mapping change; nothing else.

const OUT_PATH: String = "res://data/terrain/low_lb.bin"


func _init() -> void:
	var t0: int = Time.get_ticks_msec()
	var gen: WorldGen = WorldGen.new().build(DataStore.load_json)
	var gl: GroundLayers = GroundLayers.new(gen)
	var bake: TerrainBake = TerrainBake.load_for(gen.world_def)
	var cfg: Dictionary = CoverScatter.load_config("res://data/art/cover.json")
	var view: Dictionary = DataStore.load_json("art/view")
	var vc: Dictionary = view["cover"]
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(vc["atlas_meta"])))
	var smeta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(vc["stones_meta"])))
	var cw: CoverWorld = CoverWorld.new(gen, gl, bake, cfg, meta, smeta)
	var lb: Dictionary = cfg["lowbake"]
	var kinds: Dictionary = lb["kinds"]
	var tint: Array = lb["grade_tint"]
	var sat: float = float(lb["grade_sat"])
	var bright: float = float(lb["brightness"])
	# atlas cells: mean linear colour and alpha coverage of the kept texels (the card shader's 0.4 cut)
	var atlas: Image = Image.load_from_file(ProjectSettings.globalize_path(str(vc["atlas"])))
	atlas.convert(Image.FORMAT_RGBA8)
	var cmean: Dictionary = {}
	var ccov: Dictionary = {}
	for c: Dictionary in meta["cells"]:
		var uv: Array = c["uv"]
		var x0: int = int(float(uv[0]) * atlas.get_width())
		var y0: int = int(float(uv[1]) * atlas.get_height())
		var x1: int = int(float(uv[2]) * atlas.get_width())
		var y1: int = int(float(uv[3]) * atlas.get_height())
		var s: Color = Color(0, 0, 0, 0)
		var k: int = 0
		for y: int in range(y0, y1, 2):
			for x: int in range(x0, x1, 2):
				var p: Color = atlas.get_pixel(x, y)
				if p.a >= 0.4:
					s += p.srgb_to_linear()
					k += 1
		cmean[str(c["id"])] = s / float(maxi(k, 1))
		ccov[str(c["id"])] = float(k) / float(maxi(((x1 - x0) / 2) * ((y1 - y0) / 2), 1))
	# the Low colour map as it is
	var f: FileAccess = FileAccess.open_compressed(TerrainBake.LOW_PATH, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var nl: int = f.get_32()
	var head: PackedFloat32Array = PackedFloat32Array()
	for i: int in nl * 6 + 3:
		head.append(f.get_float())
	var n: int = f.get_32()
	var col: PackedByteArray = f.get_buffer(n * n * 4)
	var m: int = f.get_32()
	var det: PackedByteArray = f.get_buffer(m * m * 4)
	f.close()
	var cell: float = bake.cell
	var org: float = bake.org
	assert(n == bake.n, "low.bin grid != splat grid")
	var acc: PackedFloat32Array = PackedFloat32Array()
	acc.resize(n * n)
	var cs: PackedFloat32Array = PackedFloat32Array()
	cs.resize(n * n * 3)
	var terrain: Terrain = Terrain.new(gen.terrain.def)
	var chunk: float = 16.0
	var k0: int = floori(org / chunk)
	var k1: int = ceili((org + float(n) * cell) / chunk)
	var tufts: int = 0
	var fp: float = float(lb["footprint"])
	var types: Array = cfg["types"]
	for kz: int in range(k0, k1):
		for kx: int in range(k0, k1):
			var out: Dictionary = cw.build(Vector2i(kx, kz), chunk, terrain, str(lb["quality"]), "V2", {"points": true})
			if not out.has("points"):
				continue
			var pts: PackedFloat32Array = out["points"]
			var pc: PackedStringArray = out["point_cells"]
			for q: int in pc.size():
				var b: int = q * 7
				var t: Dictionary = types[int(pts[b + 3])]
				var kw: float = float(kinds.get(str(t["kind"]), 0.0))
				if kw <= 0.0 or not cmean.has(pc[q]):
					continue
				tufts += 1
				var cd: Dictionary = cw.cells[pc[q]]
				var hgt: float = pts[b + 2]
				var wid: float = hgt * float(cd["w"]) / maxf(float(cd["h"]), 0.01) if str(t["kind"]) != "debris" else hgt
				var rr: float = maxf(0.5 * wid * fp, cell * 0.35)
				var mc: Color = cmean[pc[q]]
				var base: Color = Color(mc.r * pts[b + 4], mc.g * pts[b + 5], mc.b * pts[b + 6])
				var l: float = 0.2126 * base.r + 0.7152 * base.g + 0.0722 * base.b
				var gc: Color = Color(lerpf(l, base.r, sat) * float(tint[0]), lerpf(l, base.g, sat) * float(tint[1]), lerpf(l, base.b, sat) * float(tint[2])) * bright
				var op: float = float(ccov[pc[q]]) * kw
				var px: float = pts[b]
				var pz: float = pts[b + 1]
				var i0: int = floori((px - rr - org) / cell)
				var i1: int = floori((px + rr - org) / cell)
				var j0: int = floori((pz - rr - org) / cell)
				var j1: int = floori((pz + rr - org) / cell)
				# area of the disc per texel (approximate: texel centre inside, normalised to the disc area)
				var tot: float = 0.0
				var ws: Array[Vector3] = []
				for j: int in range(j0, j1 + 1):
					for i: int in range(i0, i1 + 1):
						if i < 0 or j < 0 or i >= n or j >= n:
							continue
						var dx: float = org + (float(i) + 0.5) * cell - px
						var dz: float = org + (float(j) + 0.5) * cell - pz
						var w: float = maxf(0.0, 1.0 - sqrt(dx * dx + dz * dz) / (rr + cell * 0.5))
						if w > 0.0:
							ws.append(Vector3(float(i), float(j), w))
							tot += w
				if tot <= 0.0:
					continue
				var area: float = PI * rr * rr * op / (cell * cell)
				for e: Vector3 in ws:
					var ti: int = int(e.y) * n + int(e.x)
					var a: float = area * e.z / tot
					acc[ti] += a
					cs[ti * 3] += gc.r * a
					cs[ti * 3 + 1] += gc.g * a
					cs[ti * 3 + 2] += gc.b * a
	var strength: float = float(lb["strength"])
	var kmax: float = float(lb["max"])
	var touched: int = 0
	var ksum: float = 0.0
	var out_col: PackedByteArray = col.duplicate()
	for ti: int in n * n:
		if acc[ti] <= 0.0:
			continue
		var kk: float = minf(kmax, 1.0 - exp(-acc[ti] * strength))
		var g: Color = Color(col[ti * 4] / 255.0, col[ti * 4 + 1] / 255.0, col[ti * 4 + 2] / 255.0).srgb_to_linear()
		var cv: Color = Color(cs[ti * 3] / acc[ti], cs[ti * 3 + 1] / acc[ti], cs[ti * 3 + 2] / acc[ti])
		var r: Color = g.lerp(cv, kk).linear_to_srgb()
		out_col[ti * 4] = clampi(roundi(r.r * 255.0), 0, 255)
		out_col[ti * 4 + 1] = clampi(roundi(r.g * 255.0), 0, 255)
		out_col[ti * 4 + 2] = clampi(roundi(r.b * 255.0), 0, 255)
		touched += 1
		ksum += kk
	var w2: FileAccess = FileAccess.open_compressed(OUT_PATH, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	w2.store_32(nl)
	for v: float in head:
		w2.store_float(v)
	w2.store_32(n)
	w2.store_buffer(out_col)
	w2.store_32(m)
	w2.store_buffer(det)
	w2.close()
	print("LB done: tufts %d, texels touched %d (%.1f %%), mean blend %.3f, %d ms -> %s" % [tufts, touched, 100.0 * float(touched) / float(n * n), ksum / float(maxi(touched, 1)), Time.get_ticks_msec() - t0, OUT_PATH])
	quit(0)
