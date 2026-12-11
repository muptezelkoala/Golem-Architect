extends SceneTree
## Modular procedural skeleton warriors (Aşama 23.5 base, 23.6 variants, Aşama 23.7 modular), reproducible (no
## randomness, own hash):  godot --headless --path godot -s "$PWD/tools/art/make_skeleton.gd"
## -> godot/assets/gen/models/enemy_<look>.scn (texture embedded, mipmapped). ONE humanoid rig and ONE clip set for
## every look; a look (SPECS) only changes: bone age / colour, cloth colour, helmet, chest armour, pauldrons, cloak
## / robe / rags, weapon (right hand), off-hand (shield, dagger, bow), back item (quiver, banner) and posture (lean).
## Height is per look in data/art/enemies.json (instance scale). Sim types (oynanış değerleri aynı):
##   minion = Soldier (rusty armour + shield + sword), rogue = Rogue (hood + two daggers, leaning), warrior = Brute
##   (big, heavy armour, two-handed weapon), mage = Acolyte (robe + staff); future looks (model sheet only): Risen,
##   Bone Archer, Shieldbearer, Legion Captain, Bone Hound (own four-legged rig + idle / walk / bite clips).
## Eye balls use the U_EYE atlas column: the enemy shaders glow them in the type's rank colour (enemy_common eye_u).
## Realistic proportions: 1.80 m, head ~1/7.5 of the height. Rigid pieces, every vertex weighted 1.0 to one bone.
## Clips with KayKit names (drop-in for SkeletonKit / data/art/view.json): Idle, Walking_D_Skeletons,
## 1H_Melee_Attack_Chop, 2H_Melee_Attack_Chop, Spellcast_Shoot, Hit_A, Death_A, Lie_Idle, Jump_Idle,
## Spawn_Ground_Skeletons. Model faces +Z; right side is -X.

const OUT: String = "res://assets/gen/models/enemy_%s.scn"
const TEX: int = 256
# Atlas columns (u): bone, socket (dark), eye (glow, shader eye_u 0.755..0.805), metal (armour), cloth / leather.
const U_BONE: Vector2 = Vector2(0.0, 0.64)
const U_SOCKET: Vector2 = Vector2(0.68, 0.73)
const U_EYE: Vector2 = Vector2(0.765, 0.795)
const U_METAL: Vector2 = Vector2(0.83, 0.87)
const U_RUST: Vector2 = Vector2(0.91, 0.99)

## Looks (Aşama 23.9: 8 per sim type): id, age (bone: 0 bleached, 1 yellowed, 2 dark, 3 blackened), moss, cloth,
## skull (0 round, 1 long, 2 heavy brow), build (thin / big), damage (jaw / ribs / arm), helmet, chest, pauldrons,
## armband (cloth / metal), tabard (legion: emblem), cloak, weapon, offhand, back, lean (radians, forward).
## Type identity: minion = soldier (one-hand weapon + shield), rogue = hooded, leaning, daggers, warrior = big
## two-hand weapon + heavy armour, mage = robe + staff.
const SPECS: Array = [
	{"id": "minion_v1", "helmet": "cap", "chest": "plate", "pauldrons": "", "cloak": "", "weapon": "sword", "offhand": "round", "back": "", "lean": 0, "age": 1, "cloth": "#5a4636"},
	{"id": "minion_v2", "helmet": "bascinet", "chest": "plate", "pauldrons": "round", "cloak": "", "weapon": "sword", "offhand": "kite", "back": "", "lean": 0, "age": 1, "cloth": "#5a4636"},
	{"id": "minion_v3", "helmet": "cap", "chest": "belt", "pauldrons": "", "cloak": "", "weapon": "axe", "offhand": "round", "back": "", "lean": 0, "skull": 1, "tabard": "legion", "age": 0, "cloth": "#3c3438"},
	{"id": "minion_v4", "helmet": "", "chest": "rags", "pauldrons": "", "cloak": "", "weapon": "mace", "offhand": "broken", "back": "", "lean": 0.08, "build": "thin", "damage": "jaw", "age": 2, "cloth": "#4a4e5c"},
	{"id": "minion_v5", "helmet": "bascinet", "chest": "plate", "pauldrons": "", "cloak": "", "weapon": "spear", "offhand": "round", "back": "", "lean": 0, "skull": 2, "armband": "cloth", "age": 1, "cloth": "#5a2e2a"},
	{"id": "minion_v6", "helmet": "great", "chest": "plate", "pauldrons": "", "cloak": "", "weapon": "sword_broken", "offhand": "tower", "back": "", "lean": 0, "tabard": "legion", "age": 3, "cloth": "#3c3438"},
	{"id": "minion_v7", "helmet": "cap", "chest": "belt", "pauldrons": "", "cloak": "", "weapon": "axe", "offhand": "", "back": "", "lean": 0.1, "build": "thin", "damage": "ribs", "moss": true, "age": 2, "cloth": "#454a3a"},
	{"id": "minion_v8", "helmet": "horned", "chest": "plate", "pauldrons": "round", "cloak": "", "weapon": "mace", "offhand": "kite", "back": "", "lean": 0, "build": "big", "armband": "metal", "age": 0, "cloth": "#5a4636"},
	{"id": "rogue_v1", "helmet": "hood", "chest": "belt", "pauldrons": "", "cloak": "cape_short", "weapon": "dagger", "offhand": "dagger", "back": "", "lean": 0.25, "age": 1, "cloth": "#4a4e5c"},
	{"id": "rogue_v2", "helmet": "cowl", "chest": "rags", "pauldrons": "", "cloak": "cape", "weapon": "kris", "offhand": "dagger", "back": "", "lean": 0.3, "build": "thin", "age": 2, "cloth": "#454a3a"},
	{"id": "rogue_v3", "helmet": "", "chest": "belt", "pauldrons": "", "cloak": "", "weapon": "dagger", "offhand": "kris", "back": "", "lean": 0.22, "skull": 1, "armband": "cloth", "age": 0, "cloth": "#5a2e2a"},
	{"id": "rogue_v4", "helmet": "hood", "chest": "belt", "pauldrons": "", "cloak": "cape_short", "weapon": "kris", "offhand": "kris", "back": "", "lean": 0.28, "damage": "jaw", "age": 3, "cloth": "#3c3438"},
	{"id": "rogue_v5", "helmet": "cowl", "chest": "rags", "pauldrons": "", "cloak": "", "weapon": "dagger", "offhand": "", "back": "", "lean": 0.32, "build": "thin", "damage": "arm", "age": 1, "cloth": "#4a4e5c"},
	{"id": "rogue_v6", "helmet": "hood", "chest": "belt", "pauldrons": "", "cloak": "cape", "weapon": "axe", "offhand": "dagger", "back": "", "lean": 0.2, "skull": 2, "armband": "metal", "age": 2, "cloth": "#4e3a4c"},
	{"id": "rogue_v7", "helmet": "", "chest": "rags", "pauldrons": "", "cloak": "cape_short", "weapon": "kris", "offhand": "dagger", "back": "", "lean": 0.26, "damage": "ribs", "moss": true, "age": 1, "cloth": "#454a3a"},
	{"id": "rogue_v8", "helmet": "cowl", "chest": "belt", "pauldrons": "", "cloak": "", "weapon": "dagger", "offhand": "dagger", "back": "", "lean": 0.24, "tabard": "legion", "age": 0, "cloth": "#3c3438"},
	{"id": "warrior_v1", "helmet": "bascinet", "chest": "heavy", "pauldrons": "round", "cloak": "", "weapon": "greataxe", "offhand": "", "back": "", "lean": 0.08, "age": 1, "cloth": "#5a4636"},
	{"id": "warrior_v2", "helmet": "horned", "chest": "heavy", "pauldrons": "spiked", "cloak": "", "weapon": "maul", "offhand": "", "back": "", "lean": 0.06, "skull": 2, "build": "big", "tabard": "legion", "age": 3, "cloth": "#3c3438"},
	{"id": "warrior_v3", "helmet": "great", "chest": "heavy", "pauldrons": "round", "cloak": "cape_short", "weapon": "greatsword", "offhand": "", "back": "", "lean": 0.05, "age": 1, "cloth": "#5a2e2a"},
	{"id": "warrior_v4", "helmet": "", "chest": "heavy", "pauldrons": "spiked", "cloak": "", "weapon": "greataxe", "offhand": "", "back": "", "lean": 0.1, "build": "big", "damage": "jaw", "moss": true, "age": 2, "cloth": "#454a3a"},
	{"id": "warrior_v5", "helmet": "great", "chest": "plate", "pauldrons": "round", "cloak": "", "weapon": "maul", "offhand": "", "back": "", "lean": 0.04, "armband": "metal", "age": 0, "cloth": "#4a4e5c"},
	{"id": "warrior_v6", "helmet": "crested", "chest": "heavy", "pauldrons": "round", "cloak": "cape", "weapon": "greatsword", "offhand": "", "back": "", "lean": 0.06, "skull": 1, "age": 2, "cloth": "#5a4636"},
	{"id": "warrior_v7", "helmet": "horned", "chest": "plate", "pauldrons": "spiked", "cloak": "", "weapon": "greataxe", "offhand": "", "back": "", "lean": 0.12, "build": "big", "damage": "ribs", "age": 3, "cloth": "#5a2e2a"},
	{"id": "warrior_v8", "helmet": "bascinet", "chest": "heavy", "pauldrons": "", "cloak": "", "weapon": "maul", "offhand": "", "back": "", "lean": 0.07, "armband": "cloth", "tabard": "legion", "age": 1, "cloth": "#3c3438"},
	{"id": "mage_v1", "helmet": "hood", "chest": "robe", "pauldrons": "", "cloak": "", "weapon": "staff_skull", "offhand": "", "back": "", "lean": 0.06, "age": 1, "cloth": "#4e3a4c"},
	{"id": "mage_v2", "helmet": "cowl", "chest": "robe", "pauldrons": "", "cloak": "", "weapon": "staff_crystal", "offhand": "", "back": "", "lean": 0.04, "skull": 1, "tabard": "legion", "age": 2, "cloth": "#3c3438"},
	{"id": "mage_v3", "helmet": "circlet", "chest": "robe", "pauldrons": "", "cloak": "cape", "weapon": "staff_crook", "offhand": "", "back": "", "lean": 0.08, "age": 0, "cloth": "#5a2e2a"},
	{"id": "mage_v4", "helmet": "hood", "chest": "robe", "pauldrons": "", "cloak": "", "weapon": "staff_crystal", "offhand": "", "back": "", "lean": 0.1, "build": "thin", "damage": "jaw", "age": 3, "cloth": "#4e3a4c"},
	{"id": "mage_v5", "helmet": "", "chest": "robe", "pauldrons": "", "cloak": "", "weapon": "staff_skull", "offhand": "", "back": "", "lean": 0.12, "skull": 2, "armband": "cloth", "moss": true, "age": 2, "cloth": "#454a3a"},
	{"id": "mage_v6", "helmet": "cowl", "chest": "robe", "pauldrons": "", "cloak": "cape_short", "weapon": "staff_crook", "offhand": "", "back": "", "lean": 0.06, "damage": "arm", "age": 1, "cloth": "#4a4e5c"},
	{"id": "mage_v7", "helmet": "circlet", "chest": "robe", "pauldrons": "spiked", "cloak": "", "weapon": "staff_skull", "offhand": "", "back": "", "lean": 0.03, "skull": 1, "age": 0, "cloth": "#3c3438"},
	{"id": "mage_v8", "helmet": "hood", "chest": "robe", "pauldrons": "", "cloak": "", "weapon": "staff_crystal", "offhand": "", "back": "", "lean": 0.09, "build": "thin", "tabard": "legion", "age": 2, "cloth": "#5a2e2a"},
	{"id": "risen_v1", "age": 1, "cloth": "#5a4636", "helmet": "", "chest": "rags", "pauldrons": "", "cloak": "", "weapon": "", "offhand": "", "back": "", "lean": 0.18},
	{"id": "archer_v1", "age": 1, "cloth": "#4a4e5c", "helmet": "hood", "chest": "belt", "pauldrons": "", "cloak": "", "weapon": "", "offhand": "bow", "back": "quiver", "lean": 0.05},
	{"id": "shieldbearer_v1", "age": 1, "cloth": "#5a4636", "helmet": "bascinet", "chest": "plate", "pauldrons": "round", "cloak": "", "weapon": "spear", "offhand": "tower", "back": "", "lean": 0.0},
	{"id": "captain_v1", "age": 1, "cloth": "#5a2e2a", "helmet": "crested", "chest": "heavy", "pauldrons": "round", "cloak": "cape", "weapon": "sword", "offhand": "", "back": "banner", "lean": 0.0},
	{"id": "hound_v1", "age": 1, "cloth": "#5a4636", "rig": "quad"},
]

var _spec: Dictionary = {}
var _bones: Array = []
var _tris: Dictionary = {}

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


# Bone Hound (four-legged, model sheet only): name, parent, local rest offset. Body along +Z.
const HOUND_BONES: Array = [
	["root", "", Vector3(0, 0, 0)],
	["hips", "root", Vector3(0, 0.62, -0.32)],
	["spine", "hips", Vector3(0, 0.03, 0.26)],
	["chest", "spine", Vector3(0, 0.02, 0.28)],
	["neck", "chest", Vector3(0, 0.1, 0.14)],
	["head", "neck", Vector3(0, 0.1, 0.12)],
	["thigh.bl", "hips", Vector3(0.1, -0.03, 0.0)],
	["shin.bl", "thigh.bl", Vector3(0, -0.28, 0.06)],
	["foot.bl", "shin.bl", Vector3(0, -0.3, -0.06)],
	["thigh.br", "hips", Vector3(-0.1, -0.03, 0.0)],
	["shin.br", "thigh.br", Vector3(0, -0.28, 0.06)],
	["foot.br", "shin.br", Vector3(0, -0.3, -0.06)],
	["upper.fl", "chest", Vector3(0.11, -0.06, 0.04)],
	["lower.fl", "upper.fl", Vector3(0, -0.28, -0.02)],
	["paw.fl", "lower.fl", Vector3(0, -0.28, 0.02)],
	["upper.fr", "chest", Vector3(-0.11, -0.06, 0.04)],
	["lower.fr", "upper.fr", Vector3(0, -0.28, -0.02)],
	["paw.fr", "lower.fr", Vector3(0, -0.28, 0.02)],
	["tail1", "hips", Vector3(0, 0.03, -0.1)],
	["tail2", "tail1", Vector3(0, 0.0, -0.24)],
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
	var only: String = ""
	for a: String in OS.get_cmdline_user_args():
		only = a
	for spec: Dictionary in SPECS:
		if only != "" and not str(spec["id"]).begins_with(only):
			continue
		_spec = spec
		_bones = HOUND_BONES if spec.get("rig", "") == "quad" else BONES
		_v = PackedVector3Array()
		_n = PackedVector3Array()
		_uv = PackedVector2Array()
		_b = PackedInt32Array()
		_w = PackedFloat32Array()
		_i = PackedInt32Array()
		_bi.clear()
		_glob.clear()
		_make()
	quit()


func _make() -> void:
	for k: int in _bones.size():
		var d: Array = _bones[k]
		_bi[d[0]] = k
		_glob[d[0]] = (_glob[d[1]] if d[1] != "" else Vector3.ZERO) + (d[2] as Vector3)
	if _spec.get("rig", "") == "quad":
		_build_hound()
	else:
		_build_mesh()
	var root: Node3D = Node3D.new()
	root.name = "enemy_" + str(_spec["id"])
	var rig: Node3D = Node3D.new()
	rig.name = "Rig"
	root.add_child(rig)
	var skel: Skeleton3D = Skeleton3D.new()
	skel.name = "Skeleton3D"
	rig.add_child(skel)
	var skin: Skin = Skin.new()
	for k: int in _bones.size():
		var d: Array = _bones[k]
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
	for c: Array in (_hound_clips() if _spec.get("rig", "") == "quad" else _clips()):
		lib.add_animation(c[0], _anim(c[1], c[2], c[3]))
	player.add_animation_library("", lib)
	for n: Node in [rig, skel, mi, player]:
		n.owner = root
	var ps: PackedScene = PackedScene.new()
	ps.pack(root)
	var path: String = OUT % str(_spec["id"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var err: int = ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	print("make_skeleton: %s err=%d triangles=%d vertices=%d bones=%d clips=%d" % [path, err, _i.size() / 3, _v.size(), _bones.size(), lib.get_animation_list().size()])
	_tris[_spec["id"]] = _i.size() / 3
	var f: FileAccess = FileAccess.open("res://assets/gen/models/enemies_stats.json", FileAccess.READ)
	var all: Dictionary = (JSON.parse_string(f.get_as_text()) as Dictionary) if f != null else {}
	if f != null:
		f.close()
	all[_spec["id"]] = _i.size() / 3
	var keys: Array = all.keys()
	keys.sort()
	var sorted: Dictionary = {}
	for k2: String in keys:
		sorted[k2] = all[k2]
	f = FileAccess.open("res://assets/gen/models/enemies_stats.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(sorted, "  ", false) + "\n")
	f.close()
	root.free()


# --- mesh -------------------------------------------------------------------------------------------------

func _p(bone: String, off: Vector3) -> Vector3:
	return (_glob[bone] as Vector3) + off


func _vert(p: Vector3, n: Vector3, uv: Vector2, bone: String) -> int:
	# Build (Aşama 23.9): thin / normal / big = width factor on x / z around the body axis.
	var w: float = float({"thin": 0.86, "big": 1.16}.get(str(_spec.get("build", "")), 1.0))
	if w != 1.0:
		p = Vector3(p.x * w, p.y, p.z * w)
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
	var dmg: String = str(_spec.get("damage", ""))
	# Skull variant (Aşama 23.9): 0 round, 1 long (tall cranium), 2 heavy brow.
	var sk: int = int(_spec.get("skull", 0))
	_ball(hc + Vector3(0, 0.015 * float(sk == 1), -0.01 * float(sk == 1)), Vector3(0.088, 0.105 + 0.025 * float(sk == 1), 0.105 + 0.015 * float(sk == 1)), 12, 8, "head", U_BONE)
	if sk == 2:
		_box(hc + Vector3(0, 0.035, 0.085), Basis(Vector3(0.09, 0, 0), Vector3(0, 0.018, 0), Vector3(0, 0, 0.02)), "head", U_BONE)
	_ball(_p("head", Vector3(0, 0.035, 0.06)), Vector3(0.065, 0.045, 0.06), 8, 5, "head", U_BONE)
	# Lower jaw (missing on a "jaw" damaged look).
	if dmg != "jaw":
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
		if dmg == "ribs" and (k == 2 or k == 3):
			continue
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
		_legs_of(side, sx)
		# Missing left forearm + hand ("arm" damage): stump only.
		if dmg == "arm" and side == "l":
			continue
		var e: Vector3 = _p("forearm." + side, Vector3.ZERO)
		var wr: Vector3 = _p("hand." + side, Vector3.ZERO)
		_sweep([e + Vector3(0.012 * sx, -0.02, 0.005), wr + Vector3(0.015 * sx, 0.01, 0.005)], [0.011, 0.012], 5, "forearm." + side, false, U_BONE)
		_sweep([e + Vector3(-0.008 * sx, -0.02, -0.005), wr + Vector3(-0.01 * sx, 0.01, -0.005)], [0.012, 0.009], 5, "forearm." + side, false, U_BONE)
		_box(wr + Vector3(0, -0.045, 0.005), Basis(Vector3(0.055, 0, 0), Vector3(0, 0.07, 0), Vector3(0, 0, 0.02)), "hand." + side, U_BONE)
		for f: int in 4:
			var fx: float = (float(f) - 1.5) * 0.014
			_sweep([wr + Vector3(fx, -0.08, 0.008), wr + Vector3(fx, -0.13, 0.03)], [0.0055, 0.004], 4, "hand." + side, false, U_BONE)
	_gear()
	_lean()


## Legs of one side (split out so a damaged arm can skip its forearm without losing the leg).
func _legs_of(side: String, sx: float) -> void:
	if true:
		_long_bone(_p("thigh." + side, Vector3.ZERO), _p("shin." + side, Vector3.ZERO), 0.024, "thigh." + side, 1.8)
		var kn: Vector3 = _p("shin." + side, Vector3.ZERO)
		var an: Vector3 = _p("foot." + side, Vector3.ZERO)
		_long_bone(kn + Vector3(-0.005 * sx, -0.01, 0.005), an + Vector3(-0.005 * sx, 0.02, 0.0), 0.019, "shin." + side, 1.8)
		_sweep([kn + Vector3(0.02 * sx, -0.04, -0.01), an + Vector3(0.022 * sx, 0.03, -0.01)], [0.008, 0.007], 4, "shin." + side, false, U_BONE)
		_ball(kn + Vector3(0, 0.0, 0.03), Vector3(0.025, 0.028, 0.015), 5, 3, "shin." + side, U_BONE)
		_box(an + Vector3(0, -0.03, 0.06), Basis(Vector3(0.07, 0, 0), Vector3(0, 0.04, 0), Vector3(0, 0, 0.19)), "foot." + side, U_BONE)
		_ball(an + Vector3(0, -0.02, -0.03), Vector3(0.03, 0.03, 0.035), 5, 3, "foot." + side, U_BONE)


## Look gear from the spec: helmet, chest, pauldrons, cloak, weapon (right hand), off-hand, back item; then posture.
func _gear() -> void:
	_helmet(str(_spec.get("helmet", "")))
	_chest(str(_spec.get("chest", "")))
	_pauldrons(str(_spec.get("pauldrons", "")))
	_cloak(str(_spec.get("cloak", "")))
	_weapon(str(_spec.get("weapon", "")))
	_offhand(str(_spec.get("offhand", "")))
	_back(str(_spec.get("back", "")))
	_armband(str(_spec.get("armband", "")))
	_tabard(str(_spec.get("tabard", "")))


## Forward lean (rogue crouch etc.): upper-body vertices rotate about the spine joint (bones keep their rest; the
## clips animate on top). Legs and hips stay.
func _lean() -> void:
	var a: float = float(_spec.get("lean", 0.0))
	if a == 0.0:
		return
	var upper: Array = ["chest", "neck", "head", "upperarm.l", "forearm.l", "hand.l", "upperarm.r", "forearm.r", "hand.r", "handslot.r"]
	var ids: Dictionary = {}
	for n: String in upper:
		ids[_bi[n]] = true
	var piv: Vector3 = _glob["spine"]
	var rot: Basis = Basis(Vector3.RIGHT, a)
	for i: int in _v.size():
		if ids.has(_b[i * 4]):
			_v[i] = piv + rot * (_v[i] - piv)
			_n[i] = rot * _n[i]


func _helmet(kind: String) -> void:
	var hc: Vector3 = _p("head", Vector3(0, 0.11, 0.01))
	match kind:
		"cap":
			_ball(hc + Vector3(0, 0.045, -0.01), Vector3(0.098, 0.075, 0.112), 10, 4, "head", U_METAL)
		"bascinet", "horned", "crested":
			_ball(hc + Vector3(0, 0.035, -0.008), Vector3(0.1, 0.095, 0.115), 10, 5, "head", U_METAL)
			_box(hc + Vector3(0, 0.0, 0.112), Basis(Vector3(0.018, 0, 0), Vector3(0, 0.08, 0), Vector3(0, 0, 0.01)), "head", U_METAL)
			if kind == "horned":
				for s: float in [-1.0, 1.0]:
					_sweep([hc + Vector3(0.09 * s, 0.06, 0.0), hc + Vector3(0.17 * s, 0.1, 0.02), hc + Vector3(0.2 * s, 0.2, 0.05)], [0.028, 0.02, 0.004], 5, "head", false, U_BONE)
			if kind == "crested":
				_box(hc + Vector3(0, 0.14, -0.01), Basis(Vector3(0.02, 0, 0), Vector3(0, 0.07, 0), Vector3(0, 0, 0.24)), "head", U_RUST)
		"great":
			# Closed bucket helm with a glowing eye slit (readability: the eyes still show).
			_sweep([hc + Vector3(0, -0.085, 0), hc + Vector3(0, 0.08, 0), hc + Vector3(0, 0.12, 0)], [0.118, 0.12, 0.09], 10, "head", false, U_METAL)
			_box(hc + Vector3(0, 0.005, 0.117), Basis(Vector3(0.12, 0, 0), Vector3(0, 0.014, 0), Vector3(0, 0, 0.01)), "head", U_EYE)
			_box(hc + Vector3(0, -0.04, 0.117), Basis(Vector3(0.012, 0, 0), Vector3(0, 0.07, 0), Vector3(0, 0, 0.012)), "head", U_METAL)
		"hood", "cowl":
			var h2: Vector3 = _p("head", Vector3(0, 0.12, -0.005))
			_sweep([h2 + Vector3(0, -0.07, -0.04), h2 + Vector3(0, 0.05, -0.03), h2 + Vector3(0, 0.13, -0.07)], [0.135, 0.125, 0.03], 9, "head", false, U_RUST)
			# Hood brim over the face (shadowed opening).
			_sweep([h2 + Vector3(-0.12, -0.02, 0.07), h2 + Vector3(0, 0.07, 0.11), h2 + Vector3(0.12, -0.02, 0.07)], [0.02, 0.025, 0.02], 5, "head", false, U_RUST)
			if kind == "cowl":
				_box(hc + Vector3(0, -0.06, 0.08), Basis(Vector3(0.17, 0, 0), Vector3(0, 0.08, 0), Vector3(0, 0, 0.05)), "head", U_RUST)
		"circlet":
			var ring: Array = []
			var radii: Array = []
			for j: int in 10:
				var a: float = TAU * float(j) / 10.0
				ring.append(hc + Vector3(cos(a) * 0.093, 0.045 + (0.02 if j == 2 else 0.0), sin(a) * 0.1))
				radii.append(0.008)
			_sweep(ring, radii, 4, "head", true, U_METAL)


func _chest(kind: String) -> void:
	match kind:
		"plate", "heavy":
			var big: float = 1.18 if kind == "heavy" else 1.0
			_ball(_p("chest", Vector3(0, 0.08, 0.03)), Vector3(0.16, 0.17, 0.11) * big, 8, 5, "chest", U_METAL)
			_box(_p("hips", Vector3(0, 0.03, 0)), Basis(Vector3(0.27 * big, 0, 0), Vector3(0, 0.05, 0), Vector3(0, 0, 0.18 * big)), "hips", U_RUST)
			if kind == "heavy":
				# Fauld (plate skirt) and greaves.
				_sweep([_p("hips", Vector3(0, 0.02, 0)), _p("hips", Vector3(0, -0.16, 0))], [0.17, 0.2], 8, "hips", false, U_METAL)
				for side: String in ["l", "r"]:
					var kn: Vector3 = _p("shin." + side, Vector3.ZERO)
					_box(kn + Vector3(0, -0.17, 0.03), Basis(Vector3(0.075, 0, 0), Vector3(0, 0.26, 0), Vector3(0, 0, 0.07)), "shin." + side, U_METAL)
					_box(_p("forearm." + side, Vector3(0, -0.13, 0)), Basis(Vector3(0.06, 0, 0), Vector3(0, 0.18, 0), Vector3(0, 0, 0.06)), "forearm." + side, U_METAL)
		"belt":
			_box(_p("hips", Vector3(0, 0.03, 0)), Basis(Vector3(0.26, 0, 0), Vector3(0, 0.045, 0), Vector3(0, 0, 0.17)), "hips", U_RUST)
			_box(_p("chest", Vector3(0.0, 0.05, 0.0)), Basis(Vector3(0.03, 0, 0), Vector3(0, 0.42, 0), Vector3(0, 0, 0.2)).rotated(Vector3.BACK, 0.7), "chest", U_RUST)
		"rags":
			for k: int in 6:
				var a: float = TAU * float(k) / 6.0 + 0.3
				var ln: float = 0.22 + 0.14 * _h(k, 5, 77)
				var c: Vector3 = _p("hips", Vector3(cos(a) * 0.13, -ln * 0.5 + 0.03, sin(a) * 0.09))
				_box(c, Basis(Vector3(-sin(a) * 0.08, 0, cos(a) * 0.08), Vector3(0, ln, 0), Vector3(cos(a) * 0.008, 0, sin(a) * 0.008)), "hips", U_RUST)
			_box(_p("chest", Vector3(0.03, 0.02, 0.0)), Basis(Vector3(0.025, 0, 0), Vector3(0, 0.36, 0), Vector3(0, 0, 0.19)).rotated(Vector3.BACK, -0.6), "chest", U_RUST)
		"robe":
			# Long robe: cone from the chest to the ankles (hips bone; legs swing inside), open collar.
			var path: Array = []
			var radii: Array = []
			for j: int in 6:
				var t: float = float(j) / 5.0
				path.append(Vector3(0, lerpf(1.42, 0.1, t), lerpf(0.0, -0.02, t)))
				radii.append(lerpf(0.15, 0.31, pow(t, 0.8)))
			_sweep(path, radii, 10, "hips", false, U_RUST)
			_sweep([_p("chest", Vector3(0, 0.2, -0.02)), _p("chest", Vector3(0, 0.25, -0.02))], [0.16, 0.13], 10, "chest", false, U_RUST)
			for side: String in ["l", "r"]:
				var sh: Vector3 = _p("upperarm." + side, Vector3.ZERO)
				_sweep([sh + Vector3(0, 0.02, 0), sh + Vector3(0, -0.28, 0), _p("forearm." + side, Vector3(0, -0.2, 0))], [0.07, 0.075, 0.1], 7, "upperarm." + side, false, U_RUST)


func _pauldrons(kind: String) -> void:
	if kind == "":
		return
	for side: String in ["l", "r"]:
		var sx: float = 1.0 if side == "l" else -1.0
		_ball(_p("upperarm." + side, Vector3(0, 0.01, 0)), Vector3(0.075, 0.05, 0.08), 7, 4, "upperarm." + side, U_METAL)
		if kind == "spiked":
			for k: int in 2:
				var o: Vector3 = _p("upperarm." + side, Vector3(0.03 * sx, 0.05, (float(k) - 0.5) * 0.06))
				_sweep([o, o + Vector3(0.05 * sx, 0.1, 0)], [0.018, 0.002], 4, "upperarm." + side, false, U_METAL)


## Arm band on the right upper arm (cloth or metal ring).
func _armband(kind: String) -> void:
	if kind == "":
		return
	var a: Vector3 = _p("upperarm.r", Vector3(0, -0.12, 0))
	var path: Array = []
	for j: int in 8:
		var t: float = TAU * float(j) / 8.0
		path.append(a + Vector3(cos(t) * 0.03, 0.0, sin(t) * 0.03))
	_sweep(path, [0.012, 0.012, 0.012, 0.012, 0.012, 0.012, 0.012, 0.012], 4, "upperarm.r", true, U_METAL if kind == "metal" else U_RUST)


## Legion tabard: front + back cloth panel from the chest to the knees, emblem (metal diamond + bar) on the front.
func _tabard(kind: String) -> void:
	if kind == "":
		return
	var top: Vector3 = _p("chest", Vector3(0, 0.12, 0))
	for s2: float in [1.0, -1.0]:
		var z: float = 0.105 * s2
		_box(Vector3(0, 1.12, z), Basis(Vector3(0.13, 0, 0), Vector3(0, 0.48, 0), Vector3(0, 0, 0.01)), "chest" if s2 > 0.0 else "spine", U_RUST)
	_box(Vector3(0, 1.3, 0.118), Basis(Vector3(0.035, 0.035, 0), Vector3(-0.035, 0.035, 0), Vector3(0, 0, 0.006)), "chest", U_METAL)
	_box(Vector3(0, 1.22, 0.118), Basis(Vector3(0.008, 0, 0), Vector3(0, 0.08, 0), Vector3(0, 0, 0.006)), "chest", U_METAL)
	_box(top + Vector3(0, -0.02, 0.0), Basis(Vector3(0.12, 0, 0), Vector3(0, 0.02, 0), Vector3(0, 0, 0.1)), "chest", U_RUST)


func _cloak(kind: String) -> void:
	if kind == "":
		return
	var nk: Vector3 = _p("chest", Vector3(0, 0.15, -0.09))
	for k: int in 5:
		var x: float = (float(k) - 2.0) * 0.07
		var ln: float = (0.55 if kind == "cape" else 0.32) + 0.25 * _h(k, 3, 91)
		_box(nk + Vector3(x, -ln * 0.5, -0.02 - 0.01 * absf(x) * 10.0), Basis(Vector3(0.075, 0, 0), Vector3(0, ln, 0), Vector3(0, 0, 0.008)), "chest", U_RUST)


## Right-hand weapon; g = grip, d = blade direction (forward, slightly down at rest).
func _weapon(kind: String) -> void:
	var g: Vector3 = _p("hand.r", Vector3(0, -0.085, 0.03))
	var d: Vector3 = Vector3(0, -0.3, 1.0).normalized()
	var sa: Vector3 = Vector3(1, 0, 0)
	var flat: Vector3 = d.cross(sa).normalized()
	var up: Vector3 = Vector3(0, 1, 0.18).normalized()
	match kind:
		"sword", "sword_broken":
			var bl: float = 0.68 if kind == "sword" else 0.38
			_box(g + d * (0.11 + bl * 0.5), Basis(sa * 0.012, flat * 0.048, d * bl), "hand.r", U_RUST)
			_box(g + d * 0.1, Basis(sa * 0.025, flat * 0.16, d * 0.025), "hand.r", U_RUST)
			_box(g + d * 0.02, Basis(sa * 0.022, flat * 0.022, d * 0.14), "hand.r", U_SOCKET)
			_ball(g - d * 0.06, Vector3.ONE * 0.02, 5, 3, "hand.r", U_RUST)
		"dagger", "kris":
			_blade_short(g, d, sa, flat, "hand.r", kind == "kris")
		"axe":
			_box(g + d * 0.22, Basis(sa * 0.018, flat * 0.018, d * 0.55), "hand.r", U_SOCKET)
			_box(g + d * 0.46 + flat * 0.07, Basis(sa * 0.01, flat * 0.13, d * 0.16), "hand.r", U_METAL)
		"mace":
			_box(g + d * 0.2, Basis(sa * 0.02, flat * 0.02, d * 0.5), "hand.r", U_SOCKET)
			_ball(g + d * 0.47, Vector3.ONE * 0.065, 6, 4, "hand.r", U_METAL)
			for k3: int in 4:
				var a3: float = TAU * float(k3) / 4.0
				_ball(g + d * 0.47 + (sa * cos(a3) + flat * sin(a3)) * 0.065, Vector3.ONE * 0.022, 4, 3, "hand.r", U_RUST)
		"greataxe":
			_box(g + d * 0.3, Basis(sa * 0.026, flat * 0.026, d * 1.05), "hand.r", U_SOCKET)
			for s: float in [-1.0, 1.0]:
				_box(g + d * 0.72 + flat * 0.12 * s, Basis(sa * 0.014, flat * 0.2, d * 0.24), "hand.r", U_METAL)
		"maul":
			_box(g + d * 0.3, Basis(sa * 0.028, flat * 0.028, d * 1.0), "hand.r", U_SOCKET)
			_box(g + d * 0.78, Basis(sa * 0.16, flat * 0.16, d * 0.26), "hand.r", U_METAL)
		"greatsword":
			_box(g + d * 0.68, Basis(sa * 0.014, flat * 0.07, d * 1.05), "hand.r", U_METAL)
			_box(g + d * 0.13, Basis(sa * 0.03, flat * 0.26, d * 0.03), "hand.r", U_METAL)
			_box(g + d * 0.0, Basis(sa * 0.024, flat * 0.024, d * 0.24), "hand.r", U_SOCKET)
		"spear":
			_box(g, Basis(sa * 0.016, flat * 0.016, d * 1.6), "hand.r", U_SOCKET)
			_box(g + d * 0.9, Basis(sa * 0.008, flat * 0.05, d * 0.22), "hand.r", U_RUST)
		"staff_skull", "staff_crook", "staff_crystal":
			# Upright staff (rests on the ground in front of the caster).
			_sweep([g - up * 0.62, g + up * 0.75], [0.02, 0.018], 6, "hand.r", false, U_SOCKET)
			var top: Vector3 = g + up * 0.78
			if kind == "staff_skull":
				_ball(top + Vector3(0, 0.06, 0), Vector3(0.06, 0.065, 0.07), 7, 5, "hand.r", U_BONE)
				for s2: float in [-1.0, 1.0]:
					_ball(top + Vector3(0.022 * s2, 0.07, 0.055), Vector3(0.011, 0.01, 0.008), 4, 3, "hand.r", U_EYE)
			elif kind == "staff_crook":
				_sweep([top, top + Vector3(0, 0.14, 0.02), top + Vector3(0, 0.2, 0.1), top + Vector3(0, 0.14, 0.17)], [0.018, 0.016, 0.014, 0.01], 5, "hand.r", false, U_SOCKET)
			else:
				for k: int in 3:
					var a: float = TAU * float(k) / 3.0
					_sweep([top, top + Vector3(cos(a) * 0.05, 0.1, sin(a) * 0.05)], [0.01, 0.006], 4, "hand.r", false, U_SOCKET)
				_ball(top + Vector3(0, 0.12, 0), Vector3(0.035, 0.07, 0.035), 6, 4, "hand.r", U_EYE)


func _blade_short(g: Vector3, d: Vector3, sa: Vector3, flat: Vector3, bone: String, curved: bool) -> void:
	if curved:
		_sweep([g + d * 0.08, g + d * 0.2 + flat * 0.02, g + d * 0.32 - flat * 0.02, g + d * 0.42 + flat * 0.01], [0.022, 0.02, 0.016, 0.003], 4, bone, false, U_METAL)
	else:
		_box(g + d * 0.24, Basis(sa * 0.01, flat * 0.04, d * 0.3), bone, U_METAL)
	_box(g + d * 0.07, Basis(sa * 0.022, flat * 0.09, d * 0.02), bone, U_RUST)
	_box(g - d * 0.01, Basis(sa * 0.02, flat * 0.02, d * 0.1), bone, U_SOCKET)


func _offhand(kind: String) -> void:
	var gl: Vector3 = _p("hand.l", Vector3(0, -0.085, 0.03))
	var d: Vector3 = Vector3(0, -0.3, 1.0).normalized()
	var sa: Vector3 = Vector3(1, 0, 0)
	var flat: Vector3 = d.cross(sa).normalized()
	var sc: Vector3 = _p("forearm.l", Vector3(0.05, -0.13, 0.0))
	match kind:
		"round":
			_sweep([sc + Vector3(-0.01, 0, 0), sc + Vector3(0.025, 0, 0)], [0.2, 0.17], 12, "forearm.l", false, U_RUST)
			_ball(sc + Vector3(0.03, 0, 0), Vector3(0.025, 0.05, 0.05), 5, 3, "forearm.l", U_METAL)
		"kite":
			_box(sc + Vector3(0.015, -0.03, 0), Basis(Vector3(0.03, 0, 0), Vector3(0, 0.5, 0), Vector3(0, 0, 0.32)), "forearm.l", U_METAL)
			_box(sc + Vector3(0.033, -0.03, 0), Basis(Vector3(0.006, 0, 0), Vector3(0, 0.42, 0), Vector3(0, 0, 0.05)), "forearm.l", U_RUST)
		"broken":
			# Half a round shield (a broken plank board).
			_box(sc + Vector3(0.01, 0.05, 0.0), Basis(Vector3(0.03, 0, 0), Vector3(0, 0.2, 0), Vector3(0, 0, 0.3)).rotated(Vector3.RIGHT, 0.25), "forearm.l", U_RUST)
		"tower":
			_box(sc + Vector3(0.04, -0.12, 0.02), Basis(Vector3(0.05, 0, 0), Vector3(0, 0.95, 0), Vector3(0, 0, 0.5)), "forearm.l", U_METAL)
			_box(sc + Vector3(0.068, -0.12, 0.02), Basis(Vector3(0.008, 0, 0), Vector3(0, 0.8, 0), Vector3(0, 0, 0.08)), "forearm.l", U_RUST)
			_box(sc + Vector3(0.068, 0.0, 0.02), Basis(Vector3(0.008, 0, 0), Vector3(0, 0.08, 0), Vector3(0, 0, 0.4)), "forearm.l", U_RUST)
		"dagger":
			_blade_short(gl, d, sa, flat, "hand.l", false)
		"bow":
			var c: Vector3 = gl + Vector3(0.02, 0.0, 0.04)
			_sweep([c + Vector3(0, -0.62, -0.06), c + Vector3(0, -0.3, 0.06), c, c + Vector3(0, 0.3, 0.06), c + Vector3(0, 0.62, -0.06)], [0.012, 0.016, 0.02, 0.016, 0.012], 5, "hand.l", false, U_SOCKET)
			_box(c + Vector3(0, 0, -0.06), Basis(Vector3(0.003, 0, 0), Vector3(0, 1.22, 0), Vector3(0, 0, 0.003)), "hand.l", U_BONE)


func _back(kind: String) -> void:
	var b: Vector3 = _p("chest", Vector3(0.05, 0.08, -0.14))
	match kind:
		"quiver":
			_sweep([b + Vector3(-0.08, -0.25, 0), b + Vector3(0.08, 0.2, 0)], [0.055, 0.06], 8, "chest", false, U_RUST)
			for k: int in 5:
				var o: Vector3 = b + Vector3(0.08 + (float(k) - 2.0) * 0.012, 0.2, (float(k % 2) - 0.5) * 0.03)
				_box(o + Vector3(0.025, 0.1, 0), Basis(Vector3(0.006, 0, 0), Vector3(0, 0.22, 0), Vector3(0, 0, 0.006)).rotated(Vector3.BACK, -0.32), "chest", U_SOCKET)
				_box(o + Vector3(0.06, 0.2, 0), Basis(Vector3(0.004, 0, 0), Vector3(0, 0.05, 0), Vector3(0, 0, 0.035)).rotated(Vector3.BACK, -0.32), "chest", U_BONE)
		"banner":
			var p0: Vector3 = _p("chest", Vector3(-0.06, -0.1, -0.16))
			_sweep([p0, p0 + Vector3(0, 1.0, 0)], [0.016, 0.014], 5, "chest", false, U_SOCKET)
			_box(p0 + Vector3(0, 0.95, 0), Basis(Vector3(0.36, 0, 0), Vector3(0, 0.014, 0), Vector3(0, 0, 0.014)), "chest", U_SOCKET)
			_box(p0 + Vector3(0, 0.74, -0.005), Basis(Vector3(0.34, 0, 0), Vector3(0, 0.42, 0), Vector3(0, 0, 0.006)), "chest", U_RUST)
			_box(p0 + Vector3(0, 0.74, -0.01), Basis(Vector3(0.1, 0, 0), Vector3(0, 0.12, 0), Vector3(0, 0, 0.006)), "chest", U_BONE)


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
	# Bone age: 0 fresh pale, 1 yellowed, 2 dark ancient. Cloth / leather column from the look.
	# Bone: 0 bleached, 1 yellowed, 2 dark ancient, 3 blackened (soot); "moss": green-grey patches.
	var age: int = clampi(int(_spec.get("age", 0)), 0, 3)
	var bone_a: Color = [Color("#ddd6c6"), Color("#d0c2a0"), Color("#a89a80"), Color("#6c625a")][age]
	var bone_b: Color = [Color("#bdb3a0"), Color("#a69472"), Color("#7e7058"), Color("#463e38")][age]
	var grime: Color = [Color("#6f6250"), Color("#5e5448"), Color("#3e352c"), Color("#221d1a")][age]
	var mossy: bool = bool(_spec.get("moss", false))
	var rust_a: Color = Color(str(_spec.get("cloth", "#6b5a4c")))
	var rust_b: Color = rust_a.darkened(0.35)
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
				if mossy:
					c = c.lerp(Color("#4a5440"), 0.7 * smoothstep(0.58, 0.75, _fbm(fx * 0.9 + 3.0, fy * 0.9, 61)))
			img.set_pixel(x, y, c)
	return img


# --- Bone Hound (model sheet only) ---------------------------------------------------------------------------

func _build_hound() -> void:
	var hc: Vector3 = _p("head", Vector3(0, 0.02, 0.06))
	# Long skull + snout + jaw, sockets, eye glow.
	_ball(hc, Vector3(0.075, 0.07, 0.11), 10, 6, "head", U_BONE)
	_ball(hc + Vector3(0, -0.02, 0.13), Vector3(0.045, 0.04, 0.09), 8, 5, "head", U_BONE)
	_box(hc + Vector3(0, -0.065, 0.12), Basis(Vector3(0.07, 0, 0), Vector3(0, 0.02, 0), Vector3(0, 0, 0.18)), "head", U_BONE)
	for s: float in [-1.0, 1.0]:
		_ball(hc + Vector3(0.04 * s, 0.02, 0.07), Vector3(0.022, 0.02, 0.018), 6, 4, "head", U_SOCKET)
		_ball(hc + Vector3(0.04 * s, 0.02, 0.078), Vector3(0.011, 0.01, 0.008), 5, 3, "head", U_EYE)
		_sweep([hc + Vector3(0.05 * s, 0.05, -0.04), hc + Vector3(0.07 * s, 0.12, -0.08)], [0.018, 0.003], 4, "head", false, U_BONE)
	for k: int in 6:
		var x: float = (float(k) - 2.5) * 0.014
		_sweep([hc + Vector3(x, -0.045, 0.2), hc + Vector3(x, -0.075, 0.2)], [0.005, 0.002], 3, "head", false, U_BONE)
	# Spine: hips -> chest -> neck vertebrae.
	var spine_pts: Array = [_p("tail1", Vector3.ZERO), _p("hips", Vector3.ZERO), _p("spine", Vector3.ZERO), _p("chest", Vector3.ZERO), _p("neck", Vector3.ZERO), _p("head", Vector3.ZERO)]
	var spine_bones: Array = ["hips", "hips", "spine", "chest", "neck", "neck"]
	for j: int in spine_pts.size() - 1:
		var a: Vector3 = spine_pts[j]
		var b: Vector3 = spine_pts[j + 1]
		for k: int in 3:
			var p: Vector3 = a.lerp(b, (float(k) + 0.5) / 3.0)
			_box(p + Vector3(0, 0.01, 0), Basis(Vector3(0.04, 0, 0), Vector3(0, 0.05, 0), Vector3(0, 0, 0.04)), spine_bones[j], U_BONE)
			_box(p + Vector3(0, 0.045, 0), Basis(Vector3(0.01, 0, 0), Vector3(0, 0.04, 0), Vector3(0, 0, 0.02)), spine_bones[j], U_BONE)
	# Rib cage: vertical rings along the chest.
	for k: int in 6:
		var z: float = -0.05 - float(k) * 0.05
		var c: Vector3 = _p("chest", Vector3(0, -0.07, z))
		var path: Array = []
		var radii: Array = []
		var rx: float = 0.09 + 0.02 * sin(PI * float(k) / 5.0)
		for j: int in 10:
			var a: float = TAU * float(j) / 10.0
			path.append(c + Vector3(cos(a) * rx, sin(a) * 0.1, 0))
			radii.append(0.008)
		_sweep(path, radii, 4, "chest" if k < 3 else "spine", true, U_BONE)
	# Pelvis.
	_ball(_p("hips", Vector3(0, -0.01, 0)), Vector3(0.1, 0.05, 0.08), 7, 4, "hips", U_BONE)
	# Legs: back (thigh / shin / foot) and front (upper / lower / paw).
	for side: String in ["l", "r"]:
		for pr: Array in [["thigh.b", "shin.b", "foot.b"], ["upper.f", "lower.f", "paw.f"]]:
			var b0: String = pr[0] + side
			var b1: String = pr[1] + side
			var b2: String = pr[2] + side
			_long_bone(_p(b0, Vector3.ZERO), _p(b1, Vector3.ZERO), 0.017, b0, 1.7)
			_long_bone(_p(b1, Vector3.ZERO), _p(b2, Vector3.ZERO), 0.014, b1, 1.7)
			_box(_p(b2, Vector3(0, -0.02, 0.04)), Basis(Vector3(0.05, 0, 0), Vector3(0, 0.03, 0), Vector3(0, 0, 0.1)), b2, U_BONE)
			for t: int in 3:
				_sweep([_p(b2, Vector3((float(t) - 1.0) * 0.016, -0.025, 0.09)), _p(b2, Vector3((float(t) - 1.0) * 0.02, -0.035, 0.12))], [0.006, 0.002], 3, b2, false, U_SOCKET)
	# Tail.
	_sweep([_p("tail1", Vector3.ZERO), _p("tail2", Vector3.ZERO), _p("tail2", Vector3(0, -0.06, -0.18))], [0.02, 0.012, 0.004], 5, "tail2", false, U_BONE)
	# Rag collar (cloth column).
	_sweep([_p("neck", Vector3(0, -0.02, -0.02)), _p("neck", Vector3(0, 0.02, 0.03))], [0.08, 0.075], 8, "neck", false, U_RUST)


func _hound_clips() -> Array:
	var idle: Dictionary = {
		"chest": [[0.0, Vector3(0.0, 0, 0)], [1.0, Vector3(0.03, 0, 0)], [2.0, Vector3(0.0, 0, 0)]],
		"head": [[0.0, Vector3(0.1, 0.1, 0)], [1.0, Vector3(0.18, -0.12, 0)], [2.0, Vector3(0.1, 0.1, 0)]],
		"tail1": [[0.0, Vector3(0.3, 0.2, 0)], [1.0, Vector3(0.3, -0.2, 0)], [2.0, Vector3(0.3, 0.2, 0)]],
		"@hips": [[0.0, Vector3(0, 0, 0)], [1.0, Vector3(0, -0.01, 0)], [2.0, Vector3(0, 0, 0)]],
	}
	var walk: Dictionary = {
		"thigh.bl": _cyc([0.45, 0.0, -0.4, 0.0]), "thigh.br": _cyc([-0.4, 0.0, 0.45, 0.0]),
		"shin.bl": _cyc([-0.2, -0.6, -0.3, -0.1]), "shin.br": _cyc([-0.3, -0.1, -0.2, -0.6]),
		"upper.fl": _cyc([-0.4, 0.0, 0.45, 0.0]), "upper.fr": _cyc([0.45, 0.0, -0.4, 0.0]),
		"lower.fl": _cyc([0.1, 0.5, 0.2, 0.05]), "lower.fr": _cyc([0.2, 0.05, 0.1, 0.5]),
		"head": [[0.0, Vector3(0.12, 0, 0)], [0.5, Vector3(0.04, 0, 0)], [1.0, Vector3(0.12, 0, 0)]],
		"tail1": [[0.0, Vector3(0.2, 0.25, 0)], [0.5, Vector3(0.2, -0.25, 0)], [1.0, Vector3(0.2, 0.25, 0)]],
		"@hips": [[0.0, Vector3(0, 0, 0)], [0.25, Vector3(0, 0.02, 0)], [0.5, Vector3(0, 0, 0)], [0.75, Vector3(0, 0.02, 0)], [1.0, Vector3(0, 0, 0)]],
	}
	var bite: Dictionary = {
		"chest": [[0.0, Vector3(0, 0, 0)], [0.3, Vector3(-0.15, 0, 0)], [0.45, Vector3(0.2, 0, 0)], [1.0, Vector3(0, 0, 0)]],
		"neck": [[0.0, Vector3(0, 0, 0)], [0.3, Vector3(-0.35, 0, 0)], [0.45, Vector3(0.45, 0, 0)], [1.0, Vector3(0, 0, 0)]],
		"head": [[0.0, Vector3(0.1, 0, 0)], [0.3, Vector3(-0.2, 0, 0)], [0.45, Vector3(0.3, 0, 0)], [1.0, Vector3(0.1, 0, 0)]],
		"upper.fl": [[0.0, Vector3(0, 0, 0)], [0.45, Vector3(-0.5, 0, 0)], [1.0, Vector3(0, 0, 0)]],
		"upper.fr": [[0.0, Vector3(0, 0, 0)], [0.45, Vector3(-0.4, 0, 0)], [1.0, Vector3(0, 0, 0)]],
		"@hips": [[0.0, Vector3(0, 0, 0)], [0.3, Vector3(0, -0.04, -0.06)], [0.45, Vector3(0, 0.02, 0.18)], [1.0, Vector3(0, 0, 0)]],
	}
	return [["Idle", 2.0, true, idle], ["Walking_D_Skeletons", 0.8, true, walk], ["1H_Melee_Attack_Chop", 1.0, false, bite]]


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
	for d: Array in _bones:
		var bone: String = d[0]
		var tr2: int = a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(tr2, NodePath("Rig/Skeleton3D:" + bone))
		var ks: Array = keys.get(bone, [[0.0, Vector3.ZERO]])
		for k: Array in ks:
			a.rotation_track_insert_key(tr2, float(k[0]), Quaternion.from_euler(k[1]))
	var pt: int = a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(pt, NodePath("Rig/Skeleton3D:hips"))
	var rest: Vector3 = _bones[_bi["hips"]][2]
	for k: Array in keys.get("@hips", [[0.0, Vector3.ZERO]]):
		a.position_track_insert_key(pt, float(k[0]), rest + (k[1] as Vector3))
	return a
