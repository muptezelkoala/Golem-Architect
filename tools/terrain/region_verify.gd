extends SceneTree
## Görev 17: read a regional bake (OUTDIR/world.json from region_bake.gd) through the game's own readers — Terrain
## (height + cliff tiles), TerrainBake (splat tiles, CPU lookups), the GPU SplatWindow (CPU mirror), the world's Low
## meta — and probe the block: continuity of height, slope and relief normal across every cell border and corner,
## water / cliff masks, splat weights, at the block's far coordinates.
##   godot --headless --path godot -s ../tools/terrain/region_verify.gd -- OUTDIR/world.json CX0 CZ0 CX1 CZ1

func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var wd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	var cx0: int = int(a[1])
	var cz0: int = int(a[2])
	var cx1: int = int(a[3])
	var cz1: int = int(a[4])
	var r: float = float(wd["regionSize"])
	var t: Terrain = Terrain.new(wd["terrain"])
	var bake: TerrainBake = TerrainBake.load_for(wd)
	var low: Dictionary = TerrainBake.low_data()
	var win: SplatWindow = SplatWindow.create(bake.pack, TilePack.open(str(wd["terrain"]["lowTiles"])), true) if bake != null else null
	var dh_border: float = 0.0
	var dh_inner: float = 0.0
	var dn_border: float = 0.0
	var dn_inner: float = 0.0
	var dw_border: float = 0.0
	var gpu_bad: int = 0
	var probes: int = 0
	# open ground only (no cliff, water, road edge: their own steep faces), mean and p95 of the steps
	var sb: Array[float] = []
	var si: Array[float] = []
	var e: float = 0.05
	# every interior border line of the block, sampled along its length (corners included)
	for cx: int in range(cx0 + 1, cx1 + 1):
		var x: float = float(cx) * r
		var z: float = float(cz0) * r + 0.37
		while z < float(cz1 + 1) * r:
			for side: Array in [[x - e, x + e, true], [x - r * 0.5 - e, x - r * 0.5 + e, false]]:
				var h0: float = t.height_at(side[0], z)
				var h1: float = t.height_at(side[1], z)
				var n0: Vector3 = bake.normal(side[0], z)
				var n1: Vector3 = bake.normal(side[1], z)
				var w0: Color = bake.rgba(0, side[0], z)
				var w1: Color = bake.rgba(0, side[1], z)
				var open: bool = t.cliff_f(x, z) < 0.01 and not t.near_water(x, z, 4.0) and t.road_d(x, z) > t.road_half_w() + 4.0 and t.cliff_f(x - r * 0.5, z) < 0.01 and not t.near_water(x - r * 0.5, z, 4.0) and t.road_d(x - r * 0.5, z) > t.road_half_w() + 4.0
				if open:
					(sb if side[2] else si).append(absf(h1 - h0))
				if side[2]:
					dh_border = maxf(dh_border, absf(h1 - h0))
					dn_border = maxf(dn_border, n0.distance_to(n1))
					dw_border = maxf(dw_border, absf(w1.r - w0.r) + absf(w1.g - w0.g) + absf(w1.b - w0.b) + absf(w1.a - w0.a))
				else:
					dh_inner = maxf(dh_inner, absf(h1 - h0))
					dn_inner = maxf(dn_inner, n0.distance_to(n1))
			probes += 1
			z += 1.73
	for cz: int in range(cz0 + 1, cz1 + 1):
		var z2: float = float(cz) * r
		var x2: float = float(cx0) * r + 0.41
		while x2 < float(cx1 + 1) * r:
			dh_border = maxf(dh_border, absf(t.height_at(x2, z2 + e) - t.height_at(x2, z2 - e)))
			dn_border = maxf(dn_border, bake.normal(x2, z2 - e).distance_to(bake.normal(x2, z2 + e)))
			probes += 1
			x2 += 1.73
	# GPU window (CPU mirror of terrain.gdshader win_read) == CPU lookups, around a 4-cell corner of the block
	if win != null:
		var mid: Vector2 = Vector2(float(cx0 + 1) * r, float(cz0 + 1) * r)
		win.update(mid.x, mid.y, -1)
		for k: int in 400:
			var p: Vector2 = mid + Vector2(fmod(float(k) * 7.31, 120.0) - 60.0, fmod(float(k) * 3.97, 120.0) - 60.0)
			for pl: int in 5:
				var c0: Color = win.sample(pl, p.x, p.y)
				var c1: Color = bake.rgba(pl, p.x, p.y)
				if absf(c0.r - c1.r) + absf(c0.g - c1.g) + absf(c0.b - c1.b) + absf(c0.a - c1.a) > 2.0 / 255.0:
					gpu_bad += 1
	var water: int = 0
	var cliff: int = 0
	var zz: float = float(cz0) * r
	while zz < float(cz1 + 1) * r:
		var xx: float = float(cx0) * r
		while xx < float(cx1 + 1) * r:
			water += 1 if t.is_water(xx, zz) else 0
			cliff += 1 if t.is_cliff(xx, zz) else 0
			xx += 2.0
		zz += 2.0
	sb.sort()
	si.sort()
	var mb: float = 0.0
	var mi: float = 0.0
	for v: float in sb:
		mb += v
	for v: float in si:
		mi += v
	print("REGION verify open ground (%d / %d probes): height step over 0.1 m by a border mean %.4f p95 %.4f max %.4f | mid-cell mean %.4f p95 %.4f max %.4f" % [sb.size(), si.size(),
		mb / maxf(1.0, float(sb.size())), sb[int(sb.size() * 0.95)] if sb.size() > 0 else 0.0, sb[-1] if sb.size() > 0 else 0.0,
		mi / maxf(1.0, float(si.size())), si[int(si.size() * 0.95)] if si.size() > 0 else 0.0, si[-1] if si.size() > 0 else 0.0])
	print("REGION verify: %d border probes; height step across a border %.4f m (mid-cell %.4f); normal change %.4f (mid-cell %.4f); splat weight step %.3f; GPU window mismatches %d; water %d / cliff %d samples (2 m); Low meta %s layers; far corner x %.0f z %.0f h %.3f" % [
		probes, dh_border, dh_inner, dn_border, dn_inner, dw_border, gpu_bad, water, cliff, (low.get("gains", PackedVector3Array()) as PackedVector3Array).size(),
		float(cx1 + 1) * r - 1.0, float(cz1 + 1) * r - 1.0, t.height_at(float(cx1 + 1) * r - 1.0, float(cz1 + 1) * r - 1.0)])
	quit(0)
