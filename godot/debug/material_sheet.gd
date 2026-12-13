extends Node3D
## Material library page + biome test area (Aşama 30.5+31, debug only; `--material-sheet library|biomes [--time H]`).
## Built far outside the map (x = SHEET_X) with its own camera, lit by the game's sun / moon, sky and fog
## (day_night), so materials are judged under the real light.
##   library  row 1: the temperate biome's ground layers as flat 2.4 m tiles (terrain shader, one slot each);
##            row 2: object / rock library materials (assets/materials/<name>/) on spheres + blocks, world triplanar at
##            the scanned physical size (tools/assets/sources.json size_m).
##   biomes   2 x 2 patches of 18 m (temperate, snow, swamp, ash): synthetic relief (hollow, ridge, road strip, wet
##            spot), ground weights from GroundLayers with that biome's rules (biomes not placed in the world).

const SHEET_X: float = 600.0
const OBJ: Array[String] = ["rock", "stone_brick", "plaster", "planks", "old_wood", "bark", "fabric", "leather", "rusty_metal", "bone"]

var main: Node
var mode: String = "library"
var _cam: Camera3D


func _ready() -> void:
	position = Vector3(SHEET_X, 0.0, 0.0)
	for c: Node in main.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
	_cam = Camera3D.new()
	_cam.fov = 40.0
	_cam.far = 400.0
	add_child(_cam)
	if mode == "biomes":
		_biomes()
	else:
		_library()
	_cam.make_current()


func _library() -> void:
	var gl: GroundLayers = GroundLayers.new(null)
	var n: int = gl.layer_count()
	var mat: ShaderMaterial = (ArtDirector.terrain_mat as ShaderMaterial).duplicate() as ShaderMaterial
	ArtDirector.apply_biome(mat, gl.biome_id)
	for i: int in n:
		var w: PackedFloat32Array = PackedFloat32Array()
		w.resize(12)
		w[i] = 1.0
		var row: int = 0 if i < 6 else 1
		var x: float = (float(i - row * 6) - 2.5) * 2.9
		var zr: float = 1.4 + float(row) * 3.1
		_patch(mat, Vector3(x, 0.0, zr), 2.4, 6, func(_px: float, _pz: float) -> float: return 0.0, func(_v: Vector3, _nn: Vector3, _c: float, _px: float, _pz: float) -> PackedFloat32Array: return w)
		_label(gl.layer_names[i], Vector3(x, 0.05, zr + 1.5))
	var lib: Dictionary = _json("res://assets/materials/library.json")
	var sizes: Dictionary = lib.get("materials", {})
	for i: int in OBJ.size():
		var name: String = OBJ[i]
		var r2: int = 0 if i < 5 else 1
		var x2: float = (float(i - r2 * 5) - 2.0) * 3.4
		var z2: float = -2.2 - float(r2) * 3.4
		var m: ORMMaterial3D = ORMMaterial3D.new()
		var d: String = "res://assets/materials/" + name + "/"
		m.albedo_texture = load(d + "albedo.webp")
		m.normal_enabled = true
		m.normal_texture = load(d + "normal.webp")
		m.orm_texture = load(d + "orm.webp")
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		var sz: float = clampf(float((sizes.get(name, {}) as Dictionary).get("size_m", 2.0)), 0.4, 4.0)
		m.uv1_scale = Vector3.ONE / sz
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var sph: MeshInstance3D = MeshInstance3D.new()
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = 0.7
		sm.height = 1.4
		sph.mesh = sm
		sph.material_override = m
		sph.position = Vector3(x2 - 0.6, 0.7, z2)
		add_child(sph)
		var bx: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(1.0, 1.6, 1.0)
		bx.mesh = bm
		bx.material_override = m
		bx.position = Vector3(x2 + 0.75, 0.8, z2 - 0.4)
		bx.rotation.y = 0.6
		add_child(bx)
		_label(name, Vector3(x2, 0.05, z2 + 1.3))
	_cam.position = Vector3(0.0, 11.5, 12.5)
	_cam.look_at(global_position + Vector3(0.0, 0.0, -0.6))


func _biomes() -> void:
	var ids: Array[String] = ["temperate", "snow", "swamp", "ash"]
	for bi: int in ids.size():
		# Aşama 31.1: biomes not placed in the world are not exported (APK size): skip when the array is missing.
		if not ResourceLoader.exists(ArtDirector.LIB + "biomes/" + ids[bi] + "_alb.webp"):
			continue
		var gl: GroundLayers = GroundLayers.new(null, ids[bi])
		var mat: ShaderMaterial = (ArtDirector.terrain_mat as ShaderMaterial).duplicate() as ShaderMaterial
		var grade: Dictionary = ArtDirector.apply_biome(mat, ids[bi])
		if grade.has("saturation"):
			mat.set_shader_parameter("saturation", float(grade["saturation"]))
		var c: Vector3 = Vector3((float(bi % 2) - 0.5) * 19.0, 0.0, (float(bi / 2) - 0.5) * 19.0)
		var hf: Callable = func(px: float, pz: float) -> float:
			# gentle relief: a hollow (wet), a low ridge and rolling ground
			var hol: float = -0.9 * exp(-((px + 3.5) * (px + 3.5) + (pz - 3.0) * (pz - 3.0)) / 10.0)
			var rid: float = 1.1 * exp(-((px - 5.0) * (px - 5.0)) / 4.0) * (0.6 + 0.4 * sin(pz * 0.4))
			return hol + rid + 0.18 * sin(px * 0.55 + float(bi)) * cos(pz * 0.45)
		var wf: Callable = func(v: Vector3, nn: Vector3, conc: float, px: float, pz: float) -> PackedFloat32Array:
			var road_d: float = absf(pz + 5.5 + 0.8 * sin(px * 0.3)) / 1.4
			var path: float = 1.0 - smoothstep(0.7, 1.1, road_d)
			var wet: float = 1.0 - smoothstep(1.0, 4.5, Vector2(px + 3.5, pz - 3.0).length())
			var w: PackedFloat32Array = gl.weights(v, nn, path, wet, road_d, 0.0, conc)
			var out: PackedFloat32Array = PackedFloat32Array()
			out.resize(12)
			for q: int in mini(w.size(), 12):
				out[q] = w[q]
			return out
		_patch(mat, c, 18.0, 36, hf, wf)
		_label(ids[bi], c + Vector3(0.0, 1.5, 9.6), 64)
	_cam.position = Vector3(0.0, 30.0, 31.0)
	_cam.look_at(global_position + Vector3(0.0, 0.0, 1.0))


## Flat-ish terrain patch with the terrain shader's vertex layout (COLOR / CUSTOM0 / CUSTOM1 weights, UV = road / cliff).
func _patch(mat: Material, c: Vector3, size: float, res: int, hf: Callable, wf: Callable) -> void:
	var n: int = res + 1
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()
	var uvs: PackedVector2Array = PackedVector2Array()
	var w8: PackedByteArray = PackedByteArray()
	var w9: PackedByteArray = PackedByteArray()
	var st: float = size / float(res)
	var hs: PackedFloat32Array = PackedFloat32Array()
	for j: int in n + 2:
		for i: int in n + 2:
			hs.append(hf.call(float(i - 1) * st - size * 0.5, float(j - 1) * st - size * 0.5))
	for j: int in n:
		for i: int in n:
			var px: float = float(i) * st - size * 0.5
			var pz: float = float(j) * st - size * 0.5
			var k: int = (j + 1) * (n + 2) + i + 1
			var h: float = hs[k]
			var nn: Vector3 = Vector3(hs[k - 1] - hs[k + 1], 2.0 * st, hs[k - n - 2] - hs[k + n + 2]).normalized()
			var conc: float = ((hs[k - 1] + hs[k + 1] + hs[k - n - 2] + hs[k + n + 2]) * 0.25 - h) * 1.2 / maxf(st, 0.25)
			var v: Vector3 = Vector3(c.x + px, h, c.z + pz)
			var w: PackedFloat32Array = wf.call(v + Vector3(SHEET_X, 0, 0), nn, conc, px, pz)
			verts.append(v)
			norms.append(nn)
			cols.append(Color(w[0], w[1], w[2], w[3]))
			for q: int in 4:
				w8.append(clampi(roundi(w[4 + q] * 255.0), 0, 255))
				w9.append(clampi(roundi(w[8 + q] * 255.0), 0, 255))
			uvs.append(Vector2(9.0, 0.0))
	var idx: PackedInt32Array = PackedInt32Array()
	for j: int in res:
		for i: int in res:
			var a: int = j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_CUSTOM0] = w8
	arr[Mesh.ARRAY_CUSTOM1] = w9
	arr[Mesh.ARRAY_INDEX] = idx
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	add_child(mi)


func _label(text: String, at: Vector3, px: int = 40) -> void:
	var l: Label3D = Label3D.new()
	l.text = text
	l.font_size = px
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(0.85, 0.85, 0.8)
	l.outline_size = 8
	l.position = at
	add_child(l)


static func _json(path: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}
