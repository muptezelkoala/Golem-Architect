extends Node3D
## Aşama 32.2 ground texture trial area (debug builds only): `--ground-trial CONFIG.json` (tools/art/ground-trial).
## Built far outside the map (x = TRIAL_X), drawn with the game terrain shader under the game's camera (IsoCamera
## re-aimed every frame at the trial centre, so `--zoom` gives the close-up), sun / moon, sky, fog and tone mapping
## (`--time`, `--quality` as in the game). Ground: flat; the candidate area is 30 x 30 m with the golem in the centre,
## one rock and one log at its edge; the same ground continues beyond it so the frame never shows the void.
## Layer textures are read at run time from files outside the repo (candidate cache, never imported or exported).
## CONFIG: {"layers": [{"alb": path (RGB albedo + A roughness), "nrm": path (RG normal, B AO, A height), "tile": m,
##           "wet": 0..1}], "layout": "single" | "combo", "road": layer index or -1 (paving tone variation),
##          "low": bool (Low cheap path), "low_detail": path (R = G = luminance ratio / 2), "low_color": [r, g, b] (sRGB),
##          "low_tile": m, "caption": text drawn under the frame}
## combo: 5 layers (0 forest soil, 1 paving path, 2 sparse grass, 3 gravel, 4 mud): path through the middle along the
## view depth, soil on the left, grass on the right, mud at the path's left edge, gravel at its right edge and a
## gravel / mud patch; at most 2 layers per pixel with the shader's height blend. Render read-only; no sim code.

const TRIAL_X: float = 600.0
const AREA: float = 30.0

var main: Node
var cfg_path: String = ""
var _centre: Vector3 = Vector3(TRIAL_X, 0.0, 0.0)


func _ready() -> void:
	position = _centre
	var cfg: Dictionary = {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(cfg_path))
	if v is Dictionary:
		cfg = v
	for c: Node in main.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
	var layers: Array = cfg.get("layers", [])
	if layers.is_empty():
		push_error("ground_trial: no layers in " + cfg_path)
		return
	var mat: ShaderMaterial = _material(cfg, layers)
	if str(cfg.get("layout", "single")) == "combo":
		_patch(mat, 100.0, 160, _combo_weights)
	else:
		_patch(mat, 120.0, 60, func(_px: float, _pz: float) -> PackedFloat32Array:
			var w: PackedFloat32Array = PackedFloat32Array()
			w.resize(12)
			w[0] = 1.0
			return w)
	_props()
	_caption(str(cfg.get("caption", "")))
	print("GOLEM_TRIAL layers=%d layout=%s low=%s" % [layers.size(), str(cfg.get("layout", "single")), str(cfg.get("low", false))])


func _process(_dt: float) -> void:
	# after main._process (children process later): the game camera framing, aimed at the trial centre
	var cam: IsoCamera = main.get("camera")
	if cam != null:
		cam.follow(_centre + Vector3(0.0, 0.6, 0.0))


func _material(cfg: Dictionary, layers: Array) -> ShaderMaterial:
	var mat: ShaderMaterial = (ArtDirector.terrain_mat as ShaderMaterial).duplicate() as ShaderMaterial
	var alb: Array[Image] = []
	var nrm: Array[Image] = []
	var tiles: PackedFloat32Array = PackedFloat32Array()
	tiles.resize(12)
	var wet: PackedFloat32Array = PackedFloat32Array()
	wet.resize(12)
	for i: int in mini(layers.size(), 12):
		var l: Dictionary = layers[i]
		alb.append(_img(str(l["alb"])))
		nrm.append(_img(str(l["nrm"])))
		tiles[i] = float(l.get("tile", 7.0))
		wet[i] = float(l.get("wet", 0.0))
	var ta: Texture2DArray = Texture2DArray.new()
	ta.create_from_images(alb)
	var tn: Texture2DArray = Texture2DArray.new()
	tn.create_from_images(nrm)
	mat.set_shader_parameter("layer_alb", ta)
	mat.set_shader_parameter("layer_nrm", tn)
	mat.set_shader_parameter("layer_tile", tiles)
	var ones: PackedVector3Array = PackedVector3Array()
	ones.resize(12)
	ones.fill(Vector3.ONE)
	mat.set_shader_parameter("layer_gain", ones)
	mat.set_shader_parameter("road_layer", int(cfg.get("road", -1)))
	mat.set_shader_parameter("wet_mask0", Vector4(wet[0], wet[1], wet[2], wet[3]))
	mat.set_shader_parameter("wet_mask1", Vector4(wet[4], wet[5], wet[6], wet[7]))
	mat.set_shader_parameter("wet_mask2", Vector4.ZERO)
	mat.set_shader_parameter("use_splat", false)
	var low: bool = bool(cfg.get("low", false))
	mat.set_shader_parameter("low_path", low)
	if low:
		var lc: Array = cfg.get("low_color", [0.2, 0.2, 0.2])
		var ci: Image = Image.create(4, 4, false, Image.FORMAT_RGBA8)
		ci.fill(Color(float(lc[0]), float(lc[1]), float(lc[2]), float(cfg.get("low_stony", 0.0))))
		mat.set_shader_parameter("low_color", ImageTexture.create_from_image(ci))
		mat.set_shader_parameter("low_detail", ImageTexture.create_from_image(_img(str(cfg["low_detail"]))))
		mat.set_shader_parameter("low_tile", float(cfg.get("low_tile", 7.0)))
		mat.set_shader_parameter("splat_map", Vector3(_centre.x - 60.0, -60.0, 1.0 / 120.0))
	return mat


static func _img(path: String) -> Image:
	var im: Image = Image.load_from_file(path)
	if im == null:
		push_error("ground_trial: cannot read " + path)
		im = Image.create(4, 4, false, Image.FORMAT_RGBA8)
	im.convert(Image.FORMAT_RGBA8)
	im.generate_mipmaps()
	return im


## Combo weights (slots: 0 soil, 1 path, 2 grass, 3 gravel, 4 mud) in view-aligned coordinates: u across the screen,
## d = u bent by a slow wiggle; v along the view depth.
func _combo_weights(px: float, pz: float) -> PackedFloat32Array:
	var u: float = (px - pz) * 0.7071
	var vv: float = (px + pz) * 0.7071
	var d: float = u + 0.9 * sin(vv * 0.22) + 0.35 * sin(vv * 0.71 + 1.3)
	var w: PackedFloat32Array = PackedFloat32Array()
	w.resize(12)
	var path: float = 1.0 - smoothstep(1.2, 2.3, absf(d))
	var mud: float = (smoothstep(1.4, 2.0, -d) * (1.0 - smoothstep(3.0, 4.2, -d))) * (0.75 + 0.25 * sin(vv * 0.5))
	mud = maxf(mud, 1.0 - smoothstep(1.6, 4.2, _blob(u + 7.5, vv - 6.0, 0.4)))
	var grav: float = (smoothstep(1.4, 2.0, d) * (1.0 - smoothstep(2.8, 4.0, d))) * (0.7 + 0.3 * sin(vv * 0.37 + 0.6))
	grav = maxf(grav, 1.0 - smoothstep(1.8, 4.6, _blob(u - 8.5, vv + 5.0, 2.1)))
	var rest: float = maxf(0.0, 1.0 - path - mud - grav)
	w[1] = path
	w[4] = mud * (1.0 - path)
	w[3] = grav * (1.0 - path)
	w[0] = rest * (1.0 - smoothstep(-1.0, 1.0, d))
	w[2] = rest * smoothstep(-1.0, 1.0, d)
	return w


## Irregular patch distance: radius wobbles with the angle (no round discs).
static func _blob(x: float, z: float, seed: float) -> float:
	var a: float = atan2(z, x)
	return Vector2(x, z).length() / (1.0 + 0.28 * sin(3.0 * a + seed) + 0.16 * sin(5.0 * a + seed * 2.3) + 0.1 * sin(9.0 * a - seed))


## Flat patch with the terrain shader's vertex layout (COLOR / CUSTOM0 / CUSTOM1 weights, UV.x = road distance far).
func _patch(mat: Material, size: float, res: int, wf: Callable) -> void:
	var n: int = res + 1
	var st: float = size / float(res)
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()
	var uvs: PackedVector2Array = PackedVector2Array()
	var w8: PackedByteArray = PackedByteArray()
	var w9: PackedByteArray = PackedByteArray()
	for j: int in n:
		for i: int in n:
			var px: float = float(i) * st - size * 0.5
			var pz: float = float(j) * st - size * 0.5
			var w: PackedFloat32Array = wf.call(px, pz)
			verts.append(Vector3(px, 0.0, pz))
			norms.append(Vector3.UP)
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


## Golem in the centre (scale), one rock and one log at the edge of the 30 m area (contrast): game models.
func _props() -> void:
	var g: GolemView = GolemView.new()
	g.rotation.y = 0.8
	add_child(g)
	var items: Array = [["stone_large", Vector3(4.5, 0.0, -3.0), 0.4, 2.6], ["log", Vector3(-3.5, 0.0, 4.5), 1.1, 2.2]]
	for it: Array in items:
		var rk: String = ArtAssets.node_kind(str(it[0]))
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = ArtAssets.mesh(rk)
		mi.material_override = ArtAssets.material(rk)
		mi.position = it[1]
		mi.rotation.y = float(it[2])
		mi.scale = Vector3.ONE * float(it[3])
		add_child(mi)


func _caption(text: String) -> void:
	if text == "":
		return
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.0, 0.72)
	bg.anchor_left = 0.0
	bg.anchor_right = 1.0
	bg.anchor_top = 1.0
	bg.anchor_bottom = 1.0
	bg.offset_top = -44.0
	layer.add_child(bg)
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", Color(0.92, 0.9, 0.85))
	l.position = Vector2(16.0, 8.0)
	bg.add_child(l)
