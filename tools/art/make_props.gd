extends SceneTree
## Aşama 27 props and landmark models (seeded, reproducible; same Kit / vertex-colour language as make_models.gd):
##   godot --headless --path godot -s "$PWD/tools/art/make_props.gd"
## -> godot/assets/gen/models/<model>.scn (one child "mesh") + props_stats.json (triangles).
## Gothic ruins (ruin_wall, ruin_gate), camp props (palisade, cart, tent, crate, barrel, cage), fire props (brazier,
## torch_post, lamp_post: embers / flame cores are fire alpha, flames are particles), Bone Legion banner (red cloth,
## bone emblem; the cloth sways in the banner material), village banner, the corrupted tower (unreachable landmark,
## red glowing slits), dry grass tuft and heath shrub (Aşama 28; autumn trees removed), cliff rocks (old set; the game uses the PBR ones).
## Vertex colours are sRGB; alpha < 1 = fire (model shader emission in the vertex colour).

const OUT: String = "res://assets/gen/models/"

var A: GDScript
var _stats: Dictionary = {}


func _init() -> void:
	A = load(get_script().resource_path.get_base_dir() + "/artkit.gd")
	var t0: int = Time.get_ticks_msec()
	_one("ruin_wall", _ruin_wall(0))
	_one("ruin_wall_b", _ruin_wall(1))
	_one("ruin_gate", _ruin_gate())
	_one("palisade", _palisade())
	_one("cart", _cart())
	_one("tent", _tent())
	_one("crate", _crate())
	_one("barrel", _barrel())
	_one("cage", _cage())
	_one("brazier", _brazier())
	_one("torch_post", _torch_post())
	_one("lamp_post", _lamp_post())
	_one("banner_legion", _banner(true))
	_one("banner_town", _banner(false))
	_one("tower_corrupt", _tower())
	# Aşama 28: autumn trees / bush removed (user: looked odd); dark spiky heath cones replaced by thin dry grass
	# tufts and a low twiggy heath shrub (cheap blade geometry, no alpha).
	_one("grass_dry", _grass_dry())
	_one("heath_dry", _heath_dry())
	_one("cliff_rock", _cliff_rock(0))
	_one("cliff_rock_b", _cliff_rock(1))
	var f: FileAccess = FileAccess.open(OUT + "props_stats.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(_stats, "  ", true) + "\n")
	f.close()
	print("make_props: %d files, %d ms" % [_stats.size(), Time.get_ticks_msec() - t0])
	quit()


func _k() -> RefCounted:
	return A.new()


func _one(name: String, k: RefCounted) -> void:
	A.save_meshes({"mesh": k.mesh()}, OUT + name + ".scn")
	_stats[name] = int(k.triangles())


func _h(i: int, s: int) -> float:
	return A.h2(i, 11, s)


static func _c(hex: String, tone: float = 1.0, alpha: float = 1.0) -> Color:
	var c: Color = Color(hex) * tone
	c.a = alpha
	return c


## Double-sided triangle (cloth, canvas, leaves).
func _two(k: RefCounted, a: Vector3, b: Vector3, d: Vector3) -> void:
	var nrm: Vector3 = (b - a).cross(d - a).normalized()
	var mid: Vector3 = (a + b + d) / 3.0
	k.ftri(a, b, d, mid + nrm * 0.05)
	k.ftri(a, b, d, mid - nrm * 0.05)


func _quad2(k: RefCounted, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_two(k, a, b, c)
	_two(k, a, c, d)


# --- gothic ruins ----------------------------------------------------------------------------------------------

## Broken wall: stone courses along x (4 m), irregular broken top, a pointed (lancet) window gap, moss on top stones.
func _ruin_wall(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 2000 + vi * 31
	var length: float = 4.2 if vi == 0 else 3.4
	var cols: int = 9 if vi == 0 else 7
	var bw: float = length / float(cols)
	var rows: int = 11
	var bh: float = 0.36
	for ci: int in cols:
		var x: float = -length * 0.5 + (float(ci) + 0.5) * bw
		# Broken top: a ragged profile, highest near one end.
		var prof: float = 1.0 - absf(float(ci) / float(cols - 1) - (0.25 if vi == 0 else 0.7)) * 1.1
		var top: int = clampi(int(float(rows) * (0.35 + 0.65 * prof) + (_h(ci, sd) - 0.5) * 3.0), 2, rows)
		for ri: int in top:
			var y: float = (float(ri) + 0.5) * bh
			# Lancet window: gap in the middle columns between rows 3 and 8 (pointed top).
			var wx: float = absf(x - (0.2 if vi == 0 else -0.3))
			var win_top: float = 2.6 - wx * 2.2
			if vi == 0 and wx < 0.5 and y > 1.0 and y < win_top:
				continue
			var off: float = (bw * 0.5) if ri % 2 == 1 else 0.0
			var jx: float = (_h(ci * 17 + ri, sd + 1) - 0.5) * 0.06
			var w: float = bw * (0.92 + 0.06 * _h(ci + ri * 5, sd + 2))
			var tone: float = 0.82 + 0.3 * _h(ci * 3 + ri * 7, sd + 3)
			var moss: bool = ri == top - 1 and _h(ci, sd + 4) > 0.45
			k.color = _c("#5a564e" if not moss else "#3e4434", tone)
			var bx: float = clampf(x + off * 0.5 + jx, -length * 0.5 + w * 0.5, length * 0.5 - w * 0.5)
			k.box(Vector3(bx, y, (_h(ci + ri, sd + 5) - 0.5) * 0.05), Basis(Vector3.UP, (_h(ri + ci * 2, sd + 6) - 0.5) * 0.05).scaled(Vector3(w, bh * 0.94, 0.62)))
	# Rubble at the foot.
	for i: int in 6:
		k.color = _c("#4e4a44", 0.85 + 0.3 * _h(i, sd + 7))
		var a: float = _h(i, sd + 8)
		k.rock(Vector3((a - 0.5) * length, 0.12, (0.6 + _h(i, sd + 9) * 0.5) * (1.0 if i % 2 == 0 else -1.0)), Vector3(0.45, 0.28, 0.4), 2, sd + 20 + i, 0.25)
	return k


## Pointed gothic arch: two clustered piers, a two-centred arch of voussoirs, one side cracked lower.
func _ruin_gate() -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 2100
	var span: float = 3.0
	var pier_h: float = 3.2
	for s: float in [-1.0, 1.0]:
		var x: float = s * (span * 0.5 + 0.35)
		var h: float = pier_h if s < 0.0 else pier_h
		var rows: int = 9
		for r: int in rows:
			k.color = _c("#5c5850", 0.82 + 0.3 * _h(r + int(s + 2.0) * 13, sd))
			k.box(Vector3(x, (float(r) + 0.5) * h / float(rows), 0), Basis(Vector3.UP, (_h(r, sd + 1) - 0.5) * 0.06).scaled(Vector3(0.72, h / float(rows) * 0.95, 0.8)))
		# Engaged shaft (gothic column on the pier face).
		k.color = _c("#625e56")
		k.cone(Vector3(x - s * 0.36, 0.0, 0.38), Vector3(x - s * 0.36, h, 0.38), 0.11, 0.1, 6)
		k.cone(Vector3(x - s * 0.36, 0.0, -0.38), Vector3(x - s * 0.36, h, -0.38), 0.11, 0.1, 6)
		# Base plinth.
		k.color = _c("#4a4740")
		k.box(Vector3(x, 0.15, 0), Basis().scaled(Vector3(0.95, 0.3, 1.05)))
	# Two-centred arch: each half is an arc centred on the opposite springing (pointed apex).
	var r_arch: float = span + 0.35
	var n: int = 7
	# Apex where both halves meet (x = 0): cos(a) = (span / 2) / r.
	var apex: float = acos(span * 0.5 / r_arch)
	for s: float in [-1.0, 1.0]:
		var cx: float = -s * (span * 0.5)
		for i: int in n:
			# One side broken: skip the last voussoirs on the right.
			if s > 0.0 and i >= n - 1:
				continue
			var a0: float = float(i) / float(n) * apex
			var a1: float = float(i + 1) / float(n) * apex
			var am: float = (a0 + a1) * 0.5
			var px: float = cx + s * cos(am) * r_arch
			var py: float = pier_h + sin(am) * r_arch * 0.95
			var tang: Vector3 = Vector3(-s * sin(am), cos(am) * 0.95, 0).normalized()
			var nrm: Vector3 = Vector3(s * cos(am), sin(am), 0).normalized()
			var seg: float = r_arch * (a1 - a0) * 1.02
			k.color = _c("#5e5a52", 0.85 + 0.25 * _h(i + int(s + 2.0) * 7, sd + 2))
			k.box(Vector3(px, py, 0), Basis(tang * seg, nrm * 0.6, Vector3(0, 0, 0.78)))
	# Fallen voussoirs below the broken side.
	for i: int in 4:
		k.color = _c("#565249", 0.85 + 0.3 * _h(i, sd + 3))
		k.box(Vector3(span * 0.35 + _h(i, sd + 4) * 1.2, 0.2, (_h(i, sd + 5) - 0.5) * 1.6), Basis(Vector3(_h(i, sd + 6), 1, _h(i, sd + 7)).normalized(), _h(i, sd + 8) * 2.0).scaled(Vector3(0.55, 0.38, 0.5)))
	return k


# --- camp props ------------------------------------------------------------------------------------------------

## Palisade segment: sharpened logs in a row (3 m), lashed to two cross beams, slight lean.
func _palisade() -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 2200
	var n: int = 9
	for i: int in n:
		var x: float = -1.5 + (float(i) + 0.5) * 3.0 / float(n)
		var h: float = 2.3 + (_h(i, sd) - 0.5) * 0.5
		var r: float = 0.15 + 0.03 * _h(i, sd + 1)
		var lean: Vector3 = Vector3((_h(i, sd + 2) - 0.5) * 0.12, 0, -0.12)
		k.color = _c("#3e3024", 0.85 + 0.3 * _h(i, sd + 3))
		k.sweep([Vector3(x, -0.2, 0), Vector3(x, h, 0) + lean], [r, r * 0.95], 6, false, false)
		k.color = _c("#5a4a38", 0.9)
		k.cone(Vector3(x, h, 0) + lean, Vector3(x, h + 0.45, 0) + lean * 1.2, r * 0.95, 0.01, 6)
	for y: float in [0.6, 1.6]:
		k.color = _c("#30261c")
		k.sweep([Vector3(-1.55, y, -0.17), Vector3(1.55, y + 0.05, -0.19)], [0.07, 0.07], 5, false, true)
	return k


## Hand cart: plank bed with side boards, two spoked wheels, shafts resting on the ground, a sack.
func _cart() -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 2300
	k.color = _c("#4a3a2a")
	k.box(Vector3(0, 0.75, 0), Basis().scaled(Vector3(1.3, 0.08, 1.9)))
	for s: float in [-1.0, 1.0]:
		k.color = _c("#43342a", 0.95)
		k.box(Vector3(s * 0.62, 0.95, 0), Basis().scaled(Vector3(0.06, 0.34, 1.9)))
	k.box(Vector3(0, 0.95, -0.92), Basis().scaled(Vector3(1.3, 0.34, 0.06)))
	# Wheels.
	for s: float in [-1.0, 1.0]:
		var ring: Array = []
		var rad: Array = []
		for i: int in 12:
			var a: float = TAU * float(i) / 12.0
			ring.append(Vector3(s * 0.78, 0.5 + sin(a) * 0.48, 0.15 + cos(a) * 0.48))
			rad.append(0.05)
		k.color = _c("#34281e")
		k.sweep(ring, rad, 4, true)
		for i: int in 6:
			var a2: float = TAU * float(i) / 6.0
			k.sweep([Vector3(s * 0.78, 0.5, 0.15), Vector3(s * 0.78, 0.5 + sin(a2) * 0.46, 0.15 + cos(a2) * 0.46)], [0.025, 0.025], 3)
		k.color = _c("#2a2826")
		k.cone(Vector3(s * 0.7, 0.5, 0.15), Vector3(s * 0.88, 0.5, 0.15), 0.08, 0.06, 6)
	# Shafts down to the ground.
	for s: float in [-1.0, 1.0]:
		k.color = _c("#4a3a2a")
		k.sweep([Vector3(s * 0.45, 0.72, 0.9), Vector3(s * 0.4, 0.05, 2.2)], [0.045, 0.04], 4, false, true)
	k.color = _c("#6a5c46")
	k.rock(Vector3(0.15, 1.05, -0.3), Vector3(0.6, 0.45, 0.5), 2, sd + 1, 0.15, 0.7)
	k.color = _c("#5e5240")
	k.rock(Vector3(-0.25, 1.0, 0.35), Vector3(0.5, 0.38, 0.45), 2, sd + 2, 0.15, 0.7)
	return k


## A-frame tent: patched dirty canvas over a ridge pole, open front, guy ropes, pegs.
func _tent() -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 2400
	var w: float = 1.4
	var h: float = 1.9
	var l: float = 2.6
	# Canvas: two slopes in strips (tone varies: patches), sagging between the poles.
	var strips: int = 5
	for s: float in [-1.0, 1.0]:
		for i: int in strips:
			var z0: float = -l * 0.5 + float(i) / float(strips) * l
			var z1: float = -l * 0.5 + float(i + 1) / float(strips) * l
			var sag0: float = sin(float(i) / float(strips) * PI) * 0.08
			var sag1: float = sin(float(i + 1) / float(strips) * PI) * 0.08
			k.color = _c("#5e5444" if _h(i + int(s + 2.0) * 9, sd) > 0.3 else "#4a4236", 0.85 + 0.25 * _h(i, sd + 1))
			_quad2(k, Vector3(0, h - sag0, z0), Vector3(0, h - sag1, z1), Vector3(s * w, 0.05, z1), Vector3(s * w, 0.05, z0))
	# Back wall.
	k.color = _c("#4e463a")
	_two(k, Vector3(-w, 0.05, -l * 0.5), Vector3(w, 0.05, -l * 0.5), Vector3(0, h, -l * 0.5))
	# Front flaps half open.
	k.color = _c("#564c3e")
	_two(k, Vector3(-w, 0.05, l * 0.5), Vector3(-w * 0.35, 0.05, l * 0.5 + 0.35), Vector3(0, h, l * 0.5))
	_two(k, Vector3(w, 0.05, l * 0.5), Vector3(w * 0.4, 0.05, l * 0.5 + 0.3), Vector3(0, h, l * 0.5))
	# Poles and ridge.
	k.color = _c("#3a2e22")
	for z: float in [-l * 0.5, l * 0.5]:
		k.sweep([Vector3(0, 0, z), Vector3(0, h + 0.2, z)], [0.04, 0.035], 4, false, true)
	k.sweep([Vector3(0, h + 0.02, -l * 0.5 - 0.1), Vector3(0, h + 0.02, l * 0.5 + 0.1)], [0.035, 0.035], 4, false, true)
	# Guy ropes and pegs.
	k.color = _c("#8a7c62")
	for z: float in [-l * 0.5, l * 0.5]:
		var dz: float = signf(z)
		k.sweep([Vector3(0, h + 0.15, z), Vector3(0, 0.02, z + dz * 1.0)], [0.012, 0.012], 3)
	return k


## Supply crate: plank box with a darker frame and a diagonal brace.
func _crate() -> RefCounted:
	var k: RefCounted = _k()
	var s: float = 0.8
	k.color = _c("#5a4632")
	k.box(Vector3(0, s * 0.5, 0), Basis().scaled(Vector3(s, s, s)))
	k.color = _c("#3a2c20")
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			k.box(Vector3(x * s * 0.47, s * 0.5, z * s * 0.47), Basis().scaled(Vector3(0.09, s * 1.01, 0.09)))
	for y: float in [0.04, s - 0.04]:
		for z: float in [-1.0, 1.0]:
			k.box(Vector3(0, y, z * s * 0.47), Basis().scaled(Vector3(s * 1.01, 0.08, 0.09)))
		for x: float in [-1.0, 1.0]:
			k.box(Vector3(x * s * 0.47, y, 0), Basis().scaled(Vector3(0.09, 0.08, s * 1.01)))
	# Plank seams on two faces (thin dark strips).
	k.color = _c("#2e241a")
	for i: int in 2:
		var y2: float = s * (0.36 + 0.28 * float(i))
		k.box(Vector3(0, y2, s * 0.505), Basis().scaled(Vector3(s * 0.85, 0.02, 0.01)))
		k.box(Vector3(s * 0.505, y2, 0), Basis().scaled(Vector3(0.01, 0.02, s * 0.85)))
	return k


## Barrel: bulged staves, two dark iron hoops top and bottom.
func _barrel() -> RefCounted:
	var k: RefCounted = _k()
	var path: Array = []
	var radii: Array = []
	for i: int in 6:
		var t: float = float(i) / 5.0
		path.append(Vector3(0, t * 1.0, 0))
		radii.append(0.33 + sin(t * PI) * 0.07)
	k.color = _c("#5a442e")
	k.sweep(path, radii, 10, false, true)
	k.color = _c("#2a2826")
	for y: float in [0.12, 0.3, 0.7, 0.88]:
		var r: float = 0.33 + sin(y * PI) * 0.07 + 0.012
		var ring: Array = []
		var rr: Array = []
		for i: int in 10:
			var a: float = TAU * float(i) / 10.0
			ring.append(Vector3(cos(a) * r, y, sin(a) * r))
			rr.append(0.018)
		k.sweep(ring, rr, 3, true)
	return k


## Iron cage on a plank base: bars, top ring, a skull and bones inside (Legion prisoners).
func _cage() -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 2500
	k.color = _c("#3a2e24")
	k.box(Vector3(0, 0.08, 0), Basis().scaled(Vector3(1.3, 0.16, 1.3)))
	k.color = _c("#2c2a2a")
	var n: int = 14
	for i: int in n:
		var a: float = TAU * float(i) / float(n)
		var p: Vector3 = Vector3(cos(a) * 0.58, 0, sin(a) * 0.58)
		k.sweep([p + Vector3(0, 0.15, 0), p * 0.92 + Vector3(0, 1.7, 0)], [0.022, 0.022], 3)
	for y: float in [0.2, 1.7]:
		var ring: Array = []
		var rr: Array = []
		var r: float = 0.58 if y < 1.0 else 0.535
		for i: int in n:
			var a: float = TAU * float(i) / float(n)
			ring.append(Vector3(cos(a) * r, y, sin(a) * r))
			rr.append(0.035)
		k.sweep(ring, rr, 4, true)
	k.cone(Vector3(0, 1.7, 0), Vector3(0, 2.05, 0), 0.5, 0.05, 8)
	k.sweep([Vector3(0, 2.0, 0), Vector3(0, 2.3, 0)], [0.04, 0.04], 4)
	# Skull + bones.
	k.color = _c("#b4aa94")
	k.ball(Vector3(0.12, 0.3, 0.05), Vector3(0.12, 0.11, 0.14), 7, 5)
	k.color = _c("#a49a84")
	for i: int in 3:
		var a2: float = _h(i, sd) * TAU
		k.sweep([Vector3(-0.2 + 0.1 * float(i), 0.2, -0.1), Vector3(-0.2 + 0.1 * float(i) + cos(a2) * 0.35, 0.2, -0.1 + sin(a2) * 0.35)], [0.025, 0.025], 3, false, true)
	return k


# --- fire props ------------------------------------------------------------------------------------------------

## Iron brazier: wide bowl on three bent legs, heaped coals with glowing embers (fire alpha); flames are particles.
func _brazier() -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 2600
	k.color = _c("#2a2828")
	for i: int in 3:
		var a: float = TAU * float(i) / 3.0
		var d: Vector3 = Vector3(cos(a), 0, sin(a))
		k.sweep([d * 0.5, d * 0.42 + Vector3(0, 0.5, 0), d * 0.3 + Vector3(0, 0.95, 0)], [0.04, 0.035, 0.035], 4, false, true)
	var bowl: Array = []
	var br: Array = []
	for i: int in 5:
		var t: float = float(i) / 4.0
		bowl.append(Vector3(0, 0.85 + t * 0.32, 0))
		br.append(0.18 + t * t * 0.32)
	k.color = _c("#302c2a")
	k.sweep(bowl, br, 10, false, true)
	# Rim spikes.
	for i: int in 8:
		var a2: float = TAU * float(i) / 8.0
		k.cone(Vector3(cos(a2) * 0.48, 1.15, sin(a2) * 0.48), Vector3(cos(a2) * 0.56, 1.38, sin(a2) * 0.56), 0.04, 0.005, 4)
	# Coals (dark) and embers (fire).
	k.color = _c("#1a1716")
	k.ball(Vector3(0, 1.12, 0), Vector3(0.42, 0.1, 0.42), 9, 3)
	k.color = _c("#ff6418", 1.0, 0.1)
	for i: int in 7:
		var a3: float = TAU * _h(i, sd)
		var r: float = 0.08 + 0.26 * _h(i, sd + 1)
		k.rock(Vector3(cos(a3) * r, 1.19, sin(a3) * r), Vector3(0.12, 0.07, 0.1), 2, sd + 10 + i, 0.3)
	return k


## Torch post: weathered pole, iron bracket, wrapped torch head with a glowing core (flame particles on top).
func _torch_post() -> RefCounted:
	var k: RefCounted = _k()
	k.color = _c("#3a2e22")
	k.sweep([Vector3(0, -0.1, 0), Vector3(0.02, 1.9, 0.01)], [0.075, 0.06], 6, false, true)
	k.color = _c("#2a2828")
	k.sweep([Vector3(0, 1.75, 0), Vector3(0, 1.85, 0.18), Vector3(0, 2.05, 0.22)], [0.02, 0.02, 0.02], 3)
	k.sweep([Vector3(0, 2.0, 0.22), Vector3(0, 2.08, 0.22)], [0.07, 0.07], 6, false, true)
	k.color = _c("#4a3a28")
	k.cone(Vector3(0, 1.95, 0.22), Vector3(0, 2.25, 0.22), 0.05, 0.065, 6)
	k.color = _c("#ff7a24", 1.0, 0.05)
	k.ball(Vector3(0, 2.3, 0.22), Vector3(0.07, 0.06, 0.07), 6, 4)
	return k


## Lamp post: post with a hooked arm and a hanging iron lantern, warm glass panes (fire alpha).
func _lamp_post() -> RefCounted:
	var k: RefCounted = _k()
	k.color = _c("#2e2a28")
	k.sweep([Vector3(0, -0.1, 0), Vector3(0, 2.6, 0)], [0.07, 0.055], 6, false, true)
	k.box(Vector3(0, 0.1, 0), Basis().scaled(Vector3(0.24, 0.2, 0.24)))
	k.sweep([Vector3(0, 2.4, 0), Vector3(0.3, 2.6, 0), Vector3(0.55, 2.55, 0)], [0.025, 0.025, 0.025], 3)
	k.sweep([Vector3(0.55, 2.55, 0), Vector3(0.55, 2.4, 0)], [0.012, 0.012], 3)
	# Lantern: cap, frame, glass.
	k.cone(Vector3(0.55, 2.3, 0), Vector3(0.55, 2.42, 0), 0.14, 0.03, 4)
	k.box(Vector3(0.55, 1.98, 0), Basis().scaled(Vector3(0.2, 0.04, 0.2)))
	k.color = _c("#ffb060", 1.0, 0.12)
	k.box(Vector3(0.55, 2.14, 0), Basis(Vector3.UP, PI * 0.25).scaled(Vector3(0.16, 0.28, 0.16)))
	k.color = _c("#2e2a28")
	for i: int in 4:
		var a: float = TAU * float(i) / 4.0 + PI * 0.25
		k.sweep([Vector3(0.55 + cos(a) * 0.11, 2.0, sin(a) * 0.11), Vector3(0.55 + cos(a) * 0.11, 2.3, sin(a) * 0.11)], [0.012, 0.012], 3)
	return k


# --- banners ---------------------------------------------------------------------------------------------------

## Bone Legion banner (legion = true): iron-capped pole, crossbar, deep red cloth hanging in a grid (local +x from the
## pole: the banner material sways vertices by their x), torn hem, a bone-white skull-and-crossed-bones emblem.
## Village banner: same frame, faded ochre-grey cloth, no emblem.
func _banner(legion: bool) -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 2700 if legion else 2750
	var top: float = 3.6
	k.color = _c("#2e2420")
	k.sweep([Vector3(0, -0.15, 0), Vector3(0, top, 0)], [0.06, 0.05], 6, false, true)
	k.color = _c("#3a3634")
	k.cone(Vector3(0, top, 0), Vector3(0, top + 0.35, 0), 0.07, 0.005, 5)
	k.color = _c("#2e2420")
	k.sweep([Vector3(0.02, top - 0.15, 0), Vector3(1.25, top - 0.15, 0)], [0.03, 0.03], 4, false, true)
	# Cloth: 4 x 6 grid hanging from the bar (x 0.08..1.2, y top-0.2 down 2.1 m), slight fold in z.
	var cols: int = 4
	var rows: int = 6
	var cw: float = 1.12
	var ch: float = 2.1
	var cloth: String = "#6e1612" if legion else "#6a604a"
	var g: Array = []
	for r: int in rows + 1:
		var row: Array = []
		for c: int in cols + 1:
			var x: float = 0.1 + float(c) / float(cols) * cw
			var hem: float = 0.0
			if r == rows:
				hem = (0.28 if c % 2 == 1 else 0.0) + _h(c, sd) * 0.12
			var y: float = top - 0.2 - float(r) / float(rows) * ch + hem
			var z: float = sin(float(c) * 1.7 + float(r) * 0.4) * 0.05
			row.append(Vector3(x, y, z))
		g.append(row)
	for r: int in rows:
		for c: int in cols:
			k.color = _c(cloth, 0.85 + 0.25 * _h(r * 7 + c, sd + 1))
			_quad2(k, g[r][c], g[r][c + 1], g[r + 1][c + 1], g[r + 1][c])
	if legion:
		# Emblem slightly in front of both faces: skull (hexagon) + crossed bones (thin boxes), bone white.
		var cx: float = 0.1 + cw * 0.5
		var cy: float = top - 0.2 - ch * 0.42
		for side: float in [1.0, -1.0]:
			var zz: float = side * 0.075
			k.color = _c("#cfc6ae")
			var pts: Array = []
			for i: int in 7:
				var a: float = TAU * float(i) / 7.0 + PI * 0.5
				pts.append(Vector3(cx + cos(a) * 0.2, cy + 0.12 + sin(a) * 0.22, zz))
			for i: int in 7:
				_two(k, Vector3(cx, cy + 0.12, zz), pts[i], pts[(i + 1) % 7])
			k.box(Vector3(cx, cy - 0.14, zz), Basis().scaled(Vector3(0.22, 0.12, 0.012)))
			for d: float in [1.0, -1.0]:
				var b: Basis = Basis(Vector3(0, 0, 1), d * 0.75).scaled(Vector3(0.7, 0.07, 0.012))
				k.box(Vector3(cx, cy - 0.32, zz), b)
			# Eye sockets: dark.
			k.color = _c("#1e1414")
			for ex: float in [-0.08, 0.08]:
				k.box(Vector3(cx + ex, cy + 0.13, zz + side * 0.008), Basis().scaled(Vector3(0.09, 0.09, 0.012)))
	return k


# --- corrupted tower -------------------------------------------------------------------------------------------

## Unreachable landmark (~34 m): octagonal tapering keep on a rock spur, buttresses, a broken crown of spikes, red
## glowing slit windows and a red crack near the top (fire alpha with red vertex colour -> red emission).
func _tower() -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 2800
	# Rock spur.
	k.color = _c("#2e2c2a")
	k.rock(Vector3(0, 1.5, 0), Vector3(14.0, 6.0, 12.0), 3, sd, 0.35, 0.4)
	# Body: stacked tapering octagonal drums (slightly off-axis: corrupted lean).
	var y: float = 3.0
	var r: float = 4.0
	for i: int in 6:
		var h: float = 5.2 - float(i) * 0.3
		var r2: float = r * 0.9
		var off: Vector3 = Vector3(float(i) * 0.08, 0, -float(i) * 0.05)
		k.color = _c("#2a2828", 0.85 + 0.2 * _h(i, sd + 1))
		k.sweep([Vector3(0, y, 0) + off, Vector3(0, y + h, 0) + off * 1.1], [r, r2], 8, false, i == 5)
		# Ledge ring.
		k.color = _c("#363230")
		k.sweep([Vector3(0, y + h - 0.2, 0) + off, Vector3(0, y + h + 0.15, 0) + off], [r2 + 0.35, r2 + 0.2], 8, false, true)
		# Slit windows (red glow) on a few faces.
		for w: int in 3:
			if _h(i * 5 + w, sd + 2) < 0.45:
				continue
			var a: float = TAU * (float(w) / 3.0 + float(i) * 0.13)
			var p: Vector3 = Vector3(cos(a) * (r2 + 0.02), y + h * 0.5, sin(a) * (r2 + 0.02)) + off
			k.color = _c("#ff2a14", 1.0, 0.0)
			k.box(p, Basis(Vector3.UP, -a).scaled(Vector3(0.12, 1.3, 0.5)))
		y += h
		r = r2
	# Buttresses.
	for b: int in 4:
		var a2: float = TAU * float(b) / 4.0 + 0.4
		var d: Vector3 = Vector3(cos(a2), 0, sin(a2))
		k.color = _c("#2c2a28")
		k.sweep([d * 6.2 + Vector3(0, 2.0, 0), d * 4.2 + Vector3(0, 12.0, 0), d * 3.4 + Vector3(0, 16.0, 0)], [0.9, 0.6, 0.35], 4, false, true)
	# Broken crown of spikes.
	for s: int in 9:
		var a3: float = TAU * float(s) / 9.0
		var hh: float = 2.0 + 4.5 * _h(s, sd + 3)
		k.color = _c("#262424")
		k.cone(Vector3(cos(a3) * r * 0.85, y, sin(a3) * r * 0.85), Vector3(cos(a3) * r * 1.1, y + hh, sin(a3) * r * 1.1), 0.5, 0.02, 4)
	# Red crack / glow at the crown (corruption).
	k.color = _c("#ff3018", 1.0, 0.0)
	k.ball(Vector3(0, y + 0.6, 0), Vector3(r * 0.7, 0.8, r * 0.7), 8, 3)
	for c: int in 5:
		var a4: float = TAU * _h(c, sd + 4)
		k.box(Vector3(cos(a4) * r * 0.95, y - 2.0 - 4.0 * _h(c, sd + 5), sin(a4) * r * 0.95), Basis(Vector3.UP, -a4).scaled(Vector3(0.1, 3.0, 0.25)).rotated(Vector3(cos(a4), 0, sin(a4)), 0.3))
	return k


# --- dry grass, heath, cliff rocks ---------------------------------------------------------------------------

## Dry grass tuft: 14 thin bent blades (2-sided tapering quads), straw tones, darker at the base; normals lean up
## so the tuft lights like grass, not like cards.
func _grass_dry() -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 3300
	for b: int in 14:
		var a: float = TAU * _h(b, sd)
		var r: float = 0.05 + 0.18 * _h(b, sd + 1)
		var base: Vector3 = Vector3(cos(a) * r, -0.02, sin(a) * r)
		var hgt: float = 0.32 + 0.3 * _h(b, sd + 2)
		var lean: Vector3 = Vector3(cos(a), 0, sin(a)) * (0.12 + 0.2 * _h(b, sd + 3))
		var side: Vector3 = Vector3(-sin(a), 0, cos(a)) * 0.022
		var mid: Vector3 = base + Vector3(0, hgt * 0.55, 0) + lean * 0.4
		var tip: Vector3 = base + Vector3(0, hgt, 0) + lean
		var face: Vector3 = Vector3(cos(a), 0, sin(a))
		var tone: float = 0.8 + 0.4 * _h(b, sd + 4)
		for s2: float in [1.0, -1.0]:
			var n: Vector3 = (Vector3.UP * 1.2 + face * s2 * 0.5).normalized()
			k.color = _c("#221f1a", tone)
			var i0: int = k.vert(base - side, n)
			var i1: int = k.vert(base + side, n)
			k.color = _c("#3a3428", tone)
			var i2: int = k.vert(mid + side * 0.7, n)
			var i3: int = k.vert(mid - side * 0.7, n)
			k.color = _c("#4a4234", tone)
			var i4: int = k.vert(tip, n)
			k.tri(i0, i1, i2)
			k.tri(i0, i2, i3)
			k.tri(i3, i2, i4)
	return k


## Low dry heath shrub: many thin forked twigs, tiny dark leaf tufts along them (no big clusters, no cones);
## dark bark / olive-brown tones so it stays a low dark mass at any placement scale.
func _heath_dry() -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 3400
	for b: int in 11:
		var a: float = TAU * (float(b) + _h(b, sd) * 0.7) / 11.0
		var d: Vector3 = Vector3(cos(a), 0, sin(a))
		var p0: Vector3 = d * 0.03
		var p1: Vector3 = d * (0.12 + 0.1 * _h(b, sd + 1)) + Vector3(0, 0.16 + 0.12 * _h(b, sd + 2), 0)
		var p2: Vector3 = p1 + d * (0.08 + 0.06 * _h(b, sd + 8)) + Vector3((_h(b, sd + 3) - 0.5) * 0.1, 0.1 + 0.08 * _h(b, sd + 9), (_h(b, sd + 4) - 0.5) * 0.1)
		k.color = _c("#2a221c", 0.9 + 0.2 * _h(b, sd + 5))
		k.sweep([p0, p1, p2], [0.012, 0.008, 0.004], 3)
		# Side twig.
		var p3: Vector3 = p1 + Vector3(-d.z, 0.0, d.x) * (0.07 * (1.0 if b % 2 == 0 else -1.0)) + Vector3(0, 0.07, 0)
		k.sweep([p1, p3], [0.006, 0.003], 3)
		for t: Vector3 in [p2, p3, p1.lerp(p2, 0.5)]:
			k.color = _c("#2e3022" if _h(b, sd + 6) < 0.6 else "#3a2e24", 0.8 + 0.3 * _h(b, sd + 7))
			k.ball(t, Vector3(0.035, 0.022, 0.035), 4, 2)
	return k


## Tall jagged cliff rock (cliff edges, ridge tops): stacked slabs, dark grey with lichen tone on top.
func _cliff_rock(vi: int) -> RefCounted:
	var k: RefCounted = _k()
	var sd: int = 3100 + vi * 23
	var n: int = 3 if vi == 0 else 4
	for i: int in n:
		var a: float = TAU * _h(i, sd)
		var r: float = 0.6 * float(i)
		var h: float = (4.2 if vi == 0 else 3.4) * (1.0 - 0.18 * float(i))
		k.color = _c("#3c3a36", 0.8 + 0.3 * _h(i, sd + 1))
		k.rock(Vector3(cos(a) * r, h * 0.5 - 0.3, sin(a) * r), Vector3(2.4 - 0.3 * float(i), h, 2.0), 3, sd + i, 0.32, 0.25)
	k.color = _c("#454a3c")
	k.rock(Vector3(0, (4.2 if vi == 0 else 3.4) - 0.1, 0), Vector3(1.6, 0.35, 1.4), 2, sd + 9, 0.3, 0.5)
	return k
