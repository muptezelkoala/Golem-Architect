class_name SkeletonKit
extends RefCounted
## Animated skeleton template per enemy type (Aşama 23.5/23.6; render only). Loads the generated skeleton (tools/art), merges its
## skinned parts (arms, body, cloak, head, …) and the weapon into ONE skinned surface (one draw call per enemy
## instead of 9–10): bone indices are remapped onto one Skin; the weapon is bound rigidly to "handslot.r".
## The template keeps the model's AnimationPlayer; views duplicate it (skinned) or bake it (VAT, tools/art).

const WEAPON_BONE: String = "handslot.r"

static var _cache: Dictionary = {}


## Görev 11: cached templates are Nodes outside the tree (not refcounted): free them when the world scene leaves
## (quit or quality reload), else their Skeleton3D / AnimationPlayer / mesh RIDs leak at exit. Rebuilt on demand.
static func release() -> void:
	for k: String in _cache:
		var n: Object = _cache[k]
		if is_instance_valid(n):
			n.free()
	_cache.clear()


static func config() -> Dictionary:
	return Data.json("art/view")


## Template root (not in the tree): Node3D > Rig > Skeleton3D > Body (merged MeshInstance3D) + AnimationPlayer.
## A type's first allowed look (skinned view, tests).
static func template(type: String) -> Node3D:
	return template_look(looks(type)[0])


## Aşama 23.7 looks: "<type>_v<N>" (or a future look id) -> assets/gen/models/enemy_<look>.scn (tools/art/make_skeleton.gd).
static func look_path(look: String) -> String:
	return "res://assets/gen/models/enemy_%s.scn" % look


static func template_look(look: String) -> Node3D:
	var p: String = look_path(look)
	return build(p, p, "")


static var _looks: Dictionary = {}


## Allowed looks of a sim type: data/art/choices.json enemies.<type> ("V1,V2" = those, mixed per camp; "" = all).
static func looks(type: String) -> PackedStringArray:
	if _looks.has(type):
		return _looks[type]
	var all: Dictionary = (Data.json("art/enemies")["types"] as Dictionary).get(type, {}).get("looks", {"V1": {}})
	var pick: String = str((Data.json("art/choices").get("enemies", {}) as Dictionary).get(type, ""))
	var out: PackedStringArray = PackedStringArray()
	for v: String in all:
		if pick == "" or v in pick.split(","):
			out.append("%s_%s" % [type, v.to_lower()])
	if out.is_empty():
		out.append(type + "_v1")
	_looks[type] = out
	return out


## Look of one enemy: hash of its entity id over the allowed looks (seeded: the same world gives the same mix).
static func look_of(type: String, id: int) -> String:
	var l: PackedStringArray = looks(type)
	if l.size() == 1:
		return l[0]
	var h: int = ((id * 2654435761) & 0xffffffff) >> 7
	return l[h % l.size()]


## Sim type of a look ("warrior_v2" -> "warrior").
static func look_type(look: String) -> String:
	var i: int = look.rfind("_v")
	return look.substr(0, i) if i > 0 else look


## Size of a look (data/art/enemies.json scale; multiplied with model_scale()).
static func look_scale(look: String) -> float:
	var cfg: Dictionary = Data.json("art/enemies")
	var t: Dictionary = (cfg["types"] as Dictionary).get(look_type(look), {})
	var v: String = look.substr(look.rfind("_v") + 1).to_upper()
	if t.has("looks"):
		return float((t["looks"] as Dictionary).get(v, {}).get("scale", 1.0))
	for k: String in cfg.get("future", {}):
		if str(cfg["future"][k]["look"]) == look:
			return float(cfg["future"][k].get("scale", 1.0))
	return 1.0


## Model scale (data/art/view.json scale).
static func model_scale() -> float:
	return float(config()["scale"])


## Merged template for a model + optional weapon, cached by key.
static func build(key: String, model: String, weapon: String) -> Node3D:
	if _cache.has(key):
		return _cache[key]
	var root: Node3D = (load(model) as PackedScene).instantiate()
	var skel: Skeleton3D = find_skeleton(root)
	var parts: Array[MeshInstance3D] = []
	for c: Node in skel.get_children():
		if c is MeshInstance3D:
			parts.append(c)
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var bones: PackedInt32Array = PackedInt32Array()
	var weights: PackedFloat32Array = PackedFloat32Array()
	var idx: PackedInt32Array = PackedInt32Array()
	var skin: Skin = Skin.new()
	var bind_of: Dictionary = {}
	var mat: Material = null
	for mi: MeshInstance3D in parts:
		var a: Array = mi.mesh.surface_get_arrays(0)
		if mat == null:
			mat = mi.mesh.surface_get_material(0)
		var s: Skin = mi.skin
		var remap: PackedInt32Array = PackedInt32Array()
		for i: int in s.get_bind_count():
			var bone: int = s.get_bind_bone(i)
			if bone < 0:
				bone = skel.find_bone(s.get_bind_name(i))
			remap.append(_bind(skin, bind_of, bone, s.get_bind_pose(i)))
		var base: int = verts.size()
		var pv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		verts.append_array(pv)
		norms.append_array(a[Mesh.ARRAY_NORMAL])
		uvs.append_array(_uv(a, pv.size()))
		var bb: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var ww: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		assert(bb.size() == pv.size() * 4, "4 bone weights expected")
		for j: int in bb.size():
			bones.append(remap[bb[j]])
		weights.append_array(ww)
		var pi: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for k: int in pi:
			idx.append(base + k)
		skel.remove_child(mi)
		mi.free()
	if weapon != "":
		var wroot: Node = (load(weapon) as PackedScene).instantiate()
		var wmi: MeshInstance3D = _find_mesh(wroot)
		var wa: Array = wmi.mesh.surface_get_arrays(0)
		var hb: int = skel.find_bone(WEAPON_BONE)
		var rest: Transform3D = skel.get_bone_global_rest(hb)
		var bi: int = _bind(skin, bind_of, hb, rest.affine_inverse())
		var wxf: Transform3D = rest * wmi.transform
		var base2: int = verts.size()
		var wv: PackedVector3Array = wa[Mesh.ARRAY_VERTEX]
		var wn: PackedVector3Array = wa[Mesh.ARRAY_NORMAL]
		for i: int in wv.size():
			verts.append(wxf * wv[i])
			norms.append((wxf.basis * wn[i]).normalized())
			bones.append_array([bi, 0, 0, 0])
			weights.append_array([1.0, 0.0, 0.0, 0.0])
		uvs.append_array(_uv(wa, wv.size()))
		var wi: PackedInt32Array = wa[Mesh.ARRAY_INDEX]
		for k: int in wi:
			idx.append(base2 + k)
		wroot.free()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if mat != null:
		mesh.surface_set_material(0, mat)
	var body: MeshInstance3D = MeshInstance3D.new()
	body.name = "Body"
	body.mesh = mesh
	body.skin = skin
	skel.add_child(body)
	body.skeleton = NodePath("..")
	_cache[key] = root
	return root


static func _uv(a: Array, n: int) -> PackedVector2Array:
	if a[Mesh.ARRAY_TEX_UV] != null:
		return a[Mesh.ARRAY_TEX_UV]
	var out: PackedVector2Array = PackedVector2Array()
	out.resize(n)
	return out


static func _bind(skin: Skin, bind_of: Dictionary, bone: int, pose: Transform3D) -> int:
	if bind_of.has(bone):
		return bind_of[bone]
	var i: int = skin.get_bind_count()
	skin.add_bind(bone, pose)
	bind_of[bone] = i
	return i


static func find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c: Node in n.get_children():
		var f: Skeleton3D = find_skeleton(c)
		if f != null:
			return f
	return null


static func find_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c: Node in n.get_children():
		var f: AnimationPlayer = find_player(c)
		if f != null:
			return f
	return null


static func _find_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c: Node in n.get_children():
		var f: MeshInstance3D = _find_mesh(c)
		if f != null:
			return f
	return null


## Model albedo texture (generated atlas).
static func albedo(type: String) -> Texture2D:
	return albedo_of(template(type))


static func albedo_of(root: Node3D) -> Texture2D:
	var body: MeshInstance3D = find_skeleton(root).get_node("Body")
	var m: Material = body.mesh.surface_get_material(0)
	return (m as BaseMaterial3D).albedo_texture if m is BaseMaterial3D else null


## Animation name for a clip key ("attack" is per type).
static func clip_name(type: String, key: String) -> String:
	var cfg: Dictionary = config()
	if key == "attack":
		return str(cfg["types"][type]["attack"])
	return str(cfg["clips"][key])


static func clip(type: String, key: String) -> Animation:
	return find_player(template(type)).get_animation(clip_name(type, key))


static func length(type: String, key: String) -> float:
	return clip(type, key).length


static func strike(type: String) -> float:
	return float(config()["types"][type].get("strike", 0.45))


## Enemy material (theme group "enemy"): shader enemy_skin or enemy_vat with the model atlas.
static func material(type: String, shader_path: String) -> ShaderMaterial:
	return material_look(looks(type)[0], shader_path)


## Material of one look: its atlas, the eye glow of its type (rank colour).
static func material_look(look: String, shader_path: String) -> ShaderMaterial:
	var type: String = look_type(look)
	ArtDirector.ensure_materials()
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load(shader_path)
	m.set_shader_parameter("albedo_tex", albedo_of(template_look(look)))
	var eyes: Dictionary = config().get("eyes", {})
	m.set_shader_parameter("eye_color", Color(str(eyes.get(type, "#7fd0ff"))))
	ArtDirector.register(m, "enemy")
	return m


static var _vat: Dictionary = {}


## VAT bake (render-time, once per type, ~0.1–0.3 s): every clip sampled at fps into one RGBA-float texture:
## row = frame, 3 texels per skin bind = rows of (skeleton-in-model * bone pose * bind pose). Bone poses come
## straight from the Animation tracks over the rest pose (no scene tree needed, deterministic).
## Returns {tex, mesh, clips: key -> [first row, frames, fps]}.
static func vat(type: String) -> Dictionary:
	return vat_look(looks(type)[0])


## VAT bake of one look (same rig and clips for every look of a type; the mesh differs).
static func vat_look(look: String) -> Dictionary:
	var type: String = look_type(look)
	var vkey: String = look_path(look)
	if _vat.has(vkey):
		return _vat[vkey]
	var root: Node3D = template_look(look)
	var skel: Skeleton3D = find_skeleton(root)
	var body: MeshInstance3D = skel.get_node("Body")
	var skin: Skin = body.skin
	var player: AnimationPlayer = find_player(root)
	var fps: float = float(config().get("vatFps", 30))
	var skel_rel: Transform3D = Transform3D()
	var n: Node = skel
	while n != null and n != root:
		if n is Node3D:
			skel_rel = (n as Node3D).transform * skel_rel
		n = n.get_parent()
	var nb: int = skel.get_bone_count()
	var order: PackedInt32Array = PackedInt32Array()
	var done: Dictionary = {}
	while order.size() < nb:
		for b: int in nb:
			var p: int = skel.get_bone_parent(b)
			if not done.has(b) and (p < 0 or done.has(p)):
				order.append(b)
				done[b] = true
	var keys: Array = ["idle", "walk", "attack", "hit", "death", "lie", "air", "spawn"]
	var clips: Dictionary = {}
	var rows: int = 0
	for key: String in keys:
		var frames: int = maxi(1, int(ceil(length(type, key) * fps)) + 1)
		clips[key] = [rows, frames, fps]
		rows += frames
	var binds: int = skin.get_bind_count()
	var img: Image = Image.create_empty(binds * 3, rows, false, Image.FORMAT_RGBAF)
	var glob: Array[Transform3D] = []
	glob.resize(nb)
	for key: String in keys:
		var anim: Animation = player.get_animation(clip_name(type, key))
		var tracks: Array = []
		for t: int in anim.get_track_count():
			var tt: int = anim.track_get_type(t)
			if tt != Animation.TYPE_POSITION_3D and tt != Animation.TYPE_ROTATION_3D and tt != Animation.TYPE_SCALE_3D:
				continue
			var bi: int = skel.find_bone(str(anim.track_get_path(t).get_concatenated_subnames()))
			if bi >= 0:
				tracks.append([t, tt, bi])
		var c: Array = clips[key]
		for f: int in int(c[1]):
			var time: float = minf(float(f) / fps, anim.length)
			var pos: Array[Vector3] = []
			var rot: Array[Quaternion] = []
			var scl: Array[Vector3] = []
			for b: int in nb:
				var rest: Transform3D = skel.get_bone_rest(b)
				pos.append(rest.origin)
				rot.append(rest.basis.get_rotation_quaternion())
				scl.append(rest.basis.get_scale())
			for trk: Array in tracks:
				var t2: int = trk[0]
				match int(trk[1]):
					Animation.TYPE_POSITION_3D:
						pos[trk[2]] = anim.position_track_interpolate(t2, time)
					Animation.TYPE_ROTATION_3D:
						rot[trk[2]] = anim.rotation_track_interpolate(t2, time)
					Animation.TYPE_SCALE_3D:
						scl[trk[2]] = anim.scale_track_interpolate(t2, time)
			for b: int in order:
				var local: Transform3D = Transform3D(Basis(rot[b]).scaled(scl[b]), pos[b])
				var p2: int = skel.get_bone_parent(b)
				glob[b] = glob[p2] * local if p2 >= 0 else local
			var row: int = int(c[0]) + f
			for k: int in binds:
				var bone: int = skin.get_bind_bone(k)
				if bone < 0:
					bone = skel.find_bone(skin.get_bind_name(k))
				var m: Transform3D = skel_rel * glob[bone] * skin.get_bind_pose(k)
				for r: int in 3:
					img.set_pixel(k * 3 + r, row, Color(m.basis.x[r], m.basis.y[r], m.basis.z[r], m.origin[r]))
	# Static mesh: skin bind indices + weights in CUSTOM0/CUSTOM1 (no ARRAY_BONES: no engine skinning).
	var a: Array = body.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var c0: PackedFloat32Array = PackedFloat32Array()
	for v: int in bones:
		c0.append(float(v))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]
	arrays[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]
	arrays[Mesh.ARRAY_TEX_UV] = a[Mesh.ARRAY_TEX_UV]
	arrays[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
	arrays[Mesh.ARRAY_CUSTOM0] = c0
	arrays[Mesh.ARRAY_CUSTOM1] = weights
	var fmt: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, fmt)
	var out: Dictionary = {"tex": ImageTexture.create_from_image(img), "mesh": mesh, "clips": clips, "rows": rows}
	_vat[vkey] = out
	return out
