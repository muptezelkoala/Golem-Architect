extends SceneTree
## Procedural skeleton soldier (Aşama 23.5, variants Aşama 23.6), reproducible (no randomness, own hash):
##   godot --headless --path godot -s "$PWD/tools/art/make_skeleton.gd"
## -> godot/assets/gen/models/skeleton_v{1,2,3}.scn (texture embedded, mipmapped).
## V1 rusty soldier (bare bones, sword), V2 armoured (helmet, pauldrons, breastplate, shield, axe),
## V3 ancient (dark aged bone, tattered hood and cape, long spear). Eye balls use the U_EYE atlas column:
## the enemy shaders glow them in the type's rank color (data/art/view.json eyes, enemy_common eye_u).
## Realistic proportions: 1.80 m, head ~1/7.5 of the height, shoulders 0.38 m. Rigid pieces (a skeleton is bones):
## skull + jaw, vertebrae, 5 rib rings + sternum, clavicles, pelvis, humerus, radius + ulna, femur, tibia + fibula,
## hands, feet, rusty sword in the right hand; every vertex weighted 1.0 to one bone. Dirty bone texture (256 px
## atlas: bone | eye sockets | rust). Clips with KayKit names (drop-in for SkeletonKit / data/art/view.json):
## Idle, Walking_D_Skeletons, 1H_Melee_Attack_Chop, 2H_Melee_Attack_Chop, Spellcast_Shoot, Hit_A, Death_A,
## Lie_Idle, Jump_Idle, Spawn_Ground_Skeletons. Model faces +Z; right side is -X.

const OUT: String = "res://assets/gen/models/skeleton_v%d.scn"
const TEX: int = 256
# Atlas columns (u): bone, socket (dark), eye (glow, shader eye_u 0.755..0.805), metal (armour), rust / cloth.
const U_BONE: Vector2 = Vector2(0.0, 0.64)
const U_SOCKET: Vector2 = Vector2(0.68, 0.73)
const U_EYE: Vector2 = Vector2(0.765, 0.795)
const U_METAL: Vector2 = Vector2(0.83, 0.87)
const U_RUST: Vector2 = Vector2(0.91, 0.99)

var _vi: int = 0

# name, parent, local rest offset
const BONES: Array = [
	["root", "", Vector3(0, 0, 0)],
	["hips", "root", Vector3(0, 0.98, 0)],
	["spine", "hips", Vector3(0, 0.12, 0)],
	["chest", "spine", Vector3(0, 0.22, 0)],
	["neck", "chest", Vector3(0, 0.2, -0.01)],
	["head", "neck", Vector3(0, 0.08, 0.01)],
	["upperarm.l", "chest", Vector3(0.19, 0.14, -0.01)],
	["forearm.l", "upperarm.l", Vector3(0, -0.3, 0)],
	["hand.l", "forearm.l", Vector3(0, -0.26, 0)],
	["upperarm.r", "chest", Vector3(-0.19, 0.14, -0.01)],
	["forearm.r", "upperarm.r", Vector3(0, -0.3, 0)],
	["hand.r", "forearm.r", Vector3(0, -0.26, 0)],
	["handslot.r", "hand.r", Vector3(0, -0.07, 0.02)],
	["thigh.l", "hips", Vector3(0.1, -0.04, 0)],
	["shin.l", "thigh.l", Vector3(0, -0.44, 0)],
	["foot.l", "shin.l", Vector3(0, -0.44, 0)],
	["thigh.r", "hips", Vector3(-0.1, -0.04, 0)],
	["shin.r", "thigh.r", Vector3(0, -0.44, 0)],
	["foot.r", "shin.r", Vector3(0, -0.44, 0)],
]

var _bi: Dictionary = {}
var _glob: Dictionary = {}
var _v: PackedVector3Array = PackedVector3Array()
var _n: PackedVector3Array = PackedVector3Array()
var _uv: PackedVector2Array = PackedVector2Array()
var _b: PackedInt32Array = PackedInt32Array()
var _w: PackedFloat32Array = PackedFloat32Array()
var _i: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	for vi: int in 3:
		_vi = vi
		_v = PackedVector3Array()
		_n = PackedVector3Array()
		_uv = PackedVector2Array()
		_b = PackedInt32Array()
		_w = PackedFloat32Array()
		_i = PackedInt32Array()
		_make()
	quit()


func _make() -> void:
	for k: int in BONES.size():
		var d: Array = BONES[k]
		_bi[d[0]] = k
		_glob[d[0]] = (_glob[d[1]] if d[1] != "" else Vector3.ZERO) + (d[2] as Vector3)
	_build_mesh()
	var root: Node3D = Node3D.new()
	root.name = "skeleton_v%d" % (_vi + 1)
	var rig: Node3D = Node3D.new()
	rig.name = "Rig"
	root.add_child(rig)
	var skel: Skeleton3D = Skeleton3D.new()
	skel.name = "Skeleton3D"
	rig.add_child(skel)
	var skin: Skin = Skin.new()
	for k: int in BONES.size():
		var d: Array = BONES[k]
		skel.add_bone(d[0])
		if d[1] != "":
			skel.set_bone_parent(k, _bi[d[1]])
		skel.set_bone_rest(k, Transform3D(Basis(), d[2]))
		skel.set_bone_pose(k, Transform3D(Basis(), d[2]))
		skin.add_bind(k, Transform3D(Basis(), -(_glob[d[0]] as Vector3)))
	var img: Image = _texture()
	img.generate_mipmaps()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.9
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_BONES] = _b
	arrays[Mesh.ARRAY_WEIGHTS] = _w
	arrays[Mesh.ARRAY_INDEX] = _i
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, mat)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = mesh
	mi.skin = skin
	skel.add_child(mi)
	mi.skeleton = NodePath("..")
	var player: AnimationPlayer = AnimationPlayer.new()
	player.name = "AnimationPlayer"
	root.add_child(player)
	var lib: AnimationLibrary = AnimationLibrary.new()
	for c: Array in _clips():
		lib.add_animation(c[0], _anim(c[1], c[2], c[3]))
	player.add_animation_library("", lib)
	for n: Node in [rig, skel, mi, player]:
		n.owner = root
	var ps: PackedScene = PackedScene.new()
	ps.pack(root)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var err: int = ResourceSaver.save(ps, OUT % (_vi + 1), ResourceSaver.FLAG_COMPRESS)
	print("make_skeleton: %s err=%d triangles=%d vertices=%d bones=%d clips=%d" % [OUT % (_vi + 1), err, _i.size() / 3, _v.size(), BONES.size(), lib.get_animation_list().size()])
	root.free()


# --- mesh -------------------------------------------------------------------------------------------------

func _p(bone: String, off: Vector3) -> Vector3:
	return (_glob[bone] as Vector3) + off


func _vert(p: Vector3, n: Vector3, uv: Vector2, bone: String) -> int:
	_v.append(p)
	_n.append(n.normalized())
	_uv.append(uv)
	_b.append_array([_bi[bone], 0, 0, 0])
	_w.append_array([1.0, 0.0, 0.0, 0.0])
	return _v.size() - 1


## Triangle, wound clockwise seen from outside (Godot front face) using the vertex normals.
func _tri(a: int, b: int, c: int) -> void:
	var f: Vector3 = (_v[b] - _v[a]).cross(_v[c] - _v[a])
	if f.dot(_n[a] + _n[b] + _n[c]) > 0.0:
		_i.append_array([a, c, b])
	else:
		_i.append_array([a, b, c])


func _ball(c: Vector3, r: Vector3, seg: int, rings: int, bone: String, u: Vector2) -> void:
	var base: int = _v.size()
	for j: int in rings + 1:
		var th: float = PI * float(j) / float(rings)
		for k: int in seg + 1:
			var ph: float = TAU * float(k) / float(seg)
			var d: Vector3 = Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			_vert(c + d * r, Vector3(d.x / r.x, d.y / r.y, d.z / r.z), Vector2(lerpf(u.x, u.y, float(k) / float(seg)), float(j) / float(rings)), bone)
	for j: int in rings:
		for k: int in seg:
			var a: int = base + j * (seg + 1) + k
			var b2: int = a + seg + 1
			if j > 0:
				_tri(a, a + 1, b2)
			if j < rings - 1:
				_tri(a + 1, b2 + 1, b2)


## Tube along a path (radii per point), optional closed loop.
func _sweep(path: Array, radii: Array, sides: int, bone: String, closed: bool, u: Vector2) -> void:
	var base: int = _v.size()
	var n: int = path.size()
	for j: int in n:
		var p: Vector3 = path[j]
		var t: Vector3
		if closed:
			t = (path[(j + 1) % n] as Vector3) - (path[(j - 1 + n) % n] as Vector3)
		else:
			t = (path[mini(j + 1, n - 1)] as Vector3) - (path[maxi(j - 1, 0)] as Vector3)
		t = t.normalized()
		var ref: Vector3 = Vector3.UP if absf(t.dot(Vector3.UP)) < 0.9 else Vector3.FORWARD
		var nx: Vector3 = t.cross(ref).normalized()
		var ny: Vector3 = t.cross(nx).normalized()
		for k: int in sides + 1:
			var a: float = TAU * float(k) / float(sides)
			var d: Vector3 = nx * cos(a) + ny * sin(a)
			_vert(p + d * float(radii[j]), d, Vector2(lerpf(u.x, u.y, float(k) / float(sides)), float(j) / float(maxi(1, n - 1))), bone)
	var segs: int = n if closed else n - 1
	for j: int in segs:
		var j2: int = (j + 1) % n
		for k: int in sides:
			var a: int = base + j * (sides + 1) + k
			var b2: int = base + j2 * (sides + 1) + k
			_tri(a, a + 1, b2)
			_tri(a + 1, b2 + 1, b2)


func _box(c: Vector3, bas: Basis, bone: String, u: Vector2) -> void:
	for ax: int in 3:
		for s: float in [-1.0, 1.0]:
			var nrm: Vector3 = bas[ax] * s
			var a1: Vector3 = bas[(ax + 1) % 3]
			var a2: Vector3 = bas[(ax + 2) % 3]
			var q: Array[int] = []
			for cc: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				q.append(_vert(c + nrm * 0.5 + a1 * cc.x * 0.5 + a2 * cc.y * 0.5, nrm.normalized(), Vector2(lerpf(u.x, u.y, cc.x * 0.5 + 0.5), cc.y * 0.5 + 0.5), bone))
			_tri(q[0], q[1], q[2])
			_tri(q[0], q[2], q[3])


## Long bone a->b: tapered shaft with knobby ends.
func _long_bone(a: Vector3, b: Vector3, r: float, bone: String, knob: float) -> void:
	var d: Vector3 = (b - a)
	_sweep([a + d * 0.06, a + d * 0.3, a + d * 0.7, b - d * 0.06], [r * 1.25, r * 0.85, r * 0.85, r * 1.2], 6, bone, false, U_BONE)
	_ball(a + d * 0.05, Vector3.ONE * r * knob, 6, 4, bone, U_BONE)
	_ball(b - d * 0.05, Vector3.ONE * r * knob * 0.95, 6, 4, bone, U_BONE)


func _build_mesh() -> void:
	# Skull, jaw, eye sockets, teeth row.
	var hc: Vector3 = _p("head", Vector3(0, 0.11, 0.01))
	_ball(hc, Vector3(0.088, 0.105, 0.105), 12, 8, "head", U_BONE)
	_ball(_p("head", Vector3(0, 0.035, 0.06)), Vector3(0.065, 0.045, 0.06), 8, 5, "head", U_BONE)
	_box(_p("head", Vector3(0, 0.0, 0.065)), Basis(Vector3(0.085, 0, 0), Vector3(0, 0.035, 0), Vector3(0, 0, 0.06)), "head", U_BONE)
	for s: float in [-1.0, 1.0]:
		_ball(hc + Vector3(0.035 * s, 0.005, 0.085), Vector3(0.024, 0.022, 0.018), 6, 4, "head", U_SOCKET)
	_ball(hc + Vector3(0, -0.035, 0.1), Vector3(0.012, 0.016, 0.01), 4, 3, "head", U_SOCKET)
	# Eye lights deep in the sockets (rank glow).
	for s: float in [-1.0, 1.0]:
		_ball(hc + Vector3(0.035 * s, 0.005, 0.088), Vector3(0.011, 0.01, 0.008), 5, 3, "head", U_EYE)
	# Spine: vertebrae from pelvis to skull.
	for k: int in 9:
		var y: float = 0.99 + float(k) * 0.065
		var bone: String = "spine" if y < 1.24 else ("chest" if y < 1.5 else "neck")
		_box(Vector3(0, y, -0.045 - 0.01 * sin(float(k) * 0.5)), Basis(Vector3(0.05, 0, 0), Vector3(0, 0.04, 0), Vector3(0, 0, 0.045)), bone, U_BONE)
	# Rib cage: 5 rings (wide in x, flattened in z), sternum, clavicles.
	for k: int in 5:
		var y: float = 1.43 - float(k) * 0.055
		var rx: float = 0.1 + 0.035 * sin(PI * (0.25 + float(k) * 0.16))
		var rz: float = 0.085 + 0.012 * float(k) * 0.5
		var path: Array = []
		for j: int in 10:
			var a: float = TAU * float(j) / 10.0
			path.append(Vector3(cos(a) * rx, y - 0.02 * absf(sin(a)) - (0.025 if sin(a) > 0.0 else 0.0), sin(a) * rz))
		_sweep(path, [0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011, 0.011], 4, "chest", true, U_BONE)
	_box(Vector3(0, 1.33, 0.095), Basis(Vector3(0.035, 0, 0), Vector3(0, 0.2, 0), Vector3(0, 0, 0.015)), "chest", U_BONE)
	for s: float in [-1.0, 1.0]:
		_sweep([Vector3(0.02 * s, 1.47, 0.07), Vector3(0.17 * s, 1.48, -0.005)], [0.012, 0.012], 5, "chest", false, U_BONE)
		_ball(Vector3(0.17 * s, 1.46, -0.03), Vector3(0.05, 0.02, 0.05), 6, 3, "chest", U_BONE)
	# Pelvis: ring + iliac wings + sacrum.
	var pv: Array = []
	for j: int in 10:
		var a: float = TAU * float(j) / 10.0
		pv.append(Vector3(cos(a) * 0.12, 0.95 + 0.04 * sin(a), sin(a) * 0.075))
	_sweep(pv, [0.022, 0.022, 0.022, 0.022, 0.022, 0.022, 0.022, 0.022, 0.022, 0.022], 5, "hips", true, U_BONE)
	for s: float in [-1.0, 1.0]:
		_ball(Vector3(0.1 * s, 1.0, -0.01), Vector3(0.06, 0.055, 0.035), 6, 4, "hips", U_BONE)
	_box(Vector3(0, 0.97, -0.07), Basis(Vector3(0.07, 0, 0), Vector3(0, 0.09, 0), Vector3(0, 0, 0.03)), "hips", U_BONE)
	# Arms and legs (l = +x, r = -x).
	for side: String in ["l", "r"]:
		var sx: float = 1.0 if side == "l" else -1.0
		_long_bone(_p("upperarm." + side, Vector3.ZERO), _p("forearm." + side, Vector3.ZERO), 0.017, "upperarm." + side, 1.9)
		var e: Vector3 = _p("forearm." + side, Vector3.ZERO)
		var wr: Vector3 = _p("hand." + side, Vector3.ZERO)
		_sweep([e + Vector3(0.012 * sx, -0.02, 0.005), wr + Vector3(0.015 * sx, 0.01, 0.005)], [0.011, 0.012], 5, "forearm." + side, false, U_BONE)
		_sweep([e + Vector3(-0.008 * sx, -0.02, -0.005), wr + Vector3(-0.01 * sx, 0.01, -0.005)], [0.012, 0.009], 5, "forearm." + side, false, U_BONE)
		_box(wr + Vector3(0, -0.045, 0.005), Basis(Vector3(0.055, 0, 0), Vector3(0, 0.07, 0), Vector3(0, 0, 0.02)), "hand." + side, U_BONE)
		for f: int in 4:
			var fx: float = (float(f) - 1.5) * 0.014
			_sweep([wr + Vector3(fx, -0.08, 0.008), wr + Vector3(fx, -0.13, 0.03)], [0.0055, 0.004], 4, "hand." + side, false, U_BONE)
		_long_bone(_p("thigh." + side, Vector3.ZERO), _p("shin." + side, Vector3.ZERO), 0.024, "thigh." + side, 1.8)
		var kn: Vector3 = _p("shin." + side, Vector3.ZERO)
		var an: Vector3 = _p("foot." + side, Vector3.ZERO)
		_long_bone(kn + Vector3(-0.005 * sx, -0.01, 0.005), an + Vector3(-0.005 * sx, 0.02, 0.0), 0.019, "shin." + side, 1.8)
		_sweep([kn + Vector3(0.02 * sx, -0.04, -0.01), an + Vector3(0.022 * sx, 0.03, -0.01)], [0.008, 0.007], 4, "shin." + side, false, U_BONE)
		_ball(kn + Vector3(0, 0.0, 0.03), Vector3(0.025, 0.028, 0.015), 5, 3, "shin." + side, U_BONE)
		_box(an + Vector3(0, -0.03, 0.06), Basis(Vector3(0.07, 0, 0), Vector3(0, 0.04, 0), Vector3(0, 0, 0.19)), "foot." + side, U_BONE)
		_ball(an + Vector3(0, -0.02, -0.03), Vector3(0.03, 0.03, 0.035), 5, 3, "foot." + side, U_BONE)
	_gear()


## Variant gear: weapon in the right hand, armour (V2), hood and cape (V3).
func _gear() -> void:
	var g: Vector3 = _p("hand.r", Vector3(0, -0.085, 0.03))
	var d: Vector3 = Vector3(0, -0.3, 1.0).normalized()
	var side_ax: Vector3 = Vector3(1, 0, 0)
	var flat: Vector3 = d.cross(side_ax).normalized()
	if _vi == 0:
		# Rusty sword: forward, slightly down at rest.
		_box(g + d * 0.45, Basis(side_ax * 0.012, flat * 0.048, d * 0.68), "hand.r", U_RUST)
		_box(g + d * 0.1, Basis(side_ax * 0.025, flat * 0.16, d * 0.025), "hand.r", U_RUST)
		_box(g + d * 0.02, Basis(side_ax * 0.022, flat * 0.022, d * 0.14), "hand.r", U_SOCKET)
		_ball(g - d * 0.06, Vector3.ONE * 0.02, 5, 3, "hand.r", U_RUST)
		return
	if _vi == 1:
		# Bearded axe: haft + blade.
		_box(g + d * 0.25, Basis(side_ax * 0.022, flat * 0.022, d * 0.75), "hand.r", U_SOCKET)
		_box(g + d * 0.55 + flat * 0.07, Basis(side_ax * 0.012, flat * 0.16, d * 0.13), "hand.r", U_METAL)
		_box(g + d * 0.5 + flat * 0.14, Basis(side_ax * 0.01, flat * 0.05, d * 0.22), "hand.r", U_METAL)
		# Helmet (open-face bascinet) + nasal.
		var hc: Vector3 = _p("head", Vector3(0, 0.11, 0.01))
		_ball(hc + Vector3(0, 0.035, -0.008), Vector3(0.1, 0.095, 0.115), 10, 5, "head", U_METAL)
		_box(hc + Vector3(0, 0.0, 0.112), Basis(Vector3(0.018, 0, 0), Vector3(0, 0.08, 0), Vector3(0, 0, 0.01)), "head", U_METAL)
		# Breastplate, belt, pauldrons.
		_ball(_p("chest", Vector3(0, 0.08, 0.03)), Vector3(0.16, 0.17, 0.11), 8, 5, "chest", U_METAL)
		_box(_p("hips", Vector3(0, 0.03, 0)), Basis(Vector3(0.27, 0, 0), Vector3(0, 0.05, 0), Vector3(0, 0, 0.18)), "hips", U_RUST)
		for side: String in ["l", "r"]:
			_ball(_p("upperarm." + side, Vector3(0, 0.01, 0)), Vector3(0.075, 0.05, 0.08), 7, 4, "upperarm." + side, U_METAL)
		# Round shield on the left forearm.
		var sc: Vector3 = _p("forearm.l", Vector3(0.05, -0.13, 0.0))
		_sweep([sc + Vector3(-0.01, 0, 0), sc + Vector3(0.025, 0, 0)], [0.2, 0.17], 12, "forearm.l", false, U_RUST)
		_ball(sc + Vector3(0.03, 0, 0), Vector3(0.025, 0.05, 0.05), 5, 3, "forearm.l", U_METAL)
		return
	# V3: long spear + tattered hood and cape.
	_box(g + d * 0.35 - d * 0.35, Basis(side_ax * 0.016, flat * 0.016, d * 1.6), "hand.r", U_SOCKET)
	_box(g + d * 0.5 + d * 0.2, Basis(side_ax * 0.008, flat * 0.05, d * 0.22), "hand.r", U_RUST)
	var h2: Vector3 = _p("head", Vector3(0, 0.12, -0.005))
	_sweep([h2 + Vector3(0, -0.06, -0.04), h2 + Vector3(0, 0.05, -0.03), h2 + Vector3(0, 0.12, -0.06)], [0.13, 0.12, 0.03], 9, "head", false, U_RUST)
	var nk: Vector3 = _p("chest", Vector3(0, 0.15, -0.09))
	for k: int in 5:
		var x: float = (float(k) - 2.0) * 0.07
		var ln: float = 0.55 + 0.25 * _h(k, 3, 91)
		_box(nk + Vector3(x, -ln * 0.5, -0.02 - 0.01 * absf(x) * 10.0), Basis(Vector3(0.075, 0, 0), Vector3(0, ln, 0), Vector3(0, 0, 0.008)), "chest", U_RUST)


# --- texture ----------------------------------------------------------------------------------------------

static func _h(x: int, y: int, s: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


static func _noise(x: float, y: float, s: int) -> float:
	var xi: int = int(floor(x))
	var yi: int = int(floor(y))
	var fx: float = x - floor(x)
	var fy: float = y - floor(y)
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a: float = lerpf(_h(xi, yi, s), _h(xi + 1, yi, s), fx)
	var b: float = lerpf(_h(xi, yi + 1, s), _h(xi + 1, yi + 1, s), fx)
	return lerpf(a, b, fy)


static func _fbm(x: float, y: float, s: int) -> float:
	return _noise(x, y, s) * 0.5 + _noise(x * 2.1, y * 2.1, s + 1) * 0.3 + _noise(x * 4.3, y * 4.3, s + 2) * 0.2


func _texture() -> Image:
	var img: Image = Image.create_empty(TEX, TEX, false, Image.FORMAT_RGB8)
	var bone_a: Color = [Color("#ddd2b8"), Color("#d6cdb6"), Color("#a89a80")][_vi]
	var bone_b: Color = [Color("#b9a988"), Color("#b3a68a"), Color("#7e7058")][_vi]
	var grime: Color = [Color("#6f6250"), Color("#5e5448"), Color("#3e352c")][_vi]
	# V3 rust column = tattered cloth (dark wool).
	var rust_a: Color = [Color("#7b6656"), Color("#6b5a4c"), Color("#3a3430")][_vi]
	var rust_b: Color = [Color("#5a4a3e"), Color("#4e4036"), Color("#26221f")][_vi]
	for y: int in TEX:
		for x: int in TEX:
			var u: float = float(x) / float(TEX)
			var fx: float = float(x) / 16.0
			var fy: float = float(y) / 16.0
			var c: Color
			if u >= U_RUST.x - 0.015:
				c = rust_a.lerp(rust_b, _fbm(fx * 1.7, fy * 1.7, 31))
				c = c.lerp(Color("#8e8a84"), 0.25 * _noise(fx * 6.0, fy * 0.7, 33))
			elif u >= U_METAL.x - 0.015:
				c = Color("#4a4c50").lerp(Color("#6a6c70"), _fbm(fx * 2.0, fy * 2.0, 51))
				c = c.lerp(rust_a, 0.35 * smoothstep(0.55, 0.8, _fbm(fx * 1.3, fy * 1.3, 53)))
			elif u >= U_EYE.x - 0.015:
				c = Color("#30363e")
			elif u >= U_SOCKET.x - 0.02:
				c = Color("#2e2822").lerp(Color("#463c32"), _noise(fx * 3.0, fy * 3.0, 41))
			else:
				var n: float = _fbm(fx, fy, 7)
				c = bone_a.lerp(bone_b, smoothstep(0.35, 0.75, n))
				# Grime streaks running down (v) and pores.
				var streak: float = smoothstep(0.62, 0.9, _fbm(fx * 0.6, fy * 3.5, 13))
				c = c.lerp(grime, 0.55 * streak)
				if _h(x, y, 17) > 0.985:
					c = c.darkened(0.25)
				# Hairline cracks.
				var cr: float = absf(_noise(fx * 2.5, fy * 0.8, 23) - 0.5)
				if cr < 0.012:
					c = c.lerp(grime, 0.6)
			img.set_pixel(x, y, c)
	return img


# --- animation --------------------------------------------------------------------------------------------

## [name, length, loop, keys]; keys: bone -> [[t, euler(x, y, z)], ...] ; "@hips" -> [[t, position offset]].
func _clips() -> Array:
	var arm_l: Vector3 = Vector3(-0.05, 0, 0.12)
	var arm_r: Vector3 = Vector3(-0.3, 0, -0.12)
	var idle: Dictionary = {
		"chest": [[0.0, Vector3(0.02, 0, 0)], [1.0, Vector3(0.05, 0, 0)], [2.0, Vector3(0.02, 0, 0)]],
		"head": [[0.0, Vector3(0.06, 0.05, 0)], [1.0, Vector3(0.0, -0.04, 0)], [2.0, Vector3(0.06, 0.05, 0)]],
		"upperarm.l": [[0.0, arm_l], [1.0, arm_l + Vector3(0.04, 0, 0.03)], [2.0, arm_l]],
		"forearm.l": [[0.0, Vector3(-0.25, 0, 0)]],
		"upperarm.r": [[0.0, arm_r], [1.0, arm_r + Vector3(0.04, 0, -0.03)], [2.0, arm_r]],
		"forearm.r": [[0.0, Vector3(-0.35, 0, 0)]],
		"thigh.l": [[0.0, Vector3(-0.08, 0, 0.03)]], "shin.l": [[0.0, Vector3(0.15, 0, 0)]], "foot.l": [[0.0, Vector3(-0.07, 0, 0)]],
		"thigh.r": [[0.0, Vector3(-0.08, 0, -0.03)]], "shin.r": [[0.0, Vector3(0.15, 0, 0)]], "foot.r": [[0.0, Vector3(-0.07, 0, 0)]],
		"@hips": [[0.0, Vector3(0, -0.015, 0)], [1.0, Vector3(0, -0.025, 0)], [2.0, Vector3(0, -0.015, 0)]],
	}
	var walk: Dictionary = {
		"thigh.l": _cyc([-0.5, 0.0, 0.42, 0.0]), "thigh.r": _cyc([0.42, 0.0, -0.5, 0.0]),
		"shin.l": _cyc([0.08, 0.25, 0.3, 0.95]), "shin.r": _cyc([0.3, 0.95, 0.08, 0.25]),
		"foot.l": _cyc([0.15, -0.1, -0.25, -0.3]), "foot.r": _cyc([-0.25, -0.3, 0.15, -0.1]),
		"upperarm.l": _cyc([0.35, 0.0, -0.35, 0.0], 0.0, 0.12), "forearm.l": _cyc([-0.15, -0.3, -0.5, -0.3]),
		"upperarm.r": _cyc([-0.45, -0.3, -0.15, -0.3], 0.0, -0.12), "forearm.r": _cyc([-0.4, -0.35, -0.3, -0.35]),
		"chest": [[0.0, Vector3(0.1, -0.08, 0)], [0.5, Vector3(0.1, 0.08, 0)], [1.0, Vector3(0.1, -0.08, 0)]],
		"hips": [[0.0, Vector3(0, 0.08, 0)], [0.5, Vector3(0, -0.08, 0)], [1.0, Vector3(0, 0.08, 0)]],
		"head": [[0.0, Vector3(-0.06, 0.05, 0)], [0.5, Vector3(-0.06, -0.05, 0)], [1.0, Vector3(-0.06, 0.05, 0)]],
		"@hips": [[0.0, Vector3(0, -0.03, 0)], [0.25, Vector3(0, 0.005, 0)], [0.5, Vector3(0, -0.03, 0)], [0.75, Vector3(0, 0.005, 0)], [1.0, Vector3(0, -0.03, 0)]],
	}
	return [
		["Idle", 2.0, true, idle],
		["Walking_D_Skeletons", 1.0, true, walk],
		["1H_Melee_Attack_Chop", 1.0, false, _chop(1.0, 0.0)],
		["2H_Melee_Attack_Chop", 1.4, false, _chop(1.4, 0.25)],
		["Spellcast_Shoot", 0.9, false, _cast()],
		["Hit_A", 0.6, false, {
			"chest": [[0.0, Vector3(0.05, 0, 0)], [0.1, Vector3(-0.32, 0.1, 0)], [0.6, Vector3(0.05, 0, 0)]],
			"head": [[0.0, Vector3(0, 0, 0)], [0.12, Vector3(-0.4, -0.15, 0)], [0.6, Vector3(0, 0, 0)]],
			"upperarm.l": [[0.0, arm_l], [0.12, Vector3(-0.3, 0, 0.55)], [0.6, arm_l]],
			"upperarm.r": [[0.0, arm_r], [0.12, Vector3(-0.6, 0, -0.5)], [0.6, arm_r]],
			"forearm.l": [[0.0, Vector3(-0.25, 0, 0)]], "forearm.r": [[0.0, Vector3(-0.35, 0, 0)]],
			"thigh.l": [[0.0, Vector3(-0.08, 0, 0)], [0.15, Vector3(0.15, 0, 0)], [0.6, Vector3(-0.08, 0, 0)]],
			"shin.l": [[0.0, Vector3(0.15, 0, 0)], [0.15, Vector3(0.3, 0, 0)], [0.6, Vector3(0.15, 0, 0)]],
			"@hips": [[0.0, Vector3(0, -0.015, 0)], [0.12, Vector3(0, -0.05, -0.07)], [0.6, Vector3(0, -0.015, 0)]],
		}],
		["Death_A", 1.0, false, _death(false)],
		["Lie_Idle", 2.0, true, _death(true)],
		["Jump_Idle", 1.0, true, {
			"thigh.l": [[0.0, Vector3(-0.7, 0, 0.1)], [0.5, Vector3(-0.5, 0, 0.1)], [1.0, Vector3(-0.7, 0, 0.1)]],
			"thigh.r": [[0.0, Vector3(-0.4, 0, -0.1)], [0.5, Vector3(-0.65, 0, -0.1)], [1.0, Vector3(-0.4, 0, -0.1)]],
			"shin.l": [[0.0, Vector3(1.1, 0, 0)]], "shin.r": [[0.0, Vector3(0.9, 0, 0)]],
			"upperarm.l": [[0.0, Vector3(-0.5, 0, 1.0)], [0.5, Vector3(-0.8, 0, 1.3)], [1.0, Vector3(-0.5, 0, 1.0)]],
			"upperarm.r": [[0.0, Vector3(-0.9, 0, -1.2)], [0.5, Vector3(-0.6, 0, -0.9)], [1.0, Vector3(-0.9, 0, -1.2)]],
			"forearm.l": [[0.0, Vector3(-0.6, 0, 0)]], "forearm.r": [[0.0, Vector3(-0.5, 0, 0)]],
			"chest": [[0.0, Vector3(-0.15, 0, 0)]], "head": [[0.0, Vector3(-0.25, 0, 0)]],
		}],
		["Spawn_Ground_Skeletons", 2.0, false, {
			"@hips": [[0.0, Vector3(0, -1.25, 0.1)], [0.5, Vector3(0, -0.8, 0.05)], [1.3, Vector3(0, -0.2, 0)], [1.7, Vector3(0, -0.02, 0)], [2.0, Vector3(0, -0.015, 0)]],
			"upperarm.l": [[0.0, Vector3(-2.7, 0, 0.3)], [1.0, Vector3(-2.2, 0, 0.4)], [1.6, Vector3(-0.8, 0, 0.3)], [2.0, arm_l]],
			"upperarm.r": [[0.0, Vector3(-2.5, 0, -0.3)], [1.0, Vector3(-2.4, 0, -0.4)], [1.6, Vector3(-1.0, 0, -0.3)], [2.0, arm_r]],
			"forearm.l": [[0.0, Vector3(-0.4, 0, 0)], [2.0, Vector3(-0.25, 0, 0)]], "forearm.r": [[0.0, Vector3(-0.3, 0, 0)], [2.0, Vector3(-0.35, 0, 0)]],
			"chest": [[0.0, Vector3(0.45, 0, 0)], [1.3, Vector3(0.3, 0, 0)], [2.0, Vector3(0.02, 0, 0)]],
			"head": [[0.0, Vector3(-0.5, 0, 0)], [1.5, Vector3(-0.2, 0, 0)], [2.0, Vector3(0.05, 0, 0)]],
			"thigh.l": [[0.0, Vector3(-0.9, 0, 0)], [1.4, Vector3(-0.6, 0, 0)], [2.0, Vector3(-0.08, 0, 0.03)]],
			"shin.l": [[0.0, Vector3(1.4, 0, 0)], [1.4, Vector3(1.0, 0, 0)], [2.0, Vector3(0.15, 0, 0)]],
			"thigh.r": [[0.0, Vector3(-0.2, 0, 0)], [2.0, Vector3(-0.08, 0, -0.03)]], "shin.r": [[0.0, Vector3(0.6, 0, 0)], [2.0, Vector3(0.15, 0, 0)]],
		}],
	]


## 4-phase walk cycle keys at 0, .25, .5, .75, 1 (rotation about x; optional y, z).
func _cyc(x: Array, y: float = 0.0, z: float = 0.0) -> Array:
	return [[0.0, Vector3(x[0], y, z)], [0.25, Vector3(x[1], y, z)], [0.5, Vector3(x[2], y, z)], [0.75, Vector3(x[3], y, z)], [1.0, Vector3(x[0], y, z)]]


## Overhead chop; strike (lowest point) at 45 % of the clip (data/art/view.json strike). heavy: more wind-up.
func _chop(l: float, heavy: float) -> Dictionary:
	var t: Callable = func(f: float) -> float: return f * l
	return {
		"upperarm.r": [[t.call(0.0), Vector3(-0.3, 0, -0.12)], [t.call(0.3), Vector3(-2.7 - heavy, 0, -0.25)], [t.call(0.45), Vector3(-0.45, 0, -0.05)], [t.call(0.62), Vector3(-0.4, 0, -0.08)], [t.call(1.0), Vector3(-0.3, 0, -0.12)]],
		"forearm.r": [[t.call(0.0), Vector3(-0.35, 0, 0)], [t.call(0.3), Vector3(-0.8, 0, 0)], [t.call(0.45), Vector3(-0.05, 0, 0)], [t.call(0.62), Vector3(-0.15, 0, 0)], [t.call(1.0), Vector3(-0.35, 0, 0)]],
		"upperarm.l": [[t.call(0.0), Vector3(-0.05, 0, 0.12)], [t.call(0.3), Vector3(-0.9 - heavy, 0, 0.2)], [t.call(0.45), Vector3(0.3, 0, 0.25)], [t.call(1.0), Vector3(-0.05, 0, 0.12)]],
		"forearm.l": [[t.call(0.0), Vector3(-0.25, 0, 0)], [t.call(0.3), Vector3(-0.9, 0, 0)], [t.call(1.0), Vector3(-0.25, 0, 0)]],
		"chest": [[t.call(0.0), Vector3(0.05, 0, 0)], [t.call(0.3), Vector3(-0.15, 0.35, 0)], [t.call(0.45), Vector3(0.3, -0.25, 0)], [t.call(0.62), Vector3(0.25, -0.2, 0)], [t.call(1.0), Vector3(0.05, 0, 0)]],
		"head": [[t.call(0.0), Vector3(0.05, 0, 0)], [t.call(0.3), Vector3(0.1, -0.2, 0)], [t.call(0.45), Vector3(-0.15, 0.15, 0)], [t.call(1.0), Vector3(0.05, 0, 0)]],
		"thigh.l": [[t.call(0.0), Vector3(-0.08, 0, 0.03)], [t.call(0.3), Vector3(-0.3, 0, 0.05)], [t.call(0.45), Vector3(-0.45, 0, 0.05)], [t.call(0.62), Vector3(-0.4, 0, 0.05)], [t.call(1.0), Vector3(-0.08, 0, 0.03)]],
		"shin.l": [[t.call(0.0), Vector3(0.15, 0, 0)], [t.call(0.45), Vector3(0.45, 0, 0)], [t.call(1.0), Vector3(0.15, 0, 0)]],
		"thigh.r": [[t.call(0.0), Vector3(-0.08, 0, -0.03)], [t.call(0.45), Vector3(0.25, 0, -0.05)], [t.call(1.0), Vector3(-0.08, 0, -0.03)]],
		"shin.r": [[t.call(0.0), Vector3(0.15, 0, 0)], [t.call(0.45), Vector3(0.35, 0, 0)], [t.call(1.0), Vector3(0.15, 0, 0)]],
		"@hips": [[t.call(0.0), Vector3(0, -0.015, 0)], [t.call(0.3), Vector3(0, -0.02, -0.03)], [t.call(0.45), Vector3(0, -0.07, 0.08)], [t.call(0.62), Vector3(0, -0.06, 0.07)], [t.call(1.0), Vector3(0, -0.015, 0)]],
	}


## Spell cast: both arms thrust forward (strike at 45 %).
func _cast() -> Dictionary:
	return {
		"upperarm.l": [[0.0, Vector3(-0.05, 0, 0.12)], [0.3, Vector3(-0.6, 0, 0.5)], [0.42, Vector3(-1.5, 0, 0.1)], [0.65, Vector3(-1.4, 0, 0.1)], [0.9, Vector3(-0.05, 0, 0.12)]],
		"upperarm.r": [[0.0, Vector3(-0.3, 0, -0.12)], [0.3, Vector3(-0.6, 0, -0.5)], [0.42, Vector3(-1.5, 0, -0.1)], [0.65, Vector3(-1.4, 0, -0.1)], [0.9, Vector3(-0.3, 0, -0.12)]],
		"forearm.l": [[0.0, Vector3(-0.25, 0, 0)], [0.3, Vector3(-1.2, 0, 0)], [0.42, Vector3(-0.05, 0, 0)], [0.9, Vector3(-0.25, 0, 0)]],
		"forearm.r": [[0.0, Vector3(-0.35, 0, 0)], [0.3, Vector3(-1.2, 0, 0)], [0.42, Vector3(-0.05, 0, 0)], [0.9, Vector3(-0.35, 0, 0)]],
		"chest": [[0.0, Vector3(0.02, 0, 0)], [0.3, Vector3(-0.2, 0, 0)], [0.42, Vector3(0.2, 0, 0)], [0.9, Vector3(0.02, 0, 0)]],
		"thigh.l": [[0.0, Vector3(-0.08, 0, 0.03)], [0.42, Vector3(-0.35, 0, 0.05)], [0.9, Vector3(-0.08, 0, 0.03)]],
		"shin.l": [[0.0, Vector3(0.15, 0, 0)], [0.42, Vector3(0.35, 0, 0)], [0.9, Vector3(0.15, 0, 0)]],
	}


## Death: collapse backwards onto the ground; lie = the end pose held (tiny twitch).
func _death(lie: bool) -> Dictionary:
	if lie:
		return {
			"@hips": [[0.0, Vector3(0, -0.85, -0.45)]], "hips": [[0.0, Vector3(-1.5, 0, 0.1)]],
			"thigh.l": [[0.0, Vector3(-0.15, 0, 0.25)]], "shin.l": [[0.0, Vector3(0.3, 0, 0)]],
			"thigh.r": [[0.0, Vector3(-0.35, 0, -0.15)]], "shin.r": [[0.0, Vector3(0.6, 0, 0)]],
			"upperarm.l": [[0.0, Vector3(-0.2, 0, 1.2)]], "upperarm.r": [[0.0, Vector3(-0.4, 0, -1.0)]],
			"forearm.l": [[0.0, Vector3(-0.4, 0, 0)]], "forearm.r": [[0.0, Vector3(-0.8, 0, 0)]],
			"chest": [[0.0, Vector3(0.05, 0, 0)]],
			"head": [[0.0, Vector3(0.3, 0.4, 0)], [1.0, Vector3(0.3, 0.5, 0)], [2.0, Vector3(0.3, 0.4, 0)]],
		}
	return {
		"@hips": [[0.0, Vector3(0, -0.015, 0)], [0.3, Vector3(0, -0.25, -0.1)], [0.7, Vector3(0, -0.78, -0.4)], [1.0, Vector3(0, -0.85, -0.45)]],
		"hips": [[0.0, Vector3(0, 0, 0)], [0.3, Vector3(-0.3, 0, 0)], [0.7, Vector3(-1.25, 0, 0.1)], [1.0, Vector3(-1.5, 0, 0.1)]],
		"thigh.l": [[0.0, Vector3(-0.08, 0, 0.03)], [0.3, Vector3(-0.7, 0, 0.1)], [0.7, Vector3(-0.3, 0, 0.2)], [1.0, Vector3(-0.15, 0, 0.25)]],
		"shin.l": [[0.0, Vector3(0.15, 0, 0)], [0.3, Vector3(1.1, 0, 0)], [0.7, Vector3(0.5, 0, 0)], [1.0, Vector3(0.3, 0, 0)]],
		"thigh.r": [[0.0, Vector3(-0.08, 0, -0.03)], [0.3, Vector3(-0.8, 0, -0.1)], [0.7, Vector3(-0.5, 0, -0.15)], [1.0, Vector3(-0.35, 0, -0.15)]],
		"shin.r": [[0.0, Vector3(0.15, 0, 0)], [0.3, Vector3(1.2, 0, 0)], [0.7, Vector3(0.8, 0, 0)], [1.0, Vector3(0.6, 0, 0)]],
		"upperarm.l": [[0.0, Vector3(-0.05, 0, 0.12)], [0.3, Vector3(-0.9, 0, 0.6)], [0.7, Vector3(-0.4, 0, 1.1)], [1.0, Vector3(-0.2, 0, 1.2)]],
		"upperarm.r": [[0.0, Vector3(-0.3, 0, -0.12)], [0.3, Vector3(-1.0, 0, -0.5)], [0.7, Vector3(-0.6, 0, -0.9)], [1.0, Vector3(-0.4, 0, -1.0)]],
		"forearm.l": [[0.0, Vector3(-0.25, 0, 0)], [1.0, Vector3(-0.4, 0, 0)]], "forearm.r": [[0.0, Vector3(-0.35, 0, 0)], [1.0, Vector3(-0.8, 0, 0)]],
		"chest": [[0.0, Vector3(0.02, 0, 0)], [0.3, Vector3(0.35, 0, 0)], [1.0, Vector3(0.05, 0, 0)]],
		"head": [[0.0, Vector3(0, 0, 0)], [0.3, Vector3(0.4, 0, 0)], [0.75, Vector3(-0.5, 0.2, 0)], [1.0, Vector3(0.3, 0.4, 0)]],
	}


## Animation with a rotation track for EVERY bone (rest key when not animated: deterministic blending) and a
## position track for the hips ("@hips" offsets over the rest position).
func _anim(length: float, loop: bool, keys: Dictionary) -> Animation:
	var a: Animation = Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for d: Array in BONES:
		var bone: String = d[0]
		var tr2: int = a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(tr2, NodePath("Rig/Skeleton3D:" + bone))
		var ks: Array = keys.get(bone, [[0.0, Vector3.ZERO]])
		for k: Array in ks:
			a.rotation_track_insert_key(tr2, float(k[0]), Quaternion.from_euler(k[1]))
	var pt: int = a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(pt, NodePath("Rig/Skeleton3D:hips"))
	var rest: Vector3 = BONES[_bi["hips"]][2]
	for k: Array in keys.get("@hips", [[0.0, Vector3.ZERO]]):
		a.position_track_insert_key(pt, float(k[0]), rest + (k[1] as Vector3))
	return a
