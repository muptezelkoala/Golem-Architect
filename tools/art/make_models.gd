extends SceneTree
## World model families (Aşama 23.6), seeded and reproducible, three variants each (V1 / V2 / V3; the user picks
## in data/art/choices.json, docs/art/stage-23.6/README.md):
##   godot --headless --path godot -s "$PWD/tools/art/make_models.gd"
## -> godot/assets/gen/models/<model>_v<N>.scn (MeshInstance3D children; decor models have one child "mesh",
##    bridge: "deck" / "rail" / "post", villager: "body" / "head" / "arm" / "leg") + models_stats.json (triangles).
## Vertex colors are sRGB; vertex alpha < 1 marks fire (model shader warm emission) or, on loot, the rarity glow.
## Families: house (house, house_ruin), bridge, trees (tree_pine, tree_dead, tree_charred, tree_gnarled, tree_heath,
## tree_shrub, tree_tuft, tree_stump), rocks (rock_boulder, rock_slab, rock_shard, ruin_column, ruin_arch,
## ruin_block), props (fence, gate, well, torch), villager, loot (loot_limb).
## Budgets: buildings ≤ 3000 triangles, characters ≤ 5000, decor as low as the read allows (instanced).

const OUT: String = "res://assets/gen/models/"

var A: GDScript
var _stats: Dictionary = {}


func _init() -> void:
	A = load(get_script().resource_path.get_base_dir() + "/artkit.gd")
	var t0: int = Time.get_ticks_msec()
	for vi: int in 3:
		_one("house", vi, _house(vi, false))
		_one("house_ruin", vi, _house(vi, true))
		_parts("bridge", vi, _bridge(vi))
		_one("tree_pine", vi, _pine(vi))
		_one("tree_dead", vi, _dead(vi, false))
		_one("tree_charred", vi, _dead(vi, true))
		_one("tree_gnarled", vi, _gnarled(vi))
		_one("tree_heath", vi, _heath(vi))
		_one("tree_shrub", vi, _shrub(vi))
		_one("tree_tuft", vi, _tuft(vi))
		_one("tree_stump", vi, _stump(vi))
		_one("rock_boulder", vi, _boulder(vi, 11))
		_one("rock_slab", vi, _slab(vi))
		_one("rock_shard", vi, _shard(vi))
		_one("ruin_column", vi, _column(vi))
		_one("ruin_arch", vi, _arch(vi))
		_one("ruin_block", vi, _block(vi))
		_one("fence", vi, _fence(vi))
		_one("gate", vi, _gate(vi))
		_one("well", vi, _well(vi))
		_one("torch", vi, _torch(vi))
		_parts("villager", vi, _villager(vi))
		_one("loot_limb", vi, _loot(vi))
	var f: FileAccess = FileAccess.open(OUT + "models_stats.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(_stats, "  ", true) + "\n")
	f.close()
	print("make_models: %d files, %d ms" % [_stats.size(), Time.get_ticks_msec() - t0])
	quit()


func _k() -> RefCounted:
	return A.new()


func _one(name: String, vi: int, k: RefCounted) -> void:
	_parts(name, vi, {"mesh": k})


func _parts(name: String, vi: int, parts: Dictionary) -> void:
	var meshes: Dictionary = {}
	var tris: int = 0
	for p: String in parts:
		meshes[p] = parts[p].mesh()
		tris += int(parts[p].triangles())
	var key: String = "%s_v%d" % [name, vi + 1]
	A.save_meshes(meshes, OUT + key + ".scn")
	_stats[key] = tris


func _h(i: int, s: int) -> float:
	return A.h2(i, 7, s)


static func _c(hex: String, tone: float = 1.0, alpha: float = 1.0) -> Color:
	var c: Color = Color(hex) * tone
	c.a = alpha
	return c


## Thin double-sided quad strip piece (blade / leaf / cloth): triangle a-b-d both faces.
func _blade(k: RefCounted, a: Vector3, b: Vector3, d: Vector3) -> void:
	var nrm: Vector3 = (b - a).cross(d - a).normalized()
	var mid: Vector3 = (a + b + d) / 3.0
	k.ftri(a, b, d, mid + nrm * 0.05)
	k.ftri(a, b, d, mid - nrm * 0.05)


# --- house ----------------------------------------------------------------------------------------------------
# V1 half-timbered (plaster, dark beams, steep thatch), V2 fieldstone cottage (slate roof, chimney),
# V3 dark gothic planks (very steep shingle roof, deep overhang). Lit windows (fire alpha) when intact.

func _house(vi: int, ruined: bool) -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 300 + vi * 17 + (5 if ruined else 0)
	var w: float = [4.2, 4.0, 3.8][vi]
	var d: float = [3.2, 3.2, 3.0][vi]
	var hw: float = [2.3, 2.1, 2.8][vi]
	var pitch: float = deg_to_rad([48.0, 36.0, 58.0][vi])
	var wall: String = ["#6e6656", "#5e5a54", "#3a332c"][vi]
	var beam: String = ["#3a2c20", "#4a4038", "#241c16"][vi]
	var roof: String = ["#4e4230", "#34363a", "#262424"][vi]
	var stone: String = "#5c5852"
	var base_h: float = 0.4
	k.color = _c(stone)
	k.boxs(Vector3(0, base_h * 0.5, 0), Vector3(w + 0.24, base_h, d + 0.24))
	var top: float = base_h + hw
	if not ruined:
		k.color = _c(wall)
		k.boxs(Vector3(0, base_h + hw * 0.5, 0), Vector3(w, hw, d))
	else:
		# Ruined walls: segmented, jagged tops; one wall mostly collapsed.
		var t: float = 0.26
		for side: int in 4:
			var along_x: bool = side < 2
			var length: float = w if along_x else d
			var segs: int = 6
			for s: int in segs:
				var r: float = _h(s + side * 11, sd)
				var keep: float = 0.35 + 0.65 * r if side != 1 else 0.12 + 0.3 * r
				var hh: float = hw * keep
				var u: float = -length * 0.5 + length * (float(s) + 0.5) / float(segs)
				var cpos: Vector3 = Vector3(u, base_h + hh * 0.5, (d * 0.5 - t * 0.5) * (1.0 if side == 0 else -1.0)) if along_x else Vector3((w * 0.5 - t * 0.5) * (1.0 if side == 2 else -1.0), base_h + hh * 0.5, u)
				k.color = _c(wall, 0.85 + 0.25 * r)
				k.boxs(cpos, Vector3(length / float(segs) + 0.02, hh, t) if along_x else Vector3(t, hh, length / float(segs) + 0.02))
		# Rubble on the floor and outside the collapsed wall.
		for i: int in 7:
			var rx: float = (_h(i, sd + 3) - 0.5) * w * 1.1
			var rz: float = (_h(i, sd + 4) - 0.3) * d * 0.9
			k.color = _c(wall if i % 2 == 0 else stone, 0.8 + 0.3 * _h(i, sd + 6))
			k.rock(Vector3(rx, 0.15, rz), Vector3(0.5, 0.3, 0.45) * (0.7 + _h(i, sd + 5) * 0.8), 2, sd + i, 0.25, 0.3)
	# Timber frame (V1) / quoins (V2) / plank strips (V3).
	var proud: float = 0.04
	if vi == 0:
		k.color = _c(beam)
		for cx: float in [-1.0, 1.0]:
			for cz: float in [-1.0, 1.0]:
				var ph: float = hw if not ruined else hw * (0.4 + 0.5 * _h(int(cx + 2.0 + cz * 3.0), sd))
				k.boxs(Vector3(cx * (w * 0.5 + proud * 0.5 - 0.08), base_h + ph * 0.5, cz * (d * 0.5 + proud * 0.5 - 0.08)), Vector3(0.18, ph, 0.18))
		if not ruined:
			for cz: float in [-1.0, 1.0]:
				k.boxs(Vector3(0, base_h + hw * 0.52, cz * (d * 0.5 + proud * 0.5)), Vector3(w, 0.14, 0.06))
				k.boxs(Vector3(0, top - 0.07, cz * (d * 0.5 + proud * 0.5)), Vector3(w + 0.1, 0.14, 0.06))
				for s: float in [-1.0, 1.0]:
					var a0: Vector3 = Vector3(s * w * 0.42, base_h + 0.1, cz * (d * 0.5 + proud))
					var a1: Vector3 = Vector3(s * w * 0.18, base_h + hw * 0.5, cz * (d * 0.5 + proud))
					var mid: Vector3 = (a0 + a1) * 0.5
					var dir: Vector3 = a1 - a0
					k.box(mid, Basis(dir, Vector3(0, 0, 1).cross(dir).normalized() * 0.12, Vector3(0, 0, 0.05)))
	elif vi == 1:
		for cx: float in [-1.0, 1.0]:
			for cz: float in [-1.0, 1.0]:
				var nq: int = 5 if not ruined else 2 + int(_h(int(cx * 3.0 + cz), sd) * 3.0)
				for q: int in nq:
					k.color = _c(stone, 0.8 + 0.35 * _h(q + int(cx * 7.0 + cz * 13.0), sd + 8))
					var big: bool = q % 2 == 0
					k.boxs(Vector3(cx * (w * 0.5 - (0.2 if big else 0.12) + proud), base_h + 0.22 + float(q) * hw / 5.0, cz * (d * 0.5 - (0.12 if big else 0.2) + proud)), Vector3(0.42 if big else 0.26, hw / 5.0 - 0.03, 0.26 if big else 0.42))
	else:
		k.color = _c(beam)
		for side: float in [-1.0, 1.0]:
			for s: int in 9:
				var x: float = -w * 0.5 + w * (float(s) + 0.5) / 9.0
				var ph: float = hw if not ruined else hw * (0.3 + 0.6 * _h(s + int(side * 5.0), sd + 9))
				k.color = _c(beam, 0.8 + 0.4 * _h(s, sd + 10))
				k.boxs(Vector3(x, base_h + ph * 0.5, side * (d * 0.5 + 0.03)), Vector3(w / 9.0 - 0.04, ph, 0.05))
	# Door and windows (front +z, sides).
	k.color = _c("#1c1612")
	k.boxs(Vector3(-w * 0.18, base_h + 0.85, d * 0.5 + 0.03), Vector3(0.8, 1.7, 0.06))
	var win: Color = _c("#ffb468", 1.0, 0.35) if not ruined else _c("#121010")
	for wx: float in [w * 0.22]:
		k.color = win
		k.boxs(Vector3(wx, base_h + hw * 0.6, d * 0.5 + 0.035), Vector3(0.55, 0.6, 0.05))
		k.color = _c(beam)
		k.boxs(Vector3(wx, base_h + hw * 0.6, d * 0.5 + 0.06), Vector3(0.06, 0.62, 0.03))
	for sx: float in [-1.0, 1.0]:
		k.color = win
		k.boxs(Vector3(sx * (w * 0.5 + 0.035), base_h + hw * 0.6, 0), Vector3(0.05, 0.55, 0.5))
	# Roof.
	var oh: float = [0.35, 0.25, 0.5][vi]
	var half: float = w * 0.5 + oh
	var ridge: float = top + w * 0.5 * tan(pitch)
	var slope_len: float = half / cos(pitch)
	var rlen: float = d + oh * 2.0
	if not ruined:
		for s: float in [-1.0, 1.0]:
			var dir: Vector3 = Vector3(s * cos(pitch), -sin(pitch), 0)
			var nrm: Vector3 = Vector3(s * sin(pitch), cos(pitch), 0)
			k.color = _c(roof)
			k.box(Vector3(0, ridge, 0) + dir * slope_len * 0.5 + nrm * 0.08, Basis(dir * slope_len, nrm * 0.16, Vector3(0, 0, rlen)))
			# Courses: two darker bands along the slope (thatch layers / slate rows).
			for band: int in 2:
				k.color = _c(roof, 0.75)
				var f: float = 0.35 + 0.35 * float(band)
				k.box(Vector3(0, ridge, 0) + dir * slope_len * f + nrm * 0.17, Basis(dir * 0.08, nrm * 0.03, Vector3(0, 0, rlen)))
		k.color = _c(beam)
		k.boxs(Vector3(0, ridge + 0.1, 0), Vector3(0.18, 0.16, rlen + 0.1))
		k.color = _c(wall, 0.9)
		for gz: float in [-1.0, 1.0]:
			var z: float = gz * d * 0.5
			k.ftri(Vector3(-w * 0.5, top, z), Vector3(w * 0.5, top, z), Vector3(0, ridge, z), Vector3(0, top, 0))
		if vi == 1:
			k.color = _c(stone, 0.9)
			k.boxs(Vector3(w * 0.25, ridge - 0.1, -d * 0.2), Vector3(0.5, 1.6, 0.5))
			k.color = _c("#1a1716")
			k.boxs(Vector3(w * 0.25, ridge + 0.72, -d * 0.2), Vector3(0.34, 0.06, 0.34))
	else:
		# Broken roof: ridge beam (tilted), a few rafters on one side, one fallen slab.
		k.color = _c(beam)
		k.box(Vector3(0, ridge - 0.4, 0), Basis(Vector3(0.16, 0, 0), Vector3(0, 0.16, 0), Vector3(0, -0.5, rlen * 0.8)))
		for r: int in 4:
			var z: float = -d * 0.4 + float(r) * d * 0.27
			var dir2: Vector3 = Vector3(-cos(pitch), -sin(pitch), 0)
			var l: float = slope_len * (0.5 + 0.5 * _h(r, sd + 12))
			k.box(Vector3(0, ridge - 0.4, z) + dir2 * l * 0.5, Basis(dir2 * l, Vector3(0, 0.12, 0), Vector3(0, 0, 0.12)))
		k.color = _c(roof, 0.8)
		k.box(Vector3(w * 0.3, base_h + 0.5, d * 0.1), Basis(Vector3(1.6, 0.5, 0), Vector3(0, 0.14, 0), Vector3(0, 0.3, 1.8)))
	return k


# --- bridge kit ---------------------------------------------------------------------------------------------
# Parts in a 1 m frame (world_view tiles and scales them): deck (x -0.5..0.5 width, z -0.5..0.5 length, top y = 0),
# rail (1 m along z, centred at the side, y 0..1), post (at the side). V1 rough planks + rope, V2 stone blocks +
# low parapet, V3 heavy black timber with iron bands and spiked posts.

func _bridge(vi: int) -> Dictionary:
	var deck: RefCounted = _k()
	var rail: RefCounted = _k()
	var post: RefCounted = _k()
	var sd: int = 400 + vi
	if vi == 0:
		for p: int in 2:
			deck.color = _c("#5a4a38", 0.85 + 0.3 * _h(p, sd))
			deck.box(Vector3((_h(p, sd + 1) - 0.5) * 0.04, -0.04, -0.25 + float(p) * 0.5), Basis(Vector3(1.0, 0, 0), Vector3(0, 0.08, 0), Vector3(0, 0, 0.44)).rotated(Vector3.UP, (_h(p, sd + 2) - 0.5) * 0.08))
		deck.color = _c("#3a2e22")
		for s: float in [-0.35, 0.35]:
			deck.boxs(Vector3(s, -0.14, 0), Vector3(0.12, 0.12, 1.0))
		rail.color = _c("#7a6a52")
		rail.sweep([Vector3(0, 0.75, -0.5), Vector3(0, 0.68, 0.0), Vector3(0, 0.75, 0.5)], [0.025, 0.025, 0.025], 4)
		rail.sweep([Vector3(0, 0.4, -0.5), Vector3(0, 0.35, 0.0), Vector3(0, 0.4, 0.5)], [0.02, 0.02, 0.02], 4)
		post.color = _c("#3e3024")
		post.cone(Vector3(0, -0.3, 0), Vector3(0, 0.85, 0), 0.07, 0.055, 5)
	elif vi == 1:
		for p: int in 3:
			deck.color = _c("#6a665e", 0.8 + 0.3 * _h(p, sd))
			deck.boxs(Vector3(0, -0.12, -0.333 + float(p) * 0.333), Vector3(1.0, 0.24, 0.32))
		deck.color = _c("#4e4b46")
		deck.boxs(Vector3(0, -0.45, 0), Vector3(0.8, 0.4, 1.0))
		rail.color = _c("#5e5a54")
		rail.boxs(Vector3(0, 0.25, 0), Vector3(0.22, 0.5, 1.0))
		rail.color = _c("#77736b")
		rail.boxs(Vector3(0, 0.53, 0), Vector3(0.28, 0.07, 1.0))
		post.color = _c("#55524c")
		post.boxs(Vector3(0, 0.35, 0), Vector3(0.36, 0.72, 0.36))
		post.color = _c("#6e6a62")
		post.boxs(Vector3(0, 0.76, 0), Vector3(0.42, 0.1, 0.42))
	else:
		for p: int in 2:
			deck.color = _c("#2a221c", 0.85 + 0.3 * _h(p, sd))
			deck.boxs(Vector3(0, -0.06, -0.25 + float(p) * 0.5), Vector3(1.0, 0.12, 0.46))
		deck.color = _c("#4a4a4e")
		deck.boxs(Vector3(0, -0.005, 0), Vector3(1.02, 0.02, 0.06))
		deck.color = _c("#1e1814")
		deck.boxs(Vector3(0, -0.22, 0), Vector3(0.9, 0.2, 0.2))
		rail.color = _c("#2a221c")
		rail.boxs(Vector3(0, 0.8, 0), Vector3(0.12, 0.12, 1.0))
		rail.color = _c("#4a4a4e")
		rail.boxs(Vector3(0, 0.8, 0.25), Vector3(0.14, 0.14, 0.04))
		post.color = _c("#221a14")
		post.boxs(Vector3(0, 0.35, 0), Vector3(0.16, 1.0, 0.16))
		post.color = _c("#5a5a60")
		post.cone(Vector3(0, 0.85, 0), Vector3(0, 1.15, 0), 0.06, 0.005, 4)
	return {"deck": deck, "rail": rail, "post": post}


# --- trees --------------------------------------------------------------------------------------------------
# V1 dense / full, V2 sparse / crooked, V3 tall / thin. Base on y = 0, trunk at x = z = 0.

func _pine(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 500 + vi
	var h: float = [6.0, 5.4, 7.6][vi]
	k.color = _c("#2e241c")
	k.cone(Vector3(0, -0.2, 0), Vector3(0, h * 0.97, 0), [0.2, 0.18, 0.14][vi], 0.03, 6)
	var tiers: int = [7, 6, 8][vi]
	for i: int in tiers:
		var t: float = float(i) / float(tiers)
		if vi == 1 and i < 2:
			# Dead lower whorls: bare twigs.
			k.color = _c("#3a3026")
			for b: int in 5:
				var a: float = TAU * float(b) / 5.0 + _h(i * 7 + b, sd)
				var y: float = h * (0.2 + 0.1 * float(i))
				k.sweep([Vector3(0, y, 0), Vector3(cos(a) * 0.9, y - 0.15, sin(a) * 0.9)], [0.035, 0.008], 3)
			continue
		var y0: float = h * (0.18 + 0.74 * t)
		var r: float = (1.0 - t * 0.82) * [1.35, 1.15, 0.85][vi]
		var hc: float = h * [0.26, 0.22, 0.2][vi]
		var jx: float = (_h(i, sd + 1) - 0.5) * 0.12
		var jz: float = (_h(i, sd + 2) - 0.5) * 0.12
		k.color = _c(["#25301f", "#2b3122", "#1f2a1f"][vi], 0.8 + 0.4 * _h(i, sd + 3))
		var droop: float = [0.12, 0.05, 0.25][vi]
		k.sweep([Vector3(jx, y0 - droop, jz), Vector3(jx * 0.6, y0 + hc * 0.35, jz * 0.6), Vector3(0, y0 + hc, 0)], [r, r * 0.55, 0.01], 7, false, true)
	return k


func _dead(vi: int, charred: bool) -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = (620 if charred else 600) + vi
	var h: float = ([4.6, 4.0, 5.2][vi]) * (0.8 if charred else 1.0)
	var bark: String = "#141212" if charred else "#4a4038"
	var trunks: int = 2 if vi == 1 else 1
	for t: int in trunks:
		var lean: Vector3 = Vector3((_h(t, sd) - 0.5) * 0.8 + (0.35 if trunks == 2 and t == 0 else -0.35 if trunks == 2 else 0.0), 0, (_h(t, sd + 1) - 0.5) * 0.6)
		var path: Array = []
		var radii: Array = []
		var segs: int = 5
		var base_r: float = [0.26, 0.2, 0.16][vi] * (1.25 if charred else 1.0)
		var top_h: float = h * (0.65 if charred and vi != 2 else 1.0)
		for s: int in segs + 1:
			var f: float = float(s) / float(segs)
			var wob: Vector3 = Vector3((_h(s + t * 9, sd + 2) - 0.5) * 0.35, 0, (_h(s + t * 9, sd + 3) - 0.5) * 0.35) * f
			path.append(Vector3(0, f * top_h, 0) + lean * f * f + wob)
			radii.append(lerpf(base_r, base_r * (0.45 if charred else 0.12), f))
		k.color = _c(bark, 0.9 + 0.2 * _h(t, sd + 4))
		k.sweep(path, radii, 6, false, true)
		# Root flare.
		for r: int in 4:
			var a: float = TAU * float(r) / 4.0 + _h(r, sd + 5)
			k.sweep([Vector3(0, 0.25, 0), Vector3(cos(a) * base_r * 2.6, -0.05, sin(a) * base_r * 2.6)], [base_r * 0.6, 0.02], 4)
		# Branches.
		var nb: int = [4, 3, 7][vi] - (1 if charred else 0)
		for bi: int in nb:
			var f2: float = 0.45 + 0.5 * float(bi) / float(nb)
			var si: int = mini(segs, int(f2 * float(segs)))
			var p0: Vector3 = path[si]
			var a2: float = TAU * _h(bi + t * 13, sd + 6)
			var l: float = h * (0.35 - 0.12 * f2) * ([1.0, 0.9, 0.7][vi]) * (0.55 if charred else 1.0)
			var p1: Vector3 = p0 + Vector3(cos(a2) * l * 0.6, l * 0.45, sin(a2) * l * 0.6)
			var p2: Vector3 = p1 + Vector3(cos(a2 + 0.6) * l * 0.4, l * (0.4 if vi != 0 else 0.15), sin(a2 + 0.6) * l * 0.4)
			k.color = _c(bark, 0.95)
			if charred:
				k.sweep([p0, p1], [base_r * 0.4, base_r * 0.25], 4, false, true)
			else:
				k.sweep([p0, p1, p2], [base_r * 0.38, base_r * 0.2, 0.01], 4)
				if vi == 2:
					k.sweep([p1, p1 + Vector3(-sin(a2) * l * 0.3, l * 0.35, cos(a2) * l * 0.3)], [base_r * 0.15, 0.008], 3)
	if charred:
		# Ember cracks: thin glowing slivers on the trunk (fire alpha -> warm emission, S2 only accent).
		for e: int in [5, 3, 7][vi]:
			var y: float = h * 0.6 * _h(e, sd + 7) + 0.2
			var a3: float = TAU * _h(e, sd + 8)
			var rr: float = [0.26, 0.2, 0.16][vi] * 1.25 * (1.0 - y / h * 0.5) + 0.005
			k.color = _c("#ff6a24", 1.0, 0.25)
			k.box(Vector3(cos(a3) * rr, y, sin(a3) * rr), Basis(Vector3(0.03, 0, 0), Vector3(0, 0.18 + 0.2 * _h(e, sd + 9), 0), Vector3(0, 0, 0.03)).rotated(Vector3.UP, a3))
	return k


func _gnarled(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 640 + vi
	var h: float = [4.2, 3.8, 4.6][vi]
	var lean: Vector3 = Vector3([0.2, 1.1, 0.4][vi], 0, 0.1)
	var path: Array = []
	var radii: Array = []
	for s: int in 6:
		var f: float = float(s) / 5.0
		path.append(Vector3(sin(f * 2.4 + float(vi)) * 0.25, f * h * 0.7, cos(f * 1.9) * 0.2) + lean * f * f)
		radii.append(lerpf(0.32, 0.12, f))
	k.color = _c("#3c3630")
	k.sweep(path, radii, 6, false, true)
	var top: Vector3 = path[5]
	var clumps: int = [6, 4, 2][vi]
	for c: int in clumps + 3:
		var a: float = TAU * float(c) / float(clumps + 3) + _h(c, sd)
		var l: float = 1.2 + 0.8 * _h(c, sd + 1)
		var tip: Vector3 = top + Vector3(cos(a) * l, 0.3 + 0.6 * _h(c, sd + 2), sin(a) * l)
		k.color = _c("#36302a")
		k.sweep([top, (top + tip) * 0.5 + Vector3(0, 0.25, 0), tip], [0.11, 0.07, 0.02], 4)
		if c < clumps:
			k.color = _c(["#3e4232", "#454433", "#3a3a30"][vi], 0.85 + 0.3 * _h(c, sd + 3))
			k.ball(tip + Vector3(0, 0.2, 0), Vector3(0.9, 0.55, 0.85) * (0.8 + 0.4 * _h(c, sd + 4)), 7, 4)
	return k


func _heath(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 660 + vi
	var n: int = [6, 4, 8][vi]
	for i: int in n:
		var a: float = TAU * float(i) / float(n) + _h(i, sd)
		var r: float = 0.25 + 0.3 * _h(i, sd + 1)
		var p: Vector3 = Vector3(cos(a) * r, 0, sin(a) * r)
		var hh: float = [0.45, 0.35, 0.6][vi] * (0.7 + 0.6 * _h(i, sd + 2))
		k.color = _c(["#4a3a40", "#5a4a3a", "#3e3440"][vi], 0.8 + 0.4 * _h(i, sd + 3))
		k.cone(p - Vector3(0, 0.05, 0), p + Vector3(0, hh, 0), 0.22, 0.04, 5)
	return k


func _shrub(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 680 + vi
	var n: int = [5, 3, 6][vi]
	for i: int in n:
		var a: float = TAU * float(i) / float(n) + _h(i, sd)
		var r: float = 0.35 * _h(i, sd + 1)
		k.color = _c(["#2c3424", "#3a3428", "#262c22"][vi], 0.8 + 0.4 * _h(i, sd + 2))
		k.ball(Vector3(cos(a) * r, 0.35, sin(a) * r), Vector3(0.5, 0.42, 0.5) * (0.7 + 0.5 * _h(i, sd + 3)), 6, 4)
	if vi == 1:
		k.color = _c("#2e261e")
		for t: int in 5:
			var a2: float = TAU * float(t) / 5.0
			k.sweep([Vector3(0, 0.1, 0), Vector3(cos(a2) * 0.7, 0.8, sin(a2) * 0.7)], [0.03, 0.005], 3)
	return k


func _tuft(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 700 + vi
	var n: int = [7, 5, 9][vi]
	for i: int in n:
		var a: float = TAU * float(i) / float(n) + _h(i, sd)
		var lean: float = 0.12 + 0.2 * _h(i, sd + 1)
		var hh: float = [0.55, 0.4, 0.7][vi] * (0.7 + 0.5 * _h(i, sd + 2))
		var side: Vector3 = Vector3(-sin(a), 0, cos(a)) * 0.05
		k.color = _c(["#4a5236", "#6a6040", "#5a5a44"][vi], 0.8 + 0.4 * _h(i, sd + 3))
		_blade(k, side, -side, Vector3(cos(a) * lean, hh, sin(a) * lean))
	return k


func _stump(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 720 + vi
	var r: float = [0.35, 0.3, 0.4][vi]
	k.color = _c(["#3e342a", "#141212", "#4a4238"][vi])
	k.sweep([Vector3(0, -0.1, 0), Vector3(0, 0.35, 0), Vector3(0.03, [0.5, 0.45, 0.65][vi], 0)], [r * 1.2, r, r * 0.9], 7, false, true)
	k.color = _c("#7a6a52" if vi != 1 else "#262220")
	k.ball(Vector3(0.03, [0.5, 0.45, 0.65][vi], 0), Vector3(r * 0.85, 0.03, r * 0.85), 7, 2)
	for i: int in 4:
		var a: float = TAU * float(i) / 4.0 + _h(i, sd)
		k.color = _c(["#3e342a", "#141212", "#4a4238"][vi], 0.9)
		k.sweep([Vector3(0, 0.2, 0), Vector3(cos(a) * r * 2.2, -0.05, sin(a) * r * 2.2)], [r * 0.45, 0.03], 4)
	return k


# --- rocks and ruins ----------------------------------------------------------------------------------------
# V1 weathered / rounded, V2 sharp / angular, V3 stratified with moss tops.

func _rock_params(vi: int) -> Array:
	return [[0.62, 0.12, 3], [0.12, 0.26, 2], [0.4, 0.16, 3]][vi]


func _boulder(vi: int, sd: int) -> RefCounted:
	var k: RefCounted = _k()
	var p: Array = _rock_params(vi)
	if vi == 2:
		for l: int in 3:
			k.color = _c("#5c5a56", 0.85 + 0.12 * float(l))
			k.rock(Vector3(0.05 * float(l), 0.25 + float(l) * 0.42, 0), Vector3(1.6 - float(l) * 0.35, 0.48, 1.3 - float(l) * 0.25), 3, sd + l, 0.14, 0.3, 0.3)
		k.color = _c("#3c4632")
		k.rock(Vector3(0.1, 1.2, 0), Vector3(0.8, 0.12, 0.7), 2, sd + 9, 0.2, 0.5)
	else:
		k.color = _c("#615e58")
		k.rock(Vector3(0, 0.55, 0), Vector3(1.6, 1.15, 1.35), int(p[2]), sd, float(p[1]), float(p[0]))
	return k


func _slab(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var p: Array = _rock_params(vi)
	k.color = _c("#5a5752")
	k.rock(Vector3(0, 0.15, 0), Vector3(1.8, 0.32, 1.3), int(p[2]), 811 + vi, float(p[1]), float(p[0]), 0.35)
	if vi == 2:
		k.color = _c("#3c4632")
		k.rock(Vector3(-0.2, 0.3, 0.1), Vector3(0.9, 0.06, 0.7), 2, 819, 0.15, 0.5)
	return k


func _shard(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var n: int = [2, 3, 2][vi]
	for i: int in n:
		var hh: float = [0.7, 1.1, 0.6][vi] * (0.6 + 0.6 * _h(i, 830 + vi))
		k.color = _c("#5e5b55", 0.85 + 0.3 * _h(i, 831))
		var a: float = TAU * float(i) / float(n)
		k.rock(Vector3(cos(a) * 0.3, hh * 0.45, sin(a) * 0.3), Vector3(0.45, hh, 0.4), 2, 832 + i + vi * 5, float(_rock_params(vi)[1]) * 1.2, float(_rock_params(vi)[0]) * 0.6)
	return k


func _column(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var stone: String = ["#6a6862", "#5e5c58", "#64625a"][vi]
	k.color = _c(stone, 0.85)
	k.boxs(Vector3(0, 0.2, 0), Vector3(1.1, 0.4, 1.1))
	k.boxs(Vector3(0, 0.48, 0), Vector3(0.9, 0.16, 0.9))
	var hh: float = [2.6, 3.2, 2.0][vi]
	k.color = _c(stone)
	if vi == 1:
		# Gothic clustered pier: four shafts around a square core.
		k.boxs(Vector3(0, 0.56 + hh * 0.5, 0), Vector3(0.45, hh, 0.45))
		for a: int in 4:
			var d: Vector3 = Vector3(cos(TAU * float(a) / 4.0), 0, sin(TAU * float(a) / 4.0)) * 0.26
			k.sweep([d + Vector3(0, 0.56, 0), d + Vector3(0, 0.56 + hh * (0.8 + 0.2 * _h(a, 840)), 0)], [0.14, 0.14], 6)
	else:
		var path: Array = []
		var radii: Array = []
		for s: int in 4:
			path.append(Vector3(0, 0.56 + hh * float(s) / 3.0, 0))
			radii.append(0.36 - 0.03 * float(s))
		k.sweep(path, radii, 10, false, false)
	# Broken top: jagged rock cap.
	k.color = _c(stone, 0.95)
	k.rock(Vector3(0, 0.56 + hh, 0), Vector3(0.75, 0.35, 0.75), 2, 841 + vi, 0.3, 0.2)
	# Fallen drum / rubble.
	k.rock(Vector3(0.9, 0.2, 0.4), Vector3(0.6, 0.4, 0.5), 2, 845 + vi, 0.25, 0.4)
	if vi == 2:
		k.color = _c("#3a4430")
		k.rock(Vector3(0, 0.56 + hh + 0.12, 0), Vector3(0.6, 0.08, 0.6), 2, 848, 0.2, 0.5)
	return k


func _arch(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var stone: String = ["#6a6862", "#5e5c58", "#64625a"][vi]
	var span: float = 2.6
	var ph: float = [2.4, 2.8, 2.2][vi]
	for s: float in [-1.0, 1.0]:
		var keep: float = 1.0 if s < 0.0 else [0.75, 1.0, 0.5][vi]
		k.color = _c(stone, 0.9)
		k.boxs(Vector3(s * span * 0.5, ph * keep * 0.5, 0), Vector3(0.6, ph * keep, 0.7))
	# Voussoirs along a pointed (gothic) or round arch; broken at a variant-dependent point.
	var n: int = 9
	var stop: int = [9, 6, 5][vi]
	for i: int in stop:
		var t0: float = float(i) / float(n)
		var t1: float = float(i + 1) / float(n)
		var p0: Vector3 = _arch_pt(t0, span, ph, vi)
		var p1: Vector3 = _arch_pt(t1, span, ph, vi)
		var mid: Vector3 = (p0 + p1) * 0.5
		var dir: Vector3 = p1 - p0
		var out: Vector3 = Vector3(0, 0, 1).cross(dir).normalized()
		k.color = _c(stone, 0.85 + 0.25 * _h(i, 850 + vi))
		k.box(mid + out * -0.0, Basis(dir * 1.04, out * 0.42, Vector3(0, 0, 0.62)))
	k.color = _c(stone, 0.8)
	k.rock(Vector3(0.6, 0.2, 0.6), Vector3(0.7, 0.4, 0.5), 2, 857 + vi, 0.25, 0.3)
	return k


func _arch_pt(t: float, span: float, ph: float, vi: int) -> Vector3:
	var a: float = PI * (1.0 - t)
	var x: float = cos(a) * span * 0.5
	var y: float = sin(a) * span * 0.5
	if vi != 0:
		# Pointed: raise the crown.
		y *= 1.0 + 0.55 * (1.0 - absf(cos(a)))
	return Vector3(x, ph + y, 0)


func _block(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var stone: String = ["#6a6862", "#5e5c58", "#64625a"][vi]
	k.color = _c(stone)
	k.rock(Vector3(0, 0.3, 0), Vector3(1.2, 0.6, 0.8), 2, 860 + vi, [0.08, 0.15, 0.1][vi], 0.1)
	k.color = _c(stone, 0.85)
	k.rock(Vector3(0.5, 0.75, 0.1), Vector3(0.6, 0.35, 0.5), 2, 864 + vi, 0.15, 0.15)
	if vi == 2:
		k.color = _c("#3a4430")
		k.rock(Vector3(0, 0.62, 0), Vector3(0.8, 0.06, 0.55), 2, 868, 0.2, 0.5)
	return k


# --- props --------------------------------------------------------------------------------------------------
# V1 rough wood and rope, V2 stone and iron, V3 bone-lord style (black wood, bones, skulls).

func _fence(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 900 + vi
	if vi == 0:
		for x: float in [-1.0, 1.0]:
			k.color = _c("#4a3c2e")
			k.cone(Vector3(x, -0.1, 0), Vector3(x, 1.05, 0), 0.07, 0.06, 5)
		for y: float in [0.45, 0.85]:
			k.color = _c("#5a4a38", 0.9 + 0.2 * _h(int(y * 10.0), sd))
			k.sweep([Vector3(-1.1, y, 0), Vector3(0, y - 0.05, 0.02), Vector3(1.1, y + 0.03, 0)], [0.045, 0.05, 0.045], 4)
	elif vi == 1:
		for i: int in 6:
			k.color = _c("#5e5b55", 0.8 + 0.35 * _h(i, sd))
			k.rock(Vector3(-0.95 + float(i) * 0.38, 0.25, 0), Vector3(0.42, 0.5, 0.45), 2, sd + i, 0.18, 0.4)
		for i: int in 5:
			k.color = _c("#6a6760", 0.8 + 0.35 * _h(i, sd + 7))
			k.rock(Vector3(-0.76 + float(i) * 0.38, 0.62, 0), Vector3(0.38, 0.3, 0.4), 2, sd + i + 10, 0.18, 0.4)
	else:
		for i: int in 7:
			var x: float = -1.0 + float(i) / 3.0
			var hh: float = 1.2 + 0.3 * _h(i, sd)
			k.color = _c("#221c18", 0.9 + 0.3 * _h(i, sd + 1))
			k.cone(Vector3(x, -0.1, 0), Vector3(x + (_h(i, sd + 2) - 0.5) * 0.15, hh, 0), 0.08, 0.005, 5)
		k.color = _c("#2a221c")
		k.boxs(Vector3(0, 0.55, 0.06), Vector3(2.2, 0.1, 0.05))
		k.color = _c("#d8ceb4")
		k.ball(Vector3(0.0, 1.2, 0.03), Vector3(0.12, 0.13, 0.12), 6, 4)
	return k


func _gate(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var wood: String = ["#4a3c2e", "#3a3a3e", "#221c18"][vi]
	for x: float in [-1.4, 1.4]:
		if vi == 1:
			k.color = _c("#5e5b55")
			k.boxs(Vector3(x, 1.1, 0), Vector3(0.5, 2.2, 0.5))
			k.color = _c("#6e6a62")
			k.boxs(Vector3(x, 2.28, 0), Vector3(0.58, 0.16, 0.58))
		else:
			k.color = _c(wood)
			k.boxs(Vector3(x, 1.2, 0), Vector3(0.22, 2.4, 0.22))
	if vi != 1:
		k.color = _c(wood, 0.9)
		k.boxs(Vector3(0, 2.3, 0), Vector3(3.3, 0.2, 0.24))
		if vi == 2:
			k.color = _c("#d8ceb4")
			k.ball(Vector3(0, 2.55, 0.05), Vector3(0.17, 0.19, 0.17), 7, 5)
			k.color = _c("#140c0a")
			for ex: float in [-0.06, 0.06]:
				k.ball(Vector3(ex, 2.57, 0.2), Vector3(0.04, 0.04, 0.03), 4, 3)
	# Two leaves, half open.
	for s: float in [-1.0, 1.0]:
		var hinge: Vector3 = Vector3(s * 1.28, 0, 0)
		var yaw: float = s * 0.5
		var leaf: Basis = Basis(Vector3.UP, yaw)
		for p: int in 4:
			var x: float = -s * (0.15 + float(p) * 0.3)
			k.color = _c(wood, 0.85 + 0.3 * _h(p + int(s * 5.0), 950 + vi))
			if vi == 1:
				k.box(hinge + leaf * Vector3(x, 0.9, 0), leaf * Basis(Vector3(0.05, 0, 0), Vector3(0, 1.6, 0), Vector3(0, 0, 0.05)))
			else:
				k.box(hinge + leaf * Vector3(x, 0.85, 0), leaf * Basis(Vector3(0.27, 0, 0), Vector3(0, 1.6 + (0.2 if vi == 2 else 0.0), 0), Vector3(0, 0, 0.07)))
		k.color = _c("#3a3a3e" if vi != 2 else "#2a221c")
		for y: float in [0.4, 1.3]:
			k.box(hinge + leaf * Vector3(-s * 0.6, y, 0.05), leaf * Basis(Vector3(1.2, 0, 0), Vector3(0, 0.08, 0), Vector3(0, 0, 0.03)))
	return k


func _well(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var ring: Array = []
	var radii: Array = []
	if vi == 1:
		k.color = _c("#5e5b55")
		for s: int in 4:
			var a: float = TAU * float(s) / 4.0
			k.box(Vector3(cos(a) * 0.62, 0.4, sin(a) * 0.62), Basis(Vector3.UP, -a) * Basis(Vector3(0.2, 0, 0), Vector3(0, 0.8, 0), Vector3(0, 0, 1.45)))
	else:
		for i: int in 8:
			var a: float = TAU * float(i) / 8.0
			k.color = _c(["#5e5b55", "", "#3a3633"][vi], 0.8 + 0.35 * _h(i, 960 + vi))
			k.rock(Vector3(cos(a) * 0.62, 0.38, sin(a) * 0.62), Vector3(0.5, 0.76, 0.42), 2, 961 + i + vi * 10, 0.12, 0.35)
	k.color = _c("#0c0b0a")
	k.boxs(Vector3(0, 0.6, 0), Vector3(0.95, 0.02, 0.95))
	var wood: String = ["#4a3c2e", "#3a3a3e", "#221c18"][vi]
	for x: float in [-0.65, 0.65]:
		k.color = _c(wood)
		k.boxs(Vector3(x, 1.2, 0), Vector3(0.12, 1.8, 0.12))
	k.color = _c(wood, 0.9)
	k.sweep([Vector3(-0.75, 1.7, 0), Vector3(0.75, 1.7, 0)], [0.06, 0.06], 5)
	if vi == 0:
		for s: float in [-1.0, 1.0]:
			var dir: Vector3 = Vector3(0, -sin(0.7), s * cos(0.7))
			var nrm: Vector3 = Vector3(0, cos(0.7), s * sin(0.7))
			k.color = _c("#5a4a32")
			k.box(Vector3(0, 2.25, 0) + dir * 0.45, Basis(Vector3(1.7, 0, 0), dir * 0.9, nrm * 0.08))
	elif vi == 1:
		k.color = _c("#3a3a3e")
		k.boxs(Vector3(0.8, 1.7, 0), Vector3(0.05, 0.35, 0.05))
	else:
		k.color = _c("#d8ceb4")
		k.ball(Vector3(0, 1.85, 0), Vector3(0.15, 0.17, 0.15), 6, 4)
	k.color = _c("#3a2e22")
	k.sweep([Vector3(0, 1.66, 0), Vector3(0, 1.1, 0)], [0.012, 0.012], 3)
	k.cone(Vector3(0, 0.95, 0), Vector3(0, 1.15, 0), 0.12, 0.1, 6)
	return k


func _torch(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var top: float = [2.0, 1.3, 2.2][vi]
	if vi == 0:
		k.color = _c("#3e3024")
		k.cone(Vector3(0, -0.1, 0), Vector3(0, top, 0), 0.07, 0.06, 5)
		k.color = _c("#4a3e30")
		k.cone(Vector3(0, top - 0.05, 0), Vector3(0, top + 0.2, 0), 0.1, 0.12, 6)
	elif vi == 1:
		for a: int in 3:
			var d: Vector3 = Vector3(cos(TAU * float(a) / 3.0), 0, sin(TAU * float(a) / 3.0))
			k.color = _c("#2e2e32")
			k.sweep([d * 0.45 + Vector3(0, -0.05, 0), Vector3(0, top - 0.1, 0) + d * 0.08], [0.03, 0.03], 4)
		k.color = _c("#3a3a3e")
		k.sweep([Vector3(0, top - 0.12, 0), Vector3(0, top + 0.12, 0)], [0.18, 0.32], 8, false, true)
	else:
		k.color = _c("#d0c6ac")
		k.cone(Vector3(0, -0.1, 0), Vector3(0, top, 0), 0.06, 0.045, 5)
		k.color = _c("#d8ceb4")
		k.ball(Vector3(0, top + 0.12, 0), Vector3(0.15, 0.17, 0.16), 7, 5)
	# Flame: outer orange, inner yellow (fire alpha).
	var fy: float = top + (0.2 if vi == 0 else 0.12 if vi == 1 else 0.12)
	var fs: float = [1.0, 1.4, 0.6][vi]
	k.color = _c("#ff6a20", 1.0, 0.1)
	k.sweep([Vector3(0, fy, 0), Vector3(0.02, fy + 0.18 * fs, 0), Vector3(0, fy + 0.45 * fs, 0)], [0.12 * fs, 0.1 * fs, 0.005], 6, false, true)
	k.color = _c("#ffd070", 1.0, 0.0)
	k.sweep([Vector3(0, fy - 0.01, 0), Vector3(0, fy + 0.25 * fs, 0)], [0.06 * fs, 0.005], 5, false, true)
	if vi == 2:
		k.color = _c("#ffa040", 1.0, 0.0)
		for ex: float in [-0.055, 0.055]:
			k.ball(Vector3(ex, top + 0.14, 0.14), Vector3(0.035, 0.035, 0.02), 4, 3)
	return k


# --- villager -----------------------------------------------------------------------------------------------
# Parts like the golem (VillagerPose animates them): body (torso + hips, origin at the hip joint, y up),
# head (origin at the neck), arm (pivot at the shoulder, hangs along -y), leg (pivot at the hip, hangs along -y).
# V1 hooded peasant cloak, V2 tunic + apron + straw hat, V3 ragged refugee with a blanket. ~1.7 m.

func _villager(vi: int) -> Dictionary:
	var sd: int = 1000 + vi
	var skin: String = "#b8a088"
	var cloth: String = ["#4a4238", "#5a5040", "#3c3832"][vi]
	var cloth2: String = ["#38322c", "#7a7060", "#4a3a30"][vi]
	var body: RefCounted = _k()
	body.color = _c(cloth)
	body.sweep([Vector3(0, -0.05, 0), Vector3(0, 0.25, 0), Vector3(0, 0.5, 0.0), Vector3(0, 0.62, 0)], [0.19, 0.17, 0.2, 0.12], 8, false, true)
	if vi == 0:
		body.color = _c(cloth2)
		body.sweep([Vector3(0, 0.62, -0.02), Vector3(0, 0.3, -0.06), Vector3(0, -0.35, -0.08)], [0.2, 0.26, 0.3], 8)
	elif vi == 1:
		body.color = _c(cloth2)
		body.box(Vector3(0, 0.05, 0.15), Basis(Vector3(0.28, 0, 0), Vector3(0, 0.5, 0), Vector3(0, 0, 0.03)))
		body.color = _c("#3a2e22")
		body.boxs(Vector3(0, 0.0, 0), Vector3(0.4, 0.06, 0.4))
	else:
		body.color = _c(cloth2)
		body.sweep([Vector3(-0.22, 0.6, 0.02), Vector3(0, 0.5, 0.18), Vector3(0.22, 0.6, 0.02), Vector3(0, 0.55, -0.16)], [0.07, 0.08, 0.07, 0.08], 5, true)
		# Tattered hem.
		for t: int in 6:
			var a: float = TAU * float(t) / 6.0
			body.color = _c(cloth, 0.8 + 0.3 * _h(t, sd))
			_blade(body, Vector3(cos(a) * 0.19, 0.0, sin(a) * 0.19), Vector3(cos(a + 0.6) * 0.19, 0.0, sin(a + 0.6) * 0.19), Vector3(cos(a + 0.3) * 0.21, -0.18 - 0.08 * _h(t, sd + 1), sin(a + 0.3) * 0.21))
	var head: RefCounted = _k()
	head.color = _c(skin)
	head.sweep([Vector3(0, 0, 0), Vector3(0, 0.07, 0)], [0.05, 0.05], 5)
	head.ball(Vector3(0, 0.17, 0.01), Vector3(0.1, 0.12, 0.11), 8, 6)
	head.color = _c("#2a2420")
	for ex: float in [-0.035, 0.035]:
		head.ball(Vector3(ex, 0.18, 0.1), Vector3(0.015, 0.012, 0.01), 4, 3)
	if vi == 0:
		head.color = _c(cloth2)
		head.sweep([Vector3(0, 0.05, -0.03), Vector3(0, 0.2, -0.02), Vector3(0, 0.32, -0.05)], [0.15, 0.14, 0.04], 8)
	elif vi == 1:
		head.color = _c("#9a8a5a")
		head.sweep([Vector3(0, 0.25, 0), Vector3(0, 0.27, 0)], [0.24, 0.22], 10, false, true)
		head.cone(Vector3(0, 0.26, 0), Vector3(0, 0.38, 0), 0.12, 0.06, 8)
	else:
		head.color = _c("#3a3028")
		head.ball(Vector3(0, 0.22, -0.02), Vector3(0.11, 0.08, 0.11), 6, 4)
	var arm: RefCounted = _k()
	arm.color = _c(cloth if vi != 1 else cloth)
	arm.sweep([Vector3(0, 0, 0), Vector3(0, -0.3, 0.01), Vector3(0, -0.52, 0.03)], [0.055, 0.05, 0.045], 6)
	arm.color = _c(skin)
	arm.ball(Vector3(0, -0.58, 0.03), Vector3(0.045, 0.06, 0.045), 5, 4)
	var leg: RefCounted = _k()
	leg.color = _c(["#3a342c", "#4a4236", "#3a3028"][vi])
	leg.sweep([Vector3(0, 0, 0), Vector3(0, -0.42, 0.01), Vector3(0, -0.8, 0)], [0.075, 0.06, 0.05], 6)
	leg.color = _c("#2a221c")
	leg.boxs(Vector3(0, -0.83, 0.04), Vector3(0.1, 0.08, 0.22))
	return {"body": body, "head": head, "arm": arm, "leg": leg}


# --- loot: dropped limb -------------------------------------------------------------------------------------
# A golem limb lying on the ground (pickup); vertex alpha 0 = rarity glow ring / veins (loot shader emission,
# instance custom color = rarity). V1 stone limb with rune band, V2 bone and iron limb, V3 crystal-veined limb.

func _loot(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 1100 + vi
	var stone: String = ["#7a756c", "#d0c6ac", "#5a5860"][vi]
	# Upper and fore segments lying along x, fist / foot at the end.
	if vi == 1:
		k.color = _c(stone)
		k.sweep([Vector3(-0.55, 0.12, 0), Vector3(0.0, 0.1, 0.02), Vector3(0.45, 0.12, 0)], [0.07, 0.05, 0.07], 6, false, true)
		k.ball(Vector3(-0.58, 0.14, 0), Vector3(0.1, 0.1, 0.1), 6, 4)
		k.color = _c("#4a4a50")
		k.sweep([Vector3(-0.2, 0.11, 0), Vector3(0.1, 0.11, 0)], [0.09, 0.09], 6, false, true)
	else:
		k.color = _c(stone)
		k.rock(Vector3(-0.3, 0.16, 0), Vector3(0.55, 0.3, 0.3), 2, sd, 0.16, 0.4)
		k.color = _c(stone, 0.9)
		k.rock(Vector3(0.18, 0.15, 0.02), Vector3(0.45, 0.27, 0.27), 2, sd + 1, 0.16, 0.4)
	k.color = _c(stone, 0.95)
	k.rock(Vector3(0.55, 0.18, 0.0), Vector3(0.32, 0.34, 0.36), 2, sd + 2, 0.18, 0.35)
	# Glow parts (alpha 0): rune band (V1), joint core (V2), crystal shards (V3).
	k.color = _c("#ffffff", 1.0, 0.0)
	if vi == 0:
		k.sweep([Vector3(-0.08, 0.16, 0), Vector3(-0.02, 0.16, 0)], [0.17, 0.17], 8, false, false)
	elif vi == 1:
		k.ball(Vector3(-0.05, 0.12, 0), Vector3(0.05, 0.05, 0.05), 5, 4)
	else:
		for i: int in 3:
			var a: float = TAU * _h(i, sd + 5)
			k.cone(Vector3(-0.3 + 0.3 * float(i), 0.25, 0), Vector3(-0.3 + 0.3 * float(i) + cos(a) * 0.1, 0.48, sin(a) * 0.1), 0.05, 0.005, 4)
	# Ground halo ring (flat, alpha 0).
	var ringk: RefCounted = _k()
	ringk.color = _c("#ffffff", 1.0, 0.0)
	var pts: Array = []
	var rr: Array = []
	for i: int in 16:
		var a2: float = TAU * float(i) / 16.0
		pts.append(Vector3(cos(a2) * 0.85, 0.02, sin(a2) * 0.5))
		rr.append(0.025)
	ringk.sweep(pts, rr, 3, true)
	k.merge(ringk)
	return k
