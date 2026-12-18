extends SceneTree
## Görev 17 regional terrain bake (headless): a big world's ground produced cell by cell, never on one world grid.
##   godot --headless --path godot -s ../tools/terrain/region_bake.gd -- CONFIG.json OUTDIR CX0 CZ0 CX1 CZ1 [--rev] [--erode EXE]
## For each region cell of the square block CX0..CX1 x CZ0..CZ1 (cached per cell in OUTDIR/win, rebuilt only when
## missing): the layout constraint channels on a window = cell + margin (TerrainKit.dump), erosion of that window
## (tools/terrain/erode.c --window: droplets from the global lattice, the world's fixed flow normalisation). Then
## every tile is assembled from the windows that reach it (TerrainKit.weight cross-fade across a band on each border;
## renormalised where a neighbour window is not baked yet: rebake those tiles when it is) -> height, splat planes,
## Low colour, cliff bits -> TilePacks in OUTDIR (+ low_meta.bin: the world's Low meta, coverage taken from the
## reference world, so a cell's colour never depends on which cells were baked) and OUTDIR/world.json. Prints
## REGION lines (timings, memory, sizes, seam checks). --rev bakes the windows in reverse order (order check).
## LB: the Low colour without the cover raster (the cover bake is not regional yet).
## Görev 17 (frontier): --phase windows|tiles|packs|all and --part I N (cells with index % N == I) let N processes
## share a phase (tools/terrain/region-bake-par); tiles go to OUTDIR/tile, --packdir DIR writes the packs there.
## terrainGen.stamps: authored grids (another world's height / splat / Low / LB tiles, same 0.5 m lattice) laid over
## a rect, the bake faded in over `fade` m inside its edge (frontier: the 300 m meadow at the centre).

const CELL: float = 0.5


func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	var out: String = a[1]
	var cx0: int = int(a[2])
	var cz0: int = int(a[3])
	var cx1: int = int(a[4])
	var cz1: int = int(a[5])
	var rev: bool = "--rev" in a
	var phi: int = a.find("--phase")
	var phase: String = a[phi + 1] if phi >= 0 else "all"
	var qi: int = a.find("--part")
	var part: int = int(a[qi + 1]) if qi >= 0 else 0
	var parts: int = int(a[qi + 2]) if qi >= 0 else 1
	var di: int = a.find("--packdir")
	var packdir: String = a[di + 1] if di >= 0 else out
	var ei: int = a.find("--erode")
	var erode: String = a[ei + 1] if ei >= 0 else ProjectSettings.globalize_path("res://../tools/terrain/.cache/erode")
	DirAccess.make_dir_recursive_absolute(out + "/win")
	var tg: Dictionary = cfg["terrainGen"]
	var r: float = float(cfg["regionSize"])
	var s: int = int(round(r / CELL))
	var mn: int = int(round(float(tg["margin"]) / CELL))
	var band: float = float(tg["band"])
	var def: Dictionary = (cfg["terrain"] as Dictionary).duplicate(true)
	for k: String in ["heightmap", "splat", "heightTiles", "splatTiles", "lowTiles", "lowLbTiles", "cliffTiles", "lowMeta", "low"]:
		def.erase(k)
	var t: Terrain = Terrain.new(def)
	var flat_def: Dictionary = def.duplicate(true)
	flat_def["hills"] = []
	var tf: Terrain = Terrain.new(flat_def)
	var settle: Array = []
	for f: Dictionary in def.get("flats", []):
		settle.append([float(f["x"]), float(f["z"]), float(f["r"])])
	for c: Dictionary in cfg.get("camps", []):
		settle.append([float(c["x"]), float(c["z"]), 11.0])
	var pilot: Dictionary = {"x0": -1.0e9, "z0": -1.0e9, "x1": 1.0e9, "z1": 1.0e9, "fade": 1.0}
	var cells: Array[Vector2i] = []
	for cz: int in range(cz0, cz1 + 1):
		for cx: int in range(cx0, cx1 + 1):
			cells.append(Vector2i(cx, cz))
	if rev:
		cells.reverse()
	var all_cells: Array[Vector2i] = cells.duplicate()
	var mine: Array[Vector2i] = []
	for i: int in cells.size():
		if i % parts == part:
			mine.append(cells[i])
	cells = mine
	DirAccess.make_dir_recursive_absolute(out + "/tile")
	# ---- 1. windows (each on its own: dump + erode) ----
	var t_dump: int = 0
	var t_erode: int = 0
	var made: int = 0
	var peak_win: int = 0
	for c: Vector2i in (cells if phase in ["windows", "all"] else [] as Array[Vector2i]):
		var hp: String = "%s/win/h_%d_%d.bin" % [out, c.x, c.y]
		var fp: String = "%s/win/f_%d_%d.bin" % [out, c.x, c.y]
		if FileAccess.file_exists(hp) and FileAccess.file_exists(fp):
			continue
		var gx0: int = c.x * s - mn
		var gz0: int = c.y * s - mn
		var n: int = s + 2 * mn + 1
		var t0: int = Time.get_ticks_msec()
		var ch: Array[PackedFloat32Array] = TerrainKit.dump(t, tf, def, settle, pilot, float(gx0) * CELL, float(gz0) * CELL, n)
		var bp: String = "%s/win/base_%d_%d.bin" % [out, c.x, c.y]
		var bf: FileAccess = FileAccess.open(bp, FileAccess.WRITE)
		bf.store_32(n)
		bf.store_float(CELL)
		bf.store_float(float(gx0) * CELL)
		bf.store_32(ch.size())
		for p: PackedFloat32Array in ch:
			bf.store_buffer(p.to_byte_array())
		bf.close()
		var t1: int = Time.get_ticks_msec()
		var o: Array = []
		var rc: int = OS.execute(erode, [ProjectSettings.globalize_path(bp), ProjectSettings.globalize_path(hp), ProjectSettings.globalize_path(fp), "--window",
			str(int(tg["seed"])), str(float(tg["flowNorm"][0])), str(float(tg["flowNorm"][1])), str(gx0), str(gz0)], o, true)
		DirAccess.remove_absolute(bp)
		if rc != 0:
			print("REGION erode failed %s: %s" % [c, o])
			quit(1)
			return
		t_dump += t1 - t0
		t_erode += Time.get_ticks_msec() - t1
		made += 1
		# erode: 11 input channels + H, keep, emask, flow, sed, ero, scree, Hmin, H0, dlt, Hs, P8, P20, flb, conc, moist
		peak_win = maxi(peak_win, n * n * 4 * 27)
	print("REGION windows %d baked (%d cached): dump %.1f s, erode %.1f s per window; erode peak ~%d MB" % [made, cells.size() - made,
		float(t_dump) / 1000.0 / maxf(1.0, float(made)), float(t_erode) / 1000.0 / maxf(1.0, float(made)), peak_win / 1048576])
	var side: int = s + 1
	# ---- 2. tiles (assembly + stamps + splat + Low) ----
	if phase in ["tiles", "all"]:
		var wins: Dictionary = {}
		var gen: WorldGen = _layout_gen(cfg, t)
		var gl: GroundLayers = GroundLayers.new(gen)
		var meta: Dictionary = TerrainKit.low_meta(_coverage(str(tg["coverageFrom"]), gl.layer_count()))
		var stamps: Array = tg.get("stamps", [])
		var t2: int = Time.get_ticks_msec()
		for c: Vector2i in cells:
			for dz: int in range(-1, 2):
				for dx: int in range(-1, 2):
					var k: Vector2i = c + Vector2i(dx, dz)
					if not wins.has(k) and all_cells.has(k) and FileAccess.file_exists("%s/win/h_%d_%d.bin" % [out, k.x, k.y]):
						wins[k] = _read_window(out, k, s, mn)
			var tile: Array = _tile(c, wins, s, mn, r, band, gl, t, meta)
			for st: Dictionary in stamps:
				_stamp(st, c, s, tile)
			var f: FileAccess = FileAccess.open("%s/tile/%d_%d.bin" % [out, c.x, c.y], FileAccess.WRITE)
			for q: int in 4:
				var b: PackedByteArray = (tile[q] as PackedFloat32Array).to_byte_array() if q == 0 else tile[q]
				f.store_32(b.size())
				f.store_buffer(b)
			f.close()
		print("REGION tiles %d (part %d/%d): %.1f s per cell" % [cells.size(), part, parts, float(Time.get_ticks_msec() - t2) / 1000.0 / maxf(1.0, float(cells.size()))])
		if phase == "tiles":
			quit(0)
			return
		var meta_path: String = packdir + "/low_meta.bin"
		TerrainKit.write_low(meta_path, meta, 0, PackedByteArray())
	if phase == "windows":
		quit(0)
		return
	# ---- 3. packs over the whole block (every tile file) ----
	var heights: Dictionary = {}
	var splats: Dictionary = {}
	var lows: Dictionary = {}
	var lbs: Dictionary = {}
	for c: Vector2i in all_cells:
		var f2: FileAccess = FileAccess.open("%s/tile/%d_%d.bin" % [out, c.x, c.y], FileAccess.READ)
		if f2 == null:
			continue
		heights[c] = f2.get_buffer(f2.get_32()).to_float32_array()
		splats[c] = f2.get_buffer(f2.get_32())
		lows[c] = f2.get_buffer(f2.get_32())
		lbs[c] = f2.get_buffer(f2.get_32())
		f2.close()
	if not FileAccess.file_exists(packdir + "/low_meta.bin"):
		var gl2: GroundLayers = GroundLayers.new(_layout_gen(cfg, t))
		TerrainKit.write_low(packdir + "/low_meta.bin", TerrainKit.low_meta(_coverage(str(tg["coverageFrom"]), gl2.layer_count())), 0, PackedByteArray())
	var org: float = float(mini(cx0, cz0)) * r
	var span: int = maxi(cx1 - cx0, cz1 - cz0) + 1
	var n_all: int = span * s + 1
	var fn_h: Callable = func(cx: int, cz: int) -> PackedByteArray:
		return (heights.get(Vector2i(cx, cz), _zeros_f(side)) as PackedFloat32Array).to_byte_array()
	var fn_s: Callable = func(cx: int, cz: int) -> PackedByteArray:
		return splats.get(Vector2i(cx, cz), _zeros_b(side * side * 4 * 5))
	var fn_l: Callable = func(cx: int, cz: int) -> PackedByteArray:
		return lows.get(Vector2i(cx, cz), _zeros_b(side * side * 4))
	var fn_lb: Callable = func(cx: int, cz: int) -> PackedByteArray:
		return lbs.get(Vector2i(cx, cz), _zeros_b(side * side * 4))
	var errs: Array[String] = []
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(packdir))
	errs.append(TilePack.write(packdir + "/height_tiles.bin", TilePack.KIND_F32, 1, n_all, CELL, org, r, null, fn_h))
	errs.append(TilePack.write(packdir + "/splat_tiles.bin", TilePack.KIND_RGBA8, 5, n_all, CELL, org, r, null, fn_s))
	errs.append(TilePack.write(packdir + "/low_tiles.bin", TilePack.KIND_RGBA8, 1, n_all, CELL, org, r, null, fn_l))
	errs.append(TilePack.write(packdir + "/low_lb_tiles.bin", TilePack.KIND_RGBA8, 1, n_all, CELL, org, r, null, fn_lb))
	var tc: Terrain = Terrain.new(def)
	var s1: int = tc._cs + 1
	var fn_c: Callable = func(cx: int, cz: int) -> PackedByteArray:
		var bits: PackedByteArray = tc._cliff_tile(WorldSpace.cell_key(cx, cz)) if tc._cliff_any else PackedByteArray()
		var o2: PackedByteArray = PackedByteArray()
		o2.resize(s1 * s1)
		for j: int in tc._cs:
			for i: int in tc._cs:
				o2[j * s1 + i] = bits[j * tc._cs + i] if bits.size() > 0 else 0
		return o2
	errs.append(TilePack.write(packdir + "/cliff_tiles.bin", TilePack.KIND_U8, 1, n_all, CELL, org, r, null, fn_c))
	for e: String in errs:
		if e != "":
			print("REGION pack error: " + e)
	if packdir == out:
		var wdef: Dictionary = {"id": cfg["id"], "halfSize": cfg["halfSize"], "walkHalf": cfg["walkHalf"], "regionSize": r, "chunkSize": cfg["chunkSize"],
			"terrain": def.merged({"heightTiles": out + "/height_tiles.bin", "splatTiles": out + "/splat_tiles.bin", "lowTiles": out + "/low_tiles.bin",
				"lowLbTiles": out + "/low_lb_tiles.bin", "cliffTiles": out + "/cliff_tiles.bin", "lowMeta": out + "/low_meta.bin"}, true)}
		var wf: FileAccess = FileAccess.open(out + "/world.json", FileAccess.WRITE)
		wf.store_string(JSON.stringify(wdef, "  "))
		wf.close()
	var sizes: Dictionary = {}
	var total: int = 0
	for nm: String in ["height_tiles", "splat_tiles", "low_tiles", "low_lb_tiles", "cliff_tiles", "low_meta"]:
		var sz: int = 0
		for pf: String in [packdir + "/" + nm + ".bin", packdir + "/" + nm + ".bin.1", packdir + "/" + nm + ".bin.2", packdir + "/" + nm + ".bin.3"]:
			if FileAccess.file_exists(pf):
				sz += FileAccess.get_file_as_bytes(pf).size()
		sizes[nm] = sz / 1024
		total += sz
	print("REGION packs %d KB for %d cells (%s); peak memory %d MB" % [total / 1024, heights.size(), sizes, OS.get_static_memory_peak_usage() / 1048576])
	var cl: Array[Vector2i] = []
	for c: Vector2i in all_cells:
		if heights.has(c):
			cl.append(c)
	_seams(heights, splats, cl, s)
	quit(0)


## One tile: [heights (S+1)^2, splat planes bytes, Low bytes, LB bytes (= Low: no regional cover raster)].
func _tile(c: Vector2i, wins: Dictionary, s: int, mn: int, r: float, band: float, gl: GroundLayers, t: Terrain, meta: Dictionary) -> Array:
	var side: int = s + 1
	var asm: Dictionary = _assemble(c, wins, s, mn, r, band)
	var hm: PackedFloat32Array = asm["h"]
	var w3: int = side + 2
	var ht: PackedFloat32Array = PackedFloat32Array()
	ht.resize(side * side)
	var planes: Array[PackedByteArray] = []
	for p: int in 5:
		var pb: PackedByteArray = PackedByteArray()
		pb.resize(side * side * 4)
		planes.append(pb)
	var road: PackedFloat32Array = PackedFloat32Array()
	road.resize(side * side)
	var fl6: PackedFloat32Array = PackedFloat32Array()
	fl6.resize(6)
	var fs: Array[PackedFloat32Array] = asm["f"]
	for j: int in side:
		for i: int in side:
			var k: int = j * side + i
			var km: int = (j + 1) * w3 + i + 1
			ht[k] = hm[km]
			for q: int in 6:
				fl6[q] = fs[q][k]
			var x: float = float(c.x * s + i) * CELL
			var z: float = float(c.y * s + j) * CELL
			var sp: Array = TerrainKit.splat_sample(gl, t, x, z, hm[km], hm[km - 1], hm[km + 1], hm[km - w3], hm[km + w3], CELL, fl6)
			road[k] = sp[3]
			var q12: PackedInt32Array = sp[0]
			for li: int in 12:
				planes[li / 4][k * 4 + (li % 4)] = q12[li]
			var f3: PackedByteArray = sp[1]
			var s4: PackedByteArray = sp[2]
			for q4: int in 4:
				planes[3][k * 4 + q4] = f3[q4]
				planes[4][k * 4 + q4] = s4[q4]
	var low: PackedByteArray = PackedByteArray()
	low.resize(side * side * 4)
	for k: int in side * side:
		var lc: PackedByteArray = TerrainKit.low_colour(meta, planes, k, road[k])
		for q: int in 4:
			low[k * 4 + q] = lc[q]
	var sb: PackedByteArray = PackedByteArray()
	for p: PackedByteArray in planes:
		sb.append_array(p)
	return [ht, sb, low, low.duplicate()]


## Lay an authored grid over the tile inside st.rect (weight 1 deeper than st.fade inside the edge, smooth to 0 at
## it): heights, splat bytes, Low and LB from st's packs (same 0.5 m lattice, read by global sample index).
func _stamp(st: Dictionary, c: Vector2i, s: int, tile: Array) -> void:
	var rc: Array = st["rect"]
	var fade: float = float(st["fade"])
	var side: int = s + 1
	var x0: float = float(c.x * s) * CELL
	var z0: float = float(c.y * s) * CELL
	if x0 > float(rc[2]) or x0 + float(s) * CELL < float(rc[0]) or z0 > float(rc[3]) or z0 + float(s) * CELL < float(rc[1]):
		return
	var hp: TilePack = TilePack.open(str(st["heightTiles"]))
	var sp: TilePack = TilePack.open(str(st["splatTiles"]))
	var lp: TilePack = TilePack.open(str(st["lowTiles"]))
	var lbp: TilePack = TilePack.open(str(st["lowLbTiles"]))
	var ht: PackedFloat32Array = tile[0]
	var sb: PackedByteArray = tile[1]
	var low: PackedByteArray = tile[2]
	var lb: PackedByteArray = tile[3]
	var plane_n: int = side * side * 4
	for j: int in side:
		for i: int in side:
			var x: float = x0 + float(i) * CELL
			var z: float = z0 + float(j) * CELL
			var d: float = minf(minf(x - float(rc[0]), float(rc[2]) - x), minf(z - float(rc[1]), float(rc[3]) - z))
			if d <= 0.0:
				continue
			var w: float = smoothstep(0.0, fade, d)
			var gi: int = c.x * s + i
			var gj: int = c.y * s + j
			var k: int = j * side + i
			var hv: Variant = _pack_at(hp, gi, gj)
			if hv == null:
				continue
			ht[k] = lerpf(ht[k], float(hv), w)
			var sv: PackedByteArray = _pack_at(sp, gi, gj)
			var pn: int = sp.side() * sp.side() * 4
			for p: int in 5:
				for q: int in 4:
					var a2: int = p * plane_n + k * 4 + q
					sb[a2] = clampi(roundi(lerpf(float(sb[a2]), float(sv[p * pn + q]), w)), 0, 255)
			var lv: PackedByteArray = _pack_at(lp, gi, gj)
			var lbv: PackedByteArray = _pack_at(lbp, gi, gj)
			for q: int in 4:
				low[k * 4 + q] = clampi(roundi(lerpf(float(low[k * 4 + q]), float(lv[q]), w)), 0, 255)
				lb[k * 4 + q] = clampi(roundi(lerpf(float(lb[k * 4 + q]), float(lbv[q]), w)), 0, 255)
	tile[0] = ht
	tile[1] = sb
	tile[2] = low
	tile[3] = lb


## A pack's sample at global grid index (gi, gj): float (heights) or the bytes from that sample on (RGBA planes:
## plane p at offset p * side^2 * 4); null outside the pack.
func _pack_at(pk: TilePack, gi: int, gj: int) -> Variant:
	var i: int = gi + pk.o
	var j: int = gj + pk.o
	if i < 0 or j < 0 or i >= pk.n or j >= pk.n:
		return null
	var key: int = pk.key_of_index(i, j)
	var tl: Variant = pk.tile(key)
	var side: int = pk.side()
	var li: int = i - pk.first(WorldSpace.key_x(key))
	var lj: int = j - pk.first(WorldSpace.key_z(key))
	if pk.kind == TilePack.KIND_F32:
		return (tl as PackedFloat32Array)[lj * side + li]
	return (tl as PackedByteArray).slice((lj * side + li) * 4)


func _read_window(out: String, c: Vector2i, s: int, mn: int) -> Dictionary:
	var hb: PackedByteArray = FileAccess.get_file_as_bytes("%s/win/h_%d_%d.bin" % [out, c.x, c.y])
	var fb: PackedByteArray = FileAccess.get_file_as_bytes("%s/win/f_%d_%d.bin" % [out, c.x, c.y])
	var n: int = hb.decode_s32(0)
	var h: PackedFloat32Array = hb.slice(12).to_float32_array()
	var fl: PackedFloat32Array = fb.slice(16).to_float32_array()
	var f: Array = []
	for q: int in 6:
		f.append(fl.slice(q * n * n, (q + 1) * n * n))
	return {"n": n, "gx0": c.x * s - mn, "gz0": c.y * s - mn, "h": h, "f": f}


## Blended height on the tile + 1 sample margin ((S + 3)^2) and fields on the tile ((S + 1)^2): per window that
## reaches the tile, its separable weights (TerrainKit.weight = wx * wz) accumulate into sums, then divide.
func _assemble(c: Vector2i, wins: Dictionary, s: int, mn: int, r: float, band: float) -> Dictionary:
	var side: int = s + 1
	var w3: int = side + 2
	var sh: PackedFloat64Array = PackedFloat64Array()
	sh.resize(w3 * w3)
	var sw: PackedFloat64Array = PackedFloat64Array()
	sw.resize(w3 * w3)
	var sf: Array[PackedFloat64Array] = []
	for q: int in 6:
		var a: PackedFloat64Array = PackedFloat64Array()
		a.resize(side * side)
		sf.append(a)
	var gi0: int = c.x * s - 1
	var gj0: int = c.y * s - 1
	for dz: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var k: Vector2i = c + Vector2i(dx, dz)
			if not wins.has(k):
				continue
			var wv: Dictionary = wins[k]
			var n: int = wv["n"]
			var ox: int = gi0 - int(wv["gx0"])
			var oz: int = gj0 - int(wv["gz0"])
			var wx: PackedFloat64Array = PackedFloat64Array()
			wx.resize(w3)
			var wz: PackedFloat64Array = PackedFloat64Array()
			wz.resize(w3)
			for i: int in w3:
				var li: int = ox + i
				wx[i] = TerrainKit.weight_1d(float(k.x) * r, float(k.x + 1) * r, band, float(gi0 + i) * CELL) if li >= 0 and li < n else 0.0
				var lj: int = oz + i
				wz[i] = TerrainKit.weight_1d(float(k.y) * r, float(k.y + 1) * r, band, float(gj0 + i) * CELL) if lj >= 0 and lj < n else 0.0
			var hh: PackedFloat32Array = wv["h"]
			var ff: Array = wv["f"]
			for j: int in w3:
				if wz[j] <= 0.0:
					continue
				var row: int = (oz + j) * n + ox
				for i: int in w3:
					var wt: float = wx[i] * wz[j]
					if wt <= 0.0:
						continue
					sw[j * w3 + i] += wt
					sh[j * w3 + i] += wt * hh[row + i]
				if j >= 1 and j <= side:
					for q: int in 6:
						var fq: PackedFloat32Array = ff[q]
						var acc: PackedFloat64Array = sf[q]
						for i: int in range(1, side + 1):
							var wt2: float = wx[i] * wz[j]
							if wt2 > 0.0:
								acc[(j - 1) * side + (i - 1)] += wt2 * fq[row + i]
						sf[q] = acc
	var own: Dictionary = wins[c]
	var no: int = own["n"]
	var h: PackedFloat32Array = PackedFloat32Array()
	h.resize(w3 * w3)
	var f: Array[PackedFloat32Array] = []
	for q: int in 6:
		var a2: PackedFloat32Array = PackedFloat32Array()
		a2.resize(side * side)
		f.append(a2)
	for j: int in w3:
		for i: int in w3:
			var k2: int = j * w3 + i
			var inner: bool = i >= 1 and j >= 1 and i <= side and j <= side
			if sw[k2] > 0.0:
				h[k2] = sh[k2] / sw[k2]
				if inner:
					for q: int in 6:
						f[q][(j - 1) * side + (i - 1)] = sf[q][(j - 1) * side + (i - 1)] / sw[k2]
			else:
				# outside every baked window's weight (block edge): the own window
				var idx: int = clampi(gj0 + j - int(own["gz0"]), 0, no - 1) * no + clampi(gi0 + i - int(own["gx0"]), 0, no - 1)
				h[k2] = (own["h"] as PackedFloat32Array)[idx]
				if inner:
					for q: int in 6:
						f[q][(j - 1) * side + (i - 1)] = ((own["f"] as Array)[q] as PackedFloat32Array)[idx]
	return {"h": h, "f": f}


## The layout-only WorldGen GroundLayers needs (no village / camps / decor in a bare regional world).
func _layout_gen(cfg: Dictionary, t: Terrain) -> WorldGen:
	var g: WorldGen = WorldGen.new()
	g.world_def = {"halfSize": cfg["halfSize"], "village": {"x": 1.0e7, "z": 1.0e7, "r": 1.0}}
	g.terrain = t
	g.layout = Layout.new()
	g.village_looks = {"ruined": [] as Array[Layout.Inst], "clean": [] as Array[Layout.Inst]}
	return g


## Mean layer weights of the reference world's splat (as bake_splat.gd measures them): the fixed tone-pull coverage.
func _coverage(path: String, nl: int) -> PackedFloat32Array:
	var f: FileAccess = FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var n: int = f.get_32()
	f.get_float()
	f.get_float()
	f.get_32()
	var planes: Array[PackedByteArray] = []
	for p: int in 3:
		planes.append(f.get_buffer(n * n * 4))
	f.close()
	var cov: PackedFloat32Array = PackedFloat32Array()
	cov.resize(nl)
	for k: int in range(0, n * n, 7):
		for li: int in nl:
			cov[li] += float(planes[li / 4][k * 4 + (li % 4)])
	return cov


static func _zeros_f(side: int) -> PackedFloat32Array:
	var a: PackedFloat32Array = PackedFloat32Array()
	a.resize(side * side)
	return a


static func _zeros_b(n: int) -> PackedByteArray:
	var a: PackedByteArray = PackedByteArray()
	a.resize(n)
	return a


## Seam checks: shared edge rows equal; height step and normal / layer change across a cell border vs inside.
func _seams(heights: Dictionary, splats: Dictionary, cells: Array[Vector2i], s: int) -> void:
	var side: int = s + 1
	var edge_bad: int = 0
	var step_border: float = 0.0
	var step_inner: float = 0.0
	var lay_border: float = 0.0
	var lay_inner: float = 0.0
	for c: Vector2i in cells:
		var h: PackedFloat32Array = heights[c]
		var e: Vector2i = c + Vector2i(1, 0)
		if heights.has(e):
			var he: PackedFloat32Array = heights[e]
			for j: int in side:
				if h[j * side + s] != he[j * side]:
					edge_bad += 1
		var n2: Vector2i = c + Vector2i(0, 1)
		if heights.has(n2):
			var hn: PackedFloat32Array = heights[n2]
			for i: int in side:
				if h[s * side + i] != hn[i]:
					edge_bad += 1
		var sp: PackedByteArray = splats[c]
		if not heights.has(e):
			continue
		var he2: PackedFloat32Array = heights[e]
		var spe: PackedByteArray = splats[e]
		for j: int in side:
			# across the east border: samples s - 1 | s (shared) | neighbour 1, vs the same stencil mid-cell
			var d2b: float = absf(he2[j * side + 1] - 2.0 * h[j * side + s] + h[j * side + s - 1])
			var d2m: float = absf(h[j * side + s / 2 + 1] - 2.0 * h[j * side + s / 2] + h[j * side + s / 2 - 1])
			var dlb: float = 0.0
			var dlm: float = 0.0
			for q: int in 4:
				dlb += absf(float(spe[(j * side + 1) * 4 + q]) - float(sp[(j * side + s - 1) * 4 + q]))
				dlm += absf(float(sp[(j * side + s / 2 + 1) * 4 + q]) - float(sp[(j * side + s / 2 - 1) * 4 + q]))
			step_border = maxf(step_border, d2b)
			step_inner = maxf(step_inner, d2m)
			lay_border = maxf(lay_border, dlb)
			lay_inner = maxf(lay_inner, dlm)
	print("REGION seams: shared edge mismatches %d; max height 2nd diff by a border %.4f m vs mid-cell %.4f m; max layer step by a border %.0f vs mid-cell %.0f" % [edge_bad, step_border, step_inner, lay_border, lay_inner])
