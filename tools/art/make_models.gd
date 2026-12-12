extends SceneTree
## World model families (Aşama 23.6), seeded and reproducible. Aşama 23.8: ONE model per name (one dark language;
## the builders keep their variant parameter, VARIANT picks the one generated: V1 = weathered / rounded, matches the
## golem V1):
##   godot --headless --path godot -s "$PWD/tools/art/make_models.gd"
## -> godot/assets/gen/models/<model>.scn (MeshInstance3D children; decor models have one child "mesh",
##    bridge: "deck" / "rail" / "post", villager: "body" / "head" / "arm" / "leg") + models_stats.json (triangles).
## Vertex colors are sRGB; vertex alpha < 1 marks fire (model shader warm emission).
## Families: house (house, house_ruin), bridge, trees (tree_gnarled, tree_dead, tree_heath, tree_stump, tree_log),
## rocks (rock_boulder, rock_slab, rock_shard, ruin_column, ruin_arch,
## ruin_block), props (fence, gate, well, post = unlit lantern post, campfire), villager. Decorative torches removed
## (Aşama 23.8: fire light only from camp and village fires). (Ground loot model removed in Aşama 23.7: loot is not shown on the ground.)
## Budgets: buildings ≤ 3000 triangles, characters ≤ 5000, decor as low as the read allows (instanced).

const OUT: String = "res://assets/gen/models/"
## The one generated variant (0 = V1).
const VARIANT: int = 0

var A: GDScript
var _stats: Dictionary = {}


func _init() -> void:
	A = load(get_script().resource_path.get_base_dir() + "/artkit.gd")
	var t0: int = Time.get_ticks_msec()
	var vi: int = VARIANT
	_one("house", vi, _house(vi, false))
	_one("house_ruin", vi, _house(vi, true))
	_parts("bridge", vi, _bridge(vi))
	# Aşama 23.9: the dead / dry tree family is the main tree (three shapes), a few dark conifers.
	_one("tree_dead", vi, _dead(0, false))
	_one("tree_dead_b", vi, _dead(1, false))
	_one("tree_dead_c", vi, _dead(2, false))
	_one("tree_pine", vi, _pine_dark())
	_one("tree_gnarled", vi, _gnarled(vi))
	_one("tree_heath", vi, _heath(vi))
	_one("tree_stump", vi, _stump(vi))
	_one("tree_log", vi, _log(vi))
	_one("rock_boulder", vi, _boulder(vi, 11))
	_one("rock_slab", vi, _slab(vi))
	_one("rock_shard", vi, _shard(vi))
	_one("ruin_column", vi, _column(vi))
	_one("ruin_arch", vi, _arch(vi))
	_one("ruin_block", vi, _block(vi))
	_one("fence", vi, _fence(vi))
	_one("gate", vi, _gate(vi))
	_one("well", vi, _well(vi))
	_one("post", vi, _post(vi))
	_one("campfire", vi, _campfire(vi))
	for look: int in 11:
		_parts("villager_%d" % (look + 1), vi, _villager(look))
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
	var key: String = name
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
				# Bark tone varies per limb (grey-brown, weathered).
				k.color = _c(bark, 0.82 + 0.3 * _h(bi + t * 5, sd + 10))
				k.sweep([p0, p1, p2], [base_r * 0.38, base_r * 0.2, 0.01], 4)
				# Forked twigs (Aşama 23.9): every limb splits at its middle, the outer part splits again.
				k.sweep([p1, p1 + Vector3(-sin(a2) * l * 0.3, l * 0.35, cos(a2) * l * 0.3)], [base_r * 0.15, 0.008], 3)
				var p3: Vector3 = (p1 + p2) * 0.5
				k.sweep([p3, p3 + Vector3(cos(a2 - 0.9) * l * 0.25, l * 0.22, sin(a2 - 0.9) * l * 0.25)], [base_r * 0.09, 0.006], 3)
	if charred:
		# Ember cracks: thin glowing slivers on the trunk (fire alpha -> warm emission, S2 only accent).
		for e: int in [5, 3, 7][vi]:
			var y: float = h * 0.6 * _h(e, sd + 7) + 0.2
			var a3: float = TAU * _h(e, sd + 8)
			var rr: float = [0.26, 0.2, 0.16][vi] * 1.25 * (1.0 - y / h * 0.5) + 0.005
			k.color = _c("#ff6a24", 1.0, 0.25)
			k.box(Vector3(cos(a3) * rr, y, sin(a3) * rr), Basis(Vector3(0.03, 0, 0), Vector3(0, 0.18 + 0.2 * _h(e, sd + 9), 0), Vector3(0, 0, 0.03)).rotated(Vector3.UP, a3))
	return k


## Dark conifer (Aşama 23.9; few, between the dead trees): straight trunk, five drooping needle tiers.
func _pine_dark() -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 700
	k.color = _c("#3a322c")
	k.sweep([Vector3(0, -0.05, 0), Vector3(0, 5.2, 0)], [0.17, 0.04], 6, false, true)
	for t: int in 5:
		var y: float = 1.1 + float(t) * 0.85
		var r: float = 1.45 - float(t) * 0.25
		k.color = _c(["#252b22", "#283024", "#22281f"][t % 3], 0.85 + 0.25 * _h(t, sd))
		k.cone(Vector3(0, y - 0.25, 0), Vector3(0, y + 0.95, 0), r, 0.05, 8)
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


## Fallen trunk (decor logs and the wood gathering node): bent sweep, broken end, a stub branch.
func _log(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 740 + vi
	var path: Array = []
	var radii: Array = []
	for s2: int in 6:
		var f: float = float(s2) / 5.0
		path.append(Vector3((f - 0.5) * 3.2, 0.24 + sin(f * 3.1) * 0.05, sin(f * 2.2 + 0.4) * 0.18))
		radii.append(lerpf(0.3, 0.22, f) * (0.9 + 0.2 * _h(s2, sd)))
	k.color = _c("#3e362e")
	k.sweep(path, radii, 7, false, true)
	k.color = _c("#6a5c48")
	k.ball(path[0] - Vector3(0.02, 0, 0), Vector3(0.03, 0.27, 0.27), 7, 2)
	k.color = _c("#3a322a")
	k.sweep([path[3], path[3] + Vector3(0.3, 0.5, 0.25)], [0.08, 0.02], 4)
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


## Unlit lantern post (village "pole" decor; no flame, Aşama 23.8).
func _post(vi: int) -> RefCounted:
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
	return k


# --- campfire (Aşama 23.7; camps; flames are particles, render/vfx.gd) --------------------------------------
# V1 stone ring + crossed logs, V2 log pile + ash, V3 iron brazier on legs. Glowing embers = fire alpha.

func _campfire(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 900 + vi
	if vi == 0:
		for i: int in 9:
			var a: float = TAU * float(i) / 9.0 + _h(i, sd) * 0.2
			k.color = _c("#5a5752", 0.8 + _h(i, sd + 1) * 0.4)
			k.rock(Vector3(cos(a) * 0.62, 0.08, sin(a) * 0.62), Vector3(0.22, 0.16, 0.2), 2, sd + i, 0.3)
	if vi <= 1:
		for i: int in (4 if vi == 0 else 6):
			var a2: float = TAU * float(i) / float(4 if vi == 0 else 6) + 0.3
			var d: Vector3 = Vector3(cos(a2), 0, sin(a2))
			k.color = _c("#3a2c20", 0.9 + _h(i, sd + 2) * 0.2)
			k.sweep([d * 0.5 + Vector3(0, 0.06, 0), Vector3(0, 0.32, 0) - d * 0.05], [0.07, 0.05], 5, false, true)
		k.color = _c("#1c1a18")
		k.ball(Vector3(0, 0.02, 0), Vector3(0.48, 0.04, 0.48), 8, 2)
	else:
		k.color = _c("#2e2c2c")
		for i: int in 3:
			var a3: float = TAU * float(i) / 3.0
			k.sweep([Vector3(cos(a3) * 0.42, 0.0, sin(a3) * 0.42), Vector3(cos(a3) * 0.3, 0.55, sin(a3) * 0.3)], [0.035, 0.035], 4)
		k.sweep([Vector3(0, 0.45, 0), Vector3(0, 0.72, 0)], [0.22, 0.42], 10, false, true)
	# Embers (fire alpha: model shader warm emission).
	k.color = _c("#ff6a20", 1.0, 0.15)
	var ey: float = 0.72 if vi == 2 else 0.1
	for i: int in 5:
		var a4: float = TAU * float(i) / 5.0
		k.ball(Vector3(cos(a4) * 0.16, ey, sin(a4) * 0.16), Vector3(0.09, 0.05, 0.09), 5, 3)
	return k


# --- villager -----------------------------------------------------------------------------------------------
# Parts like the golem (VillagerView animates them): body (torso + hips, origin at the hip joint, y up), head (origin
# at the neck), arm (pivot at the shoulder, hangs along -y), leg (pivot at the hip, hangs along -y). Aşama 23.9: six
# looks with realistic adult proportions (~1.7 m, head ~1/7.5), medieval peasant clothes in faded dirty colours, no
# cartoon eyes: 1 man with hood + tunic + leg wraps, 2 labourer with apron + beard, 3 woman in long dress + headscarf,
# 4 woman with shawl + hood, 5 old man in a long robe (hunched in VillagerView), 6 old woman with shawl + grey bun.

const VILLAGER_LOOKS: int = 6


## Looks 0-5: villagers (Aşama 23.9). Looks 6-10 (Aşama 25): the named NPCs, built on a villager base with their own
## cloth and accessories: elder (staff, beard, red robe), smith (apron, hammer), gatherer (basket, straw hat),
## merchant (pack, wide hat), trainer (cape, shoulder plate, rune circlet).
func _villager(lk: int) -> Dictionary:
	var look: int = lk if lk < 6 else [4, 1, 2, 0, 3][lk - 6]
	var sd: int = 1000 + lk * 13
	var skin: String = ["#a89280", "#9c8470", "#b09a88", "#a48c7a", "#988878", "#a69484"][look]
	var cloth: String = ["#4a4238", "#56503f", "#4e4440", "#3e3a36", "#46403a", "#4a443e"][look]
	var cloth2: String = ["#36302a", "#6e6452", "#605a4e", "#5a4a40", "#3a342e", "#6a6258"][look]
	var hair: String = ["#3a3028", "#2e2620", "#4a3a2c", "#3a2e26", "#a8a49c", "#9c9890"][look]
	if lk >= 6:
		cloth = ["#6a3a34", "#4a3a2c", "#4e5e3a", "#6a5430", "#3e4260"][lk - 6]
		cloth2 = ["#8a6a3a", "#2e2620", "#7a6a3a", "#2e5a5e", "#2a2c44"][lk - 6]
		hair = ["#d8d4cc", "#2a2420", "#6a4a2a", "#3a2e26", "#2a2a30"][lk - 6]
	var female: bool = look == 2 or look == 3 or look == 5
	var body: RefCounted = _k()
	# Torso: narrow waist, shoulders wider for men; dress / robe continues below the hip to the ankles.
	body.color = _c(cloth)
	var sh: float = 0.17 if not female else 0.15
	body.sweep([Vector3(0, -0.04, 0), Vector3(0, 0.2, 0), Vector3(0, 0.45, 0.0), Vector3(0, 0.6, 0)], [0.15, 0.135, sh, 0.08], 8, false, true)
	if female or look == 4:
		body.color = _c(cloth, 0.92)
		body.sweep([Vector3(0, 0.02, 0), Vector3(0, -0.4, 0.0), Vector3(0, -0.8, -0.01)], [0.16, 0.22, 0.27], 9, false, true)
		# Uneven hem.
		for t: int in 8:
			var a: float = TAU * float(t) / 8.0
			body.color = _c(cloth, 0.8 + 0.2 * _h(t, sd))
			_blade(body, Vector3(cos(a) * 0.26, -0.78, sin(a) * 0.26), Vector3(cos(a + 0.7) * 0.26, -0.78, sin(a + 0.7) * 0.26), Vector3(cos(a + 0.35) * 0.27, -0.86 - 0.04 * _h(t, sd + 1), sin(a + 0.35) * 0.27))
	else:
		# Tunic skirt to mid-thigh + belt.
		body.color = _c(cloth, 0.95)
		body.sweep([Vector3(0, 0.02, 0), Vector3(0, -0.32, 0.0)], [0.16, 0.19], 8, false, true)
		body.color = _c("#2e261e")
		body.sweep([Vector3(0, 0.03, 0), Vector3(0, 0.08, 0)], [0.158, 0.158], 8, false, true)
	if look == 1 or look == 2:
		body.color = _c(cloth2)
		body.box(Vector3(0, -0.05 if look == 2 else 0.05, 0.16), Basis(Vector3(0.2, 0, 0), Vector3(0, 0.55 if look == 2 else 0.5, 0), Vector3(0, 0, 0.02)))
	if look == 3 or look == 5:
		# Shawl over the shoulders.
		body.color = _c(cloth2)
		body.sweep([Vector3(-0.19, 0.5, 0.0), Vector3(0, 0.44, 0.15), Vector3(0.19, 0.5, 0.0), Vector3(0, 0.56, -0.13), Vector3(-0.19, 0.5, 0.0)], [0.06, 0.07, 0.06, 0.06, 0.06], 5)
		body.sweep([Vector3(0, 0.55, -0.12), Vector3(0, 0.25, -0.16)], [0.12, 0.17], 6)
	if look == 0:
		body.color = _c(cloth2)
		body.sweep([Vector3(0, 0.6, -0.03), Vector3(0, 0.3, -0.12), Vector3(0, -0.1, -0.14)], [0.17, 0.2, 0.22], 7)
	var head: RefCounted = _k()
	head.color = _c(skin)
	head.sweep([Vector3(0, 0, 0), Vector3(0, 0.08, 0.005)], [0.045, 0.045], 6)
	head.ball(Vector3(0, 0.17, 0.01), Vector3(0.078, 0.105, 0.095), 9, 7)
	# Brow ridge + nose: a face read by shading, not cartoon eyes.
	head.box(Vector3(0, 0.2, 0.088), Basis(Vector3(0.05, 0, 0), Vector3(0, 0.012, 0), Vector3(0, 0, 0.012)))
	head.cone(Vector3(0, 0.17, 0.09), Vector3(0, 0.145, 0.115), 0.016, 0.006, 5)
	head.color = _c(hair)
	match look:
		0, 3:
			head.color = _c(cloth2)
			head.sweep([Vector3(0, 0.04, -0.04), Vector3(0, 0.19, -0.03), Vector3(0, 0.3, -0.05), Vector3(0, 0.27, -0.11)], [0.12, 0.125, 0.09, 0.03], 8)
		1:
			head.ball(Vector3(0, 0.215, -0.01), Vector3(0.08, 0.06, 0.09), 7, 4)
			head.ball(Vector3(0, 0.1, 0.06), Vector3(0.06, 0.06, 0.04), 6, 4)
		2:
			head.color = _c("#6a5e4c")
			head.ball(Vector3(0, 0.205, -0.015), Vector3(0.09, 0.085, 0.1), 7, 5)
			head.sweep([Vector3(0, 0.2, -0.08), Vector3(0, 0.05, -0.1)], [0.06, 0.03], 5)
		4:
			head.ball(Vector3(0, 0.23, -0.02), Vector3(0.07, 0.035, 0.08), 6, 3)
			head.ball(Vector3(0, 0.095, 0.065), Vector3(0.055, 0.075, 0.04), 6, 4)
		5:
			head.ball(Vector3(0, 0.21, -0.015), Vector3(0.082, 0.07, 0.09), 7, 4)
			head.ball(Vector3(0, 0.24, -0.09), Vector3(0.04, 0.04, 0.04), 5, 3)
	var arm: RefCounted = _k()
	arm.color = _c(cloth if look != 1 else "#6a604e")
	arm.sweep([Vector3(0, 0, 0), Vector3(0, -0.28, 0.01), Vector3(0, -0.5, 0.03)], [0.045, 0.04, 0.036], 6)
	arm.color = _c("#5a5044")
	arm.sweep([Vector3(0, -0.44, 0.025), Vector3(0, -0.5, 0.03)], [0.038, 0.038], 6)
	arm.color = _c(skin)
	arm.ball(Vector3(0, -0.56, 0.03), Vector3(0.035, 0.055, 0.025), 5, 4)
	var leg: RefCounted = _k()
	leg.color = _c(["#3a342c", "#4a4236", "#3a3028", "#3a342c", "#36302a", "#3a3430"][look])
	leg.sweep([Vector3(0, 0, 0), Vector3(0, -0.42, 0.01), Vector3(0, -0.8, 0)], [0.065, 0.052, 0.042], 6)
	# Leg wraps (bands) on the shins.
	leg.color = _c("#6a6050")
	for b: int in 3:
		var y: float = -0.5 - float(b) * 0.09
		leg.sweep([Vector3(0, y, 0.005), Vector3(0, y - 0.035, 0.005)], [0.05, 0.048], 6)
	leg.color = _c("#2a221c")
	leg.boxs(Vector3(0, -0.83, 0.035), Vector3(0.085, 0.07, 0.2))
	if lk >= 6:
		_npc_gear(lk - 6, body, head, cloth, cloth2)
	return {"body": body, "head": head, "arm": arm, "leg": leg}


## Accessories of the named NPCs (local to body / head parts; body pivot at the hip, y up).
func _npc_gear(n: int, body: RefCounted, head: RefCounted, cloth: String, cloth2: String) -> void:
	match n:
		0:
			# Elder: staff with a carved knob, gold chain, long white beard, thin circlet.
			body.color = _c("#4a3626")
			body.sweep([Vector3(0.34, -0.86, 0.1), Vector3(0.34, 0.9, 0.1)], [0.022, 0.026], 6)
			body.ball(Vector3(0.34, 0.95, 0.1), Vector3(0.05, 0.06, 0.05), 6, 5)
			body.color = _c("#a88a3a")
			body.sweep([Vector3(-0.15, 0.55, 0.06), Vector3(0, 0.38, 0.17), Vector3(0.15, 0.55, 0.06)], [0.012, 0.014, 0.012], 5)
			head.color = _c("#d8d4cc")
			head.ball(Vector3(0, 0.07, 0.07), Vector3(0.06, 0.12, 0.04), 6, 5)
			head.color = _c("#a88a3a")
			head.sweep([Vector3(-0.08, 0.26, 0.0), Vector3(0, 0.27, 0.085), Vector3(0.08, 0.26, 0.0)], [0.01, 0.01, 0.01], 4)
		1:
			# Smith: leather apron, hammer on the belt, soot on the forearms (dark head band).
			body.color = _c("#3a2a1e")
			body.boxs(Vector3(0, 0.1, 0.17), Vector3(0.28, 0.62, 0.03))
			body.color = _c("#4a4038")
			body.sweep([Vector3(0.2, -0.05, 0.05), Vector3(0.24, -0.38, 0.06)], [0.016, 0.016], 5)
			body.color = _c("#6a6a70")
			body.boxs(Vector3(0.24, -0.4, 0.06), Vector3(0.1, 0.07, 0.07))
			head.color = _c("#3a2a1e")
			head.sweep([Vector3(-0.08, 0.2, 0.0), Vector3(0, 0.21, 0.09), Vector3(0.08, 0.2, 0.0)], [0.014, 0.014, 0.014], 4)
		2:
			# Gatherer: wicker basket on the back with kindling, straw hat.
			body.color = _c("#7a5a34")
			body.sweep([Vector3(0, 0.0, -0.2), Vector3(0, 0.3, -0.24), Vector3(0, 0.5, -0.27)], [0.13, 0.17, 0.2], 9)
			body.color = _c("#5a4a2a")
			for b: int in 3:
				body.sweep([Vector3(-0.12 + 0.12 * float(b), 0.5, -0.27), Vector3(-0.1 + 0.1 * float(b), 0.78, -0.3)], [0.016, 0.012], 5)
			head.color = _c("#b09a5a")
			head.cone(Vector3(0, 0.22, 0.0), Vector3(0, 0.34, 0.0), 0.19, 0.03, 10)
			head.sweep([Vector3(0, 0.215, 0.0), Vector3(0, 0.23, 0.0)], [0.2, 0.2], 10)
		3:
			# Merchant: bulging pack with a blanket roll, coin pouch, wide brimmed hat with a feather.
			body.color = _c("#5a4630")
			body.boxs(Vector3(0, 0.18, -0.25), Vector3(0.34, 0.5, 0.2))
			body.color = _c(cloth2)
			body.sweep([Vector3(-0.17, 0.5, -0.25), Vector3(0.17, 0.5, -0.25)], [0.07, 0.07], 8)
			body.color = _c("#7a6a2a")
			body.ball(Vector3(-0.2, -0.05, 0.1), Vector3(0.05, 0.06, 0.04), 6, 5)
			head.color = _c("#2e2a26")
			head.sweep([Vector3(0, 0.22, 0.0), Vector3(0, 0.25, 0.0)], [0.2, 0.2], 10)
			head.cone(Vector3(0, 0.24, 0.0), Vector3(0, 0.36, 0.0), 0.11, 0.07, 9)
			head.color = _c("#9a3a2a")
			head.sweep([Vector3(0.1, 0.3, 0.0), Vector3(0.2, 0.42, -0.04)], [0.012, 0.004], 4)
		4:
			# Trainer: long cape, one steel shoulder plate, rune circlet with a blue stone.
			body.color = _c("#2a2c44")
			for t: int in 7:
				var a: float = -0.7 + 0.23 * float(t)
				_blade(body, Vector3(sin(a) * 0.19, 0.58, -0.14), Vector3(sin(a + 0.23) * 0.19, 0.58, -0.14), Vector3(sin(a + 0.11) * 0.26, -0.7 - 0.05 * _h(t, 77), -0.2))
			body.color = _c("#7a7e88")
			body.ball(Vector3(-0.22, 0.56, 0.0), Vector3(0.1, 0.05, 0.09), 7, 4)
			head.color = _c("#7a7e88")
			head.sweep([Vector3(-0.085, 0.24, 0.0), Vector3(0, 0.27, 0.09), Vector3(0.085, 0.24, 0.0)], [0.011, 0.011, 0.011], 4)
			head.color = _c("#5a8ae8")
			head.ball(Vector3(0, 0.27, 0.095), Vector3(0.018, 0.022, 0.012), 5, 4)

