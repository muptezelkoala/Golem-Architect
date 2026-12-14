extends Node3D
## Aşama 32.2 / 32.2.1 ground texture trial area (debug builds only): `--ground-trial CONFIG.json` (tools/art/ground-trial).
## Built far outside the map (x = TRIAL_X), drawn with the game terrain shader (a duplicate of the game material, no
## shader change) under the game's camera (IsoCamera re-aimed every frame at the trial centre, so `--zoom` gives the
## close-up) or a comparison camera (cfg "cam"), the game's sun / moon, sky, fog and tone mapping (`--time`, `--quality`).
## Layer textures are read at run time from files outside the repo (candidate cache, never imported or exported).
## CONFIG: {"layers": [{"alb": path (RGB albedo + A roughness), "nrm": path (RG normal, B AO, A height), "tile": m,
##           "wet": 0..1}], "layout": "single" | "combo" | "k3" | "natural", "road": layer index or -1 (paving tone
##          variation), "low": bool (Low cheap path), "low_detail": path (single: R = G = luminance ratio / 2; k3 /
##          natural use the game's low detail map), "low_color": [r, g, b] (single), "low_tile": m,
##          "cam": {"pitch", "fov", "dist", "yaw"} (comparison camera; default: the game camera), "caption": text}
## single: one layer, 120 m flat; golem in the centre, one rock and one log at the edge of the 30 m area.
## combo (32.2): 5 layers (0 soil, 1 path, 2 grass, 3 gravel, 4 mud), path along the view depth, banded edges.
## k3 / natural (32.2.1): same slots + optional 5 moss. Soft noisy masks (several noise scales, no geometric edge):
##   curved path with soil in the stone joints, mud along the path edges where wet / low, soil fading into grass,
##   gravel scattered in low ground and at rock feet; moss (if present) at rock feet, tree roots, the shaded forest
##   floor and low wet ground, sparse on the path centre. k3: flat 100 m, golem, rock, log, lantern. natural: gentle
##   rolling relief rising toward the forest side, curved path, half-buried rocks of several sizes, pines / a dead tree,
##   stumps, a log, a lantern post (existing models; trees are the Aşama 28 set, renewed in Aşama 34).
##   Low quality (cfg low): the cheap path with a baked colour map of these weights (layer mean colours, a = stony share)
##   + the game's low detail map, as the world terrain does (render/terrain_bake.gd).
## Lantern: lamp_post model + one OmniLight with the theme "lamp" light (colour, energy, range, attenuation) x the
## day-night fire scale; no ground glow decal (the world draws one). Render read-only; no sim code.

const TRIAL_X: float = 600.0
const AREA: float = 30.0

var main: Node
var cfg_path: String = ""
var _centre: Vector3 = Vector3(TRIAL_X, 0.0, 0.0)
var _cfg: Dictionary = {}
var _layout: String = "single"
var _moss: bool = false
var _n1: FastNoiseLite
var _n2: FastNoiseLite
var _n3: FastNoiseLite
var _n4: FastNoiseLite
var _rocks: Array = [] # [u, v, radius]
var _trees: Array = [] # [u, v]
var _lamp: OmniLight3D
var _lamp_e: float = 5.0
var _cam: Camera3D
var _cam_printed: bool = false
var _focus: Vector3 = Vector3(TRIAL_X, 0.0, 0.0)
var _golem: Node3D
# Aşama 32.3a moving test: streamed cover chunks around the golem (worker thread builds, main thread adds meshes)
var _cv: Dictionary = {} # cfg, assets, field, opts, chunk size, keep radius
var _chunks: Dictionary = {} # Vector2i -> Array[MeshInstance3D] (empty while building)
var _ready_q: Array = []
var _q_mx: Mutex = Mutex.new()
var _builds: int = 0
var _build_ms_max: float = 0.0
var _walk: Dictionary = {}
var _wt: float = -1.0
var _dts: PackedFloat32Array = PackedFloat32Array()
# Aşama 32.3b-1 stutter trace: one row per measured frame [dt s, lap, phase, mesh adds, add us, dispatched builds,
# readback us, pipeline compilations, texture mem delta B, static mem delta B, main process ms]; the counters cover the
# work done since the previous row (the previous frame's stream / readback / draw, which is what this frame's dt pays)
var _trace: Array = []
var _ev: Dictionary = {"adds": 0, "add_us": 0, "disp": 0, "grab_us": 0}
var _mon_last: Array = []
var _shot_a: Image
var _tasks: Array[int] = []
# Aşama 32.3a visibility / memory report (static cover): per tuft [anchor x, z, base y, height, type]
var _vis: Array = []
var _atlas_tex: Array = [] # [card ImageTexture, stone ImageTexture, image formats, data bytes]


func _ready() -> void:
	process_priority = 1000
	position = _centre
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(cfg_path))
	if v is Dictionary:
		_cfg = v
	for c: Node in main.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
	var layers: Array = _cfg.get("layers", [])
	if layers.is_empty():
		push_error("ground_trial: no layers in " + cfg_path)
		return
	_layout = str(_cfg.get("layout", "single"))
	_moss = layers.size() >= 6
	_noise()
	var mat: ShaderMaterial = _material(layers)
	if _layout == "k3" or _layout == "natural":
		_place_props_list()
		var size: float = 100.0 if _layout == "k3" else 70.0
		var res: int = 250 if _layout == "k3" else 210
		var grid: Dictionary = _grid(size, res)
		_mesh(mat, grid)
		if bool(_cfg.get("low", false)):
			_low_bake(mat, grid, layers)
		_props_scene()
		if _cfg.has("cover"):
			_cover(grid)
		if _cfg.has("walk") and _walk.is_empty():
			_walk = _cfg["walk"] # 32.3b-1: the route without any cover (true L0 reference)
	elif _layout == "lineup":
		var gs: int = int(_cfg.get("lineup_ground", 2))
		_patch(mat, 80.0, 80, func(_px: float, _pz: float) -> PackedFloat32Array:
			var w: PackedFloat32Array = PackedFloat32Array()
			w.resize(12)
			w[gs] = 1.0
			return w)
		_lineup()
	elif _layout == "combo":
		_patch(mat, 100.0, 160, _combo_weights)
		_props()
	else:
		_patch(mat, 120.0, 60, func(_px: float, _pz: float) -> PackedFloat32Array:
			var w: PackedFloat32Array = PackedFloat32Array()
			w.resize(12)
			w[0] = 1.0
			return w)
		_props()
	if _cfg.has("cam"):
		var cc: Dictionary = _cfg["cam"]
		_cam = Camera3D.new()
		_cam.fov = float(cc.get("fov", 45.0))
		_cam.near = 0.3
		_cam.far = 220.0
		var yaw: float = deg_to_rad(float(cc.get("yaw", 45.0)))
		var pitch: float = deg_to_rad(float(cc.get("pitch", 40.0)))
		var dir: Vector3 = Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
		var tgt: Vector3 = _centre + Vector3(0.0, _h_at(0.0, 0.0) + 0.6, 0.0)
		add_child(_cam)
		_cam.global_position = tgt + dir * float(cc.get("dist", 12.0))
		_cam.look_at(tgt)
		_cam.make_current()
	_caption(str(_cfg.get("caption", "")))
	print("GOLEM_TRIAL layers=%d layout=%s low=%s" % [layers.size(), _layout, str(_cfg.get("low", false))])


func _process(_dt: float) -> void:
	# cover / stone fade is measured from the golem standing in the trial area (process_priority: after WorldView)
	if not _walk.is_empty():
		_walk_step(_dt)
	if not _cv.is_empty():
		_stream()
	RenderingServer.global_shader_parameter_set("focus_pos", _focus)
	var cam: IsoCamera = main.get("camera")
	if _cam == null and cam != null:
		# after main._process (children process later): the game camera framing, aimed at the trial centre
		cam.follow((_focus + Vector3(0.0, 0.6, 0.0)) if not _walk.is_empty() else (_centre + Vector3(0.0, _h_at(0.0, 0.0) + 0.6, 0.0)))
	if _lamp != null:
		var ls: Variant = main.get("lights")
		var fs: float = float((ls as Object).get("fire_scale")) if ls != null else 1.0
		_lamp.light_energy = _lamp_e * fs
	if not _cam_printed and Engine.get_process_frames() > 30:
		_cam_printed = true
		_cover_report()
		var c: Camera3D = get_viewport().get_camera_3d()
		if c != null:
			var tgt: Vector3 = _centre + Vector3(0.0, _h_at(0.0, 0.0) + 0.6, 0.0)
			var d: Vector3 = c.global_position - tgt
			print("GOLEM_TRIAL_CAM height=%.1f pitch=%.1f fov=%.1f dist=%.1f" % [c.global_position.y - _h_at(0.0, 0.0), rad_to_deg(asin(d.y / d.length())), c.fov, d.length()])


func _noise() -> void:
	_n1 = _fnl(11, 0.07, 3)
	_n2 = _fnl(23, 0.28, 3)
	_n3 = _fnl(37, 1.1, 2)
	_n4 = _fnl(51, 0.035, 2)


static func _fnl(seed: int, f: float, oct: int) -> FastNoiseLite:
	var n: FastNoiseLite = FastNoiseLite.new()
	n.seed = seed
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = f
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = oct
	return n


func _material(layers: Array) -> ShaderMaterial:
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
	mat.set_meta("alb", alb)
	mat.set_shader_parameter("layer_alb", ta)
	mat.set_shader_parameter("layer_nrm", tn)
	mat.set_shader_parameter("layer_tile", tiles)
	var ones: PackedVector3Array = PackedVector3Array()
	ones.resize(12)
	ones.fill(Vector3.ONE)
	mat.set_shader_parameter("layer_gain", ones)
	mat.set_shader_parameter("road_layer", int(_cfg.get("road", -1)))
	mat.set_shader_parameter("wet_mask0", Vector4(wet[0], wet[1], wet[2], wet[3]))
	mat.set_shader_parameter("wet_mask1", Vector4(wet[4], wet[5], wet[6], wet[7]))
	mat.set_shader_parameter("wet_mask2", Vector4.ZERO)
	mat.set_shader_parameter("use_splat", false)
	var low: bool = bool(_cfg.get("low", false))
	mat.set_shader_parameter("low_path", low)
	if low and _layout != "k3" and _layout != "natural":
		var lc: Array = _cfg.get("low_color", [0.2, 0.2, 0.2])
		var ci: Image = Image.create(4, 4, false, Image.FORMAT_RGBA8)
		ci.fill(Color(float(lc[0]), float(lc[1]), float(lc[2]), float(_cfg.get("low_stony", 0.0))))
		mat.set_shader_parameter("low_color", ImageTexture.create_from_image(ci))
		mat.set_shader_parameter("low_detail", ImageTexture.create_from_image(_img(str(_cfg["low_detail"]))))
		mat.set_shader_parameter("low_tile", float(_cfg.get("low_tile", 7.0)))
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


# ---------------------------------------------------------------- k3 / natural

## view-aligned coordinates: u across the screen (right +), v along the view depth (toward the camera +)
static func _to_xz(u: float, v: float) -> Vector2:
	return Vector2((u + v) * 0.7071, (v - u) * 0.7071)


func _path_u(v: float) -> float:
	if _layout == "natural":
		return 2.2 * sin(v * 0.11 + 0.5) + 0.9 * sin(v * 0.29 + 1.4)
	return 1.1 * sin(v * 0.13 + 0.3) + 0.45 * sin(v * 0.37 + 1.2)


## Terrain height (natural: gentle rolling ground rising toward the forest side and the back, the path settled in it).
func _h_at(px: float, pz: float) -> float:
	if _layout != "natural":
		return 0.0
	var u: float = (px - pz) * 0.7071
	var v: float = (px + pz) * 0.7071
	var h: float = 2.2 * _n4.get_noise_2d(px, pz) + 0.45 * _n1.get_noise_2d(px + 40.0, pz) - 0.05 * u - 0.035 * v
	var ad: float = absf(u - _path_u(v))
	var p: float = 1.0 - smoothstep(1.0, 2.6, ad)
	var hp: float = 2.2 * _n4.get_noise_2d(px, pz) - 0.05 * _path_u(v) - 0.035 * v
	return lerpf(h, hp, p * 0.6) - 0.06 * p


func _place_props_list() -> void:
	_rocks.clear()
	_trees.clear()
	if _layout == "natural":
		# [u, v, model, scale, yaw, bury, radius]
		_rocks = [[-5.6, -3.2, "rock_boulder", 2.4, 0.4, 0.35, 1.4], [-6.8, 2.6, "rock_slab", 2.0, 1.9, 0.2, 1.2],
			[5.8, 1.5, "rock_boulder", 1.5, 2.2, 0.25, 0.9], [7.4, -6.5, "cliff_rock", 0.55, 0.9, 0.45, 1.6],
			[3.9, 6.2, "rock_slab", 1.2, 0.3, 0.15, 0.7], [-3.4, 7.4, "rock_boulder", 0.9, 1.1, 0.15, 0.5],
			[9.6, 4.8, "rock_boulder", 1.1, 2.9, 0.2, 0.6], [-9.5, -8.0, "rock_boulder", 1.9, 0.2, 0.3, 1.1]]
		_trees = [[-9.0, -4.5, "tree_pine"], [-11.5, 1.0, "tree_pine"], [-8.2, 5.5, "tree_pine"], [-13.0, -10.0, "tree_pine"],
			[-6.0, -11.5, "tree_dead"], [-14.0, 6.0, "tree_pine"], [12.5, -12.0, "tree_pine"]]
	else:
		_rocks = [[4.5, -3.0, "rock_boulder", 2.6, 0.4, 0.2, 1.3]]
		_trees = []


func _weights(px: float, pz: float, h: float, low: float) -> PackedFloat32Array:
	var u: float = (px - pz) * 0.7071
	var v: float = (px + pz) * 0.7071
	var n1: float = _n1.get_noise_2d(px, pz)
	var n2: float = _n2.get_noise_2d(px, pz)
	var n3: float = _n3.get_noise_2d(px, pz)
	var d: float = u - _path_u(v)
	var ad: float = absf(d) + 0.45 * n1 + 0.22 * n2
	var half: float = 1.45
	var path: float = 1.0 - smoothstep(half - 0.55, half + 0.45, ad)
	var off: float = 1.0 - path
	# wetness: low ground + slow noise (natural relief) / slow noise only (flat k3)
	var wet: float = clampf(0.5 + 0.55 * n1 + low * 3.0, 0.0, 1.0)
	var rf: float = 0.0
	for r: Array in _rocks:
		var dr: float = Vector2(u - float(r[0]), v - float(r[1])).length() - float(r[6])
		rf = maxf(rf, 1.0 - smoothstep(0.0, 1.6 + 0.6 * n2, dr))
	var tf: float = 0.0
	for t: Array in _trees:
		var dt: float = Vector2(u - float(t[0]), v - float(t[1])).length()
		tf = maxf(tf, 1.0 - smoothstep(0.4, 2.4 + 0.8 * n2, dt))
	var side: float = smoothstep(-2.2, 2.2, d - 0.8 + 3.2 * n1 + 1.1 * n2)
	var w: PackedFloat32Array = PackedFloat32Array()
	w.resize(12)
	# path: stones with soil in the joints and broken edges
	w[1] = path * (0.78 + 0.22 * n3)
	w[0] = path * (0.3 + 0.2 * n2)
	# mud along the path edges where wet, plus puddly low ground
	var edge: float = exp(-pow((ad - half - 0.2) / 1.0, 2.0))
	var mud: float = edge * smoothstep(0.35, 0.8, wet) + smoothstep(0.75, 0.95, wet) * 0.7
	w[4] = mud * (0.75 + 0.25 * n3)
	# gravel: low ground on the grass side, rock feet, scattered (never a disc)
	var gscatter: float = smoothstep(-0.15, 0.45, n2 + 0.3 * n3)
	var grav: float = clampf(low * 4.0 * side + rf * 0.9 + (0.0 if _layout == "natural" else smoothstep(0.15, 0.55, _n4.get_noise_2d(px + 90.0, pz)) * side), 0.0, 1.0) * gscatter
	w[3] = grav * off * 0.95
	# soil (forest side) fading into grass; soil worn in near the path on the grass side
	var near: float = 1.0 - smoothstep(half, half + 2.8 + 1.2 * n2, ad)
	w[0] += off * ((1.0 - side) * 0.9 + side * near * (0.45 + 0.25 * n2))
	var bare: float = smoothstep(0.05, 0.55, n2 + 0.35 * n3) * 0.7
	w[0] += off * side * bare
	w[2] = off * side * (0.85 + 0.15 * n3) * (1.0 - near * 0.55) * (1.0 - bare * 0.6)
	if _moss:
		var shade: float = (1.0 - side) * smoothstep(-0.35, 0.35, n1 + 0.5 * n2)
		var m: float = maxf(maxf(rf * 0.95, tf * 0.9), maxf(shade * 0.8, smoothstep(0.6, 0.9, wet) * 0.6))
		m *= smoothstep(-0.55, 0.2, n2 + 0.5 * n3) * (1.0 - path * 0.85)
		w[5] = m * off + m * path * 0.25
	return w


## Height grid + weights (natural: low = local hollow depth from a 3 m box mean of the heights).
func _grid(size: float, res: int) -> Dictionary:
	var n: int = res + 1
	var st: float = size / float(res)
	var hs: PackedFloat32Array = PackedFloat32Array()
	hs.resize(n * n)
	for j: int in n:
		for i: int in n:
			hs[j * n + i] = _h_at(float(i) * st - size * 0.5, float(j) * st - size * 0.5)
	var lowv: PackedFloat32Array = PackedFloat32Array()
	lowv.resize(n * n)
	if _layout == "natural":
		var k: int = maxi(1, roundi(1.5 / st))
		var tmp: PackedFloat32Array = PackedFloat32Array()
		tmp.resize(n * n)
		for j: int in n:
			for i: int in n:
				var s: float = 0.0
				var c: int = 0
				for q: int in range(maxi(0, i - k), mini(n, i + k + 1)):
					s += hs[j * n + q]
					c += 1
				tmp[j * n + i] = s / float(c)
		for j: int in n:
			for i: int in n:
				var s2: float = 0.0
				var c2: int = 0
				for q: int in range(maxi(0, j - k), mini(n, j + k + 1)):
					s2 += tmp[q * n + i]
					c2 += 1
				lowv[j * n + i] = clampf(s2 / float(c2) - hs[j * n + i], 0.0, 0.5)
	var ws: Array[PackedFloat32Array] = []
	for j: int in n:
		for i: int in n:
			ws.append(_weights(float(i) * st - size * 0.5, float(j) * st - size * 0.5, hs[j * n + i], lowv[j * n + i]))
	return {"n": n, "st": st, "size": size, "h": hs, "w": ws, "low": lowv}


func _mesh(mat: Material, g: Dictionary) -> void:
	var n: int = g["n"]
	var st: float = g["st"]
	var size: float = g["size"]
	var hs: PackedFloat32Array = g["h"]
	var ws: Array[PackedFloat32Array] = g["w"]
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()
	var uvs: PackedVector2Array = PackedVector2Array()
	var w8: PackedByteArray = PackedByteArray()
	var w9: PackedByteArray = PackedByteArray()
	for j: int in n:
		for i: int in n:
			var k: int = j * n + i
			var hl: float = hs[k - 1] if i > 0 else hs[k]
			var hr: float = hs[k + 1] if i < n - 1 else hs[k]
			var hd: float = hs[k - n] if j > 0 else hs[k]
			var hu: float = hs[k + n] if j < n - 1 else hs[k]
			var w: PackedFloat32Array = ws[k]
			verts.append(Vector3(float(i) * st - size * 0.5, hs[k], float(j) * st - size * 0.5))
			norms.append(Vector3(hl - hr, 2.0 * st, hd - hu).normalized())
			cols.append(Color(w[0], w[1], w[2], w[3]))
			for q: int in 4:
				w8.append(clampi(roundi(w[4 + q] * 255.0), 0, 255))
				w9.append(clampi(roundi(w[8 + q] * 255.0), 0, 255))
			uvs.append(Vector2(9.0, 0.0))
	_commit(mat, verts, norms, cols, uvs, w8, w9, n - 1)


## Low cheap path inputs for the k3 / natural layouts: colour map of the weights (layer mean colours, a = stony share
## of path + gravel) on the vertex grid, the game's low detail map (TerrainBake), the game's low detail tile.
func _low_bake(mat: ShaderMaterial, g: Dictionary, layers: Array) -> void:
	var albs: Array = mat.get_meta("alb")
	var means: Array[Color] = []
	for im: Image in albs:
		var s: Image = im.duplicate() as Image
		s.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
		means.append(s.get_pixel(0, 0))
	var n: int = g["n"]
	var ws: Array[PackedFloat32Array] = g["w"]
	var ci: Image = Image.create(n, n, false, Image.FORMAT_RGBA8)
	for j: int in n:
		for i: int in n:
			var w: PackedFloat32Array = ws[j * n + i]
			var c: Color = Color(0, 0, 0, 0)
			var t: float = 0.0
			for q: int in mini(layers.size(), 12):
				c += means[q] * w[q]
				t += w[q]
			c = c / maxf(t, 0.001)
			c.a = clampf((w[1] + w[3]) / maxf(t, 0.001), 0.0, 1.0)
			ci.set_pixel(i, j, c)
	ci.generate_mipmaps()
	mat.set_shader_parameter("low_color", ImageTexture.create_from_image(ci))
	var low: Dictionary = TerrainBake.low_data()
	if low.has("detail"):
		mat.set_shader_parameter("low_detail", low["detail"])
	var size: float = g["size"]
	var st: float = g["st"]
	mat.set_shader_parameter("splat_map", Vector3(_centre.x - size * 0.5 - st * 0.5, -size * 0.5 - st * 0.5, 1.0 / (float(n) * st)))


func _props_scene() -> void:
	var gx: Vector2 = _to_xz(_path_u(0.0), 0.0)
	var g: GolemView = GolemView.new()
	g.position = Vector3(gx.x, _h_at(gx.x, gx.y), gx.y)
	_focus = _centre + g.position
	_golem = g
	g.rotation.y = 0.8
	add_child(g)
	for r: Array in _rocks:
		var p: Vector2 = _to_xz(float(r[0]), float(r[1]))
		_model(str(r[2]), Vector3(p.x, _h_at(p.x, p.y) - float(r[5]), p.y), float(r[4]), float(r[3]))
	for t: Array in _trees:
		var p2: Vector2 = _to_xz(float(t[0]), float(t[1]))
		_model(str(t[2]), Vector3(p2.x, _h_at(p2.x, p2.y) - 0.1, p2.y), float(t[0]) * 1.3, 1.0)
	var stumps: Array = [[-4.6, -6.5, "tree_stump", 1.0], [-10.0, 3.6, "tree_stump", 1.2], [6.6, -2.0, "tree_log", 1.0]]
	if _layout == "k3":
		stumps = [[-3.5, 4.5, "tree_log", 1.0]]
	for s: Array in stumps:
		var p3: Vector2 = _to_xz(float(s[0]), float(s[1]))
		_model(str(s[2]), Vector3(p3.x, _h_at(p3.x, p3.y) - 0.05, p3.y), float(s[0]), float(s[3]))
	# lantern post at the forest-side path edge, a little ahead of the golem
	var lv: float = -1.8
	var lu: float = _path_u(lv) - 2.1
	var lp: Vector2 = _to_xz(lu, lv)
	var base: Vector3 = Vector3(lp.x, _h_at(lp.x, lp.y), lp.y)
	var yaw: float = -PI * 0.25
	_model("lamp_post", base, yaw, 1.0)
	var pts: Dictionary = ArtDirector.lighting().get("points", {})
	var lamp: Dictionary = pts.get("lamp", {"color": "#ff9440", "energy": 5.0, "range": 9.5})
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(str(lamp["color"]))
	_lamp_e = float(lamp["energy"])
	_lamp.omni_range = float(lamp["range"])
	_lamp.omni_attenuation = float(pts.get("attenuation", 1.0))
	_lamp.light_specular = 0.2
	_lamp.position = base + Basis(Vector3.UP, yaw) * (SceneLights.FLAME["lamp"] as Vector3) + Vector3(0.0, 0.3, 0.0)
	add_child(_lamp)


func _model(model: String, at: Vector3, yaw: float, s: float) -> void:
	if not ResourceLoader.exists(ArtAssets.path(model)):
		return
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = ArtAssets.model_mesh(model)
	var ov: Material = ArtAssets.override(model)
	if ov != null:
		mi.material_override = ov
	mi.position = at
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * s
	add_child(mi)


# ---------------------------------------------------------------- 32.2 layouts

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
	_commit(mat, verts, norms, cols, uvs, w8, w9, res)


func _commit(mat: Material, verts: PackedVector3Array, norms: PackedVector3Array, cols: PackedColorArray, uvs: PackedVector2Array, w8: PackedByteArray, w9: PackedByteArray, res: int) -> void:
	var n: int = res + 1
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


# ---------------------------------------------------------------- Aşama 32.3a ground cover

## Cover config of the trial: {"config": res path (default res://data/art/cover.json), "atlas", "atlas_meta",
## "stones", "stones_meta" (tools/terrain/cover_cards.py --list output, outside the repo), "profile" V1-V3,
## "quality" (cover.json quality key), "etc2": compress the atlas like the mobile import, "chunk": m}
func _cover_assets(cc: Dictionary, q: Dictionary) -> Dictionary:
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(str(cc["atlas_meta"])))
	var smeta: Variant = JSON.parse_string(FileAccess.get_file_as_string(str(cc["stones_meta"])))
	var cells: Dictionary = CoverScatter.atlas_cells(meta if meta is Dictionary else {})
	var stones: Dictionary = CoverScatter.stone_set(smeta if smeta is Dictionary else {})
	# compression: "none" (RGBA8 + mips), "etc2" (the Android import format; a desktop GPU without ETC2 gets it
	# decompressed by Godot), "s3tc" (BC3, the desktop import format of the same atlas: 1 byte / texel like ETC2 RGBA)
	var comp: String = str(cc.get("compress", "etc2" if bool(cc.get("etc2", false)) else "none"))
	# 32.3b-1: "atlas_res" = the same atlas imported by Godot (res://debug/cover_import/, VRAM compressed + mipmaps at
	# import, debug APK only): no runtime compression, the texture is used exactly as a shipped one would be
	var imported: Texture2D = load(str(cc["atlas_res"])) as Texture2D if cc.has("atlas_res") else null
	var img: Image = imported.get_image() if imported != null else Image.load_from_file(str(cc["atlas"]))
	if imported != null:
		comp = "import"
	var simg: Image = Image.load_from_file(str(cc["stones"]))
	for im: Image in ([simg] if imported != null else [img, simg]):
		im.convert(Image.FORMAT_RGBA8)
		im.generate_mipmaps()
		if comp == "etc2":
			im.compress(Image.COMPRESS_ETC2, Image.COMPRESS_SOURCE_SRGB)
		elif comp == "s3tc":
			im.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_SRGB)
	var card: ShaderMaterial = ShaderMaterial.new()
	card.shader = load("res://render/shaders/clutter_card.gdshader")
	var ctex: Texture2D = imported if imported != null else ImageTexture.create_from_image(img)
	card.set_shader_parameter("atlas", ctex)
	var stone: ShaderMaterial = ShaderMaterial.new()
	stone.shader = load("res://render/shaders/cover_stone.gdshader")
	var stex: ImageTexture = ImageTexture.create_from_image(simg)
	stone.set_shader_parameter("atlas", stex)
	_atlas_tex = [ctex, stex, "%s/%s" % [img.get_format(), simg.get_format()], img.get_data_size() + simg.get_data_size(), comp]
	var fade: Array = cc.get("fade", q["fade"])
	for m: ShaderMaterial in [card, stone]:
		m.set_shader_parameter("fade_near", float(fade[0]))
		m.set_shader_parameter("fade_far", float(fade[1]))
	card.set_shader_parameter("wind_v2", true)
	card.set_shader_parameter("wind", 0.05 if bool(q["wind"]) and not _cfg.has("walk") else 0.0)
	card.set_shader_parameter("normal_bend", float(cc.get("normal_bend", 0.35)))
	card.set_shader_parameter("backlight", float(cc.get("backlight", q["backlight"])))
	card.set_shader_parameter("mip_alpha", float(cc.get("mip_alpha", q.get("mip_alpha", 0.0))))
	card.set_shader_parameter("tuft_fade", bool(cc.get("tuft_fade", q.get("tuft_fade", false))))
	return {"cells": cells, "stones": stones, "card": card, "stone": stone, "atlas_bytes": img.get_data_size() + simg.get_data_size()}


func _cover(g: Dictionary) -> void:
	var cc: Dictionary = _cfg["cover"]
	var cfg: Dictionary = CoverScatter.load_config(str(cc.get("config", "res://data/art/cover.json")))
	if cfg.is_empty():
		return
	var qn: String = str(cc.get("quality", "medium"))
	var q: Dictionary = cfg["quality"][qn]
	var as_: Dictionary = _cover_assets(cc, q)
	var errs: PackedStringArray = CoverScatter.check_cells(cfg, as_["cells"], as_["stones"])
	var f: CoverScatter.Field = _field(g)
	errs.append_array(f.check())
	for e: String in errs:
		push_error("cover: " + e)
	if not errs.is_empty():
		return
	var opts: Dictionary = {"profile": str(cc.get("profile", "V2")), "quality": qn, "focus": _focus, "macro": CoverScatter.make_macro(cfg)}
	if _cfg.has("walk"):
		# streaming: no build-time focus filter (placement must not depend on where the golem was), chunks kept
		# within the quality radius (Low) or the fade distance, the shader fades the rest
		opts.erase("focus")
		var fade: Array = cc.get("fade", q["fade"])
		var keep: float = (float(q["radius"]) if float(q["radius"]) > 0.0 else float(fade[1])) + 2.0
		_cv = {"cfg": cfg, "as": as_, "f": f, "opts": opts, "ch": float(cc.get("chunk", 8.0)), "keep": keep}
		_walk = _cfg["walk"]
		return
	var size: float = g["size"]
	var ch: float = float(cc.get("chunk", 14.0))
	var nc: int = ceili(size / ch)
	var t0: int = Time.get_ticks_usec()
	var tufts: int = 0
	var cards: int = 0
	var stones: int = 0
	var tris: int = 0
	var surf: int = 0
	var worst: float = 0.0
	var per_t: Dictionary = {}
	for j: int in nc:
		for i: int in nc:
			var c0: int = Time.get_ticks_usec()
			var r: Rect2 = Rect2(_centre.x - size * 0.5 + float(i) * ch, -size * 0.5 + float(j) * ch, ch, ch)
			var out: Dictionary = CoverScatter.build(f, cfg, as_["cells"], as_["stones"], r, opts)
			worst = maxf(worst, float(Time.get_ticks_usec() - c0) / 1000.0)
			tufts += int(out["tufts"])
			for pk: String in out["per"]:
				per_t[pk] = int(per_t.get(pk, 0)) + int(out["per"][pk])
			cards += int(out["cards_n"])
			stones += int(out["stones_n"])
			for kv: Array in [[out["cards"], as_["card"]], [out["stones"], as_["stone"]]]:
				var arr: Array = kv[0]
				if arr.is_empty():
					continue
				var m: ArrayMesh = ArrayMesh.new()
				m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
				tris += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
				if kv[1] == as_["card"]:
					_collect_tufts(arr)
				var mi: MeshInstance3D = MeshInstance3D.new()
				mi.mesh = m
				mi.material_override = kv[1]
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.top_level = true
				add_child(mi)
				surf += 1
	print("GOLEM_COVER profile=%s quality=%s chunks=%d surfaces=%d tufts=%d cards=%d stones=%d tris=%d build_ms=%.1f worst_chunk_ms=%.1f atlas_kb=%d per=%s" % [
		opts["profile"], qn, nc * nc, surf, tufts, cards, stones, tris, float(Time.get_ticks_usec() - t0) / 1000.0, worst, int(as_["atlas_bytes"]) / 1024, JSON.stringify(per_t).replace(" ", "")])


## Ground data of the k3 / natural grid for CoverScatter (world coordinates): Z1-Z6 = trial slots 0-5 normalised,
## moisture / path distance as the ground masks use them, rock / tree distance fields precomputed once per vertex.
func _field(g: Dictionary) -> CoverScatter.Field:
	var f: CoverScatter.Field = CoverScatter.Field.new()
	var n: int = g["n"]
	var st: float = g["st"]
	var size: float = g["size"]
	var hs: PackedFloat32Array = g["h"]
	var ws: Array[PackedFloat32Array] = g["w"]
	var lowv: PackedFloat32Array = g["low"]
	f.n = n
	f.step = st
	f.ox = _centre.x - size * 0.5
	f.oz = -size * 0.5
	f.path_half = 1.45
	var nn: int = n * n
	for i: int in 6:
		var a: PackedFloat32Array = PackedFloat32Array()
		a.resize(nn)
		f.zw.append(a)
	for nm: String in ["moist", "slope", "path_d", "settle", "rock_d", "tree_d", "water"]:
		var a2: PackedFloat32Array = PackedFloat32Array()
		a2.resize(nn)
		f.set(nm, a2)
	f.height = PackedFloat32Array(hs)
	for j: int in n:
		for i: int in n:
			var k: int = j * n + i
			var px: float = float(i) * st - size * 0.5
			var pz: float = float(j) * st - size * 0.5
			var u: float = (px - pz) * 0.7071
			var v: float = (px + pz) * 0.7071
			var n1: float = _n1.get_noise_2d(px, pz)
			var n2: float = _n2.get_noise_2d(px, pz)
			var w: PackedFloat32Array = ws[k]
			var tot: float = 0.0
			for q: int in 6:
				tot += w[q]
			for q2: int in 6:
				f.zw[q2][k] = w[q2] / maxf(tot, 0.001)
			f.moist[k] = clampf(0.5 + 0.55 * n1 + lowv[k] * 3.0, 0.0, 1.0)
			f.path_d[k] = absf(u - _path_u(v)) + 0.45 * n1 + 0.22 * n2
			var rd: float = 1e9
			for r: Array in _rocks:
				rd = minf(rd, Vector2(u - float(r[0]), v - float(r[1])).length() - float(r[6]))
			f.rock_d[k] = maxf(rd, 0.0)
			var td: float = 1e9
			for t: Array in _trees:
				td = minf(td, Vector2(u - float(t[0]), v - float(t[1])).length())
			f.tree_d[k] = td
			var hl: float = hs[k - 1] if i > 0 else hs[k]
			var hr: float = hs[k + 1] if i < n - 1 else hs[k]
			var hd: float = hs[k - n] if j > 0 else hs[k]
			var hu: float = hs[k + n] if j < n - 1 else hs[k]
			f.slope[k] = 1.0 - Vector3(hl - hr, 2.0 * st, hd - hu).normalized().y
	return f


## Candidate lineup (32.3a D): flat ground (cfg lineup_ground slot), golem + villager for scale at the left, one
## patch per candidate along the screen, its id on a label. cfg lineup: {"cells": [ids], "kind", "h": [min, max],
## "count", "stones": bool}; cfg cover: atlas / stones paths as for _cover.
func _lineup() -> void:
	var lu: Dictionary = _cfg["lineup"]
	var cc: Dictionary = _cfg["cover"]
	var q: Dictionary = {"fade": [60.0, 80.0], "wind": false, "backlight": 0.0}
	var as_: Dictionary = _cover_assets(cc, q)
	var ids: Array = lu["cells"]
	var kind: String = str(lu["kind"])
	var hr: Array = lu["h"]
	var cv: PackedVector3Array = PackedVector3Array()
	var cn: PackedVector3Array = PackedVector3Array()
	var ccol: PackedColorArray = PackedColorArray()
	var cu: PackedVector2Array = PackedVector2Array()
	var c2: PackedVector2Array = PackedVector2Array()
	var sv: PackedVector3Array = PackedVector3Array()
	var sn: PackedVector3Array = PackedVector3Array()
	var sc: PackedColorArray = PackedColorArray()
	var su: PackedVector2Array = PackedVector2Array()
	var s2: PackedVector2Array = PackedVector2Array()
	var k: int = ids.size()
	var spacing: float = float(lu.get("spacing", 2.6))
	for i: int in k:
		var uc: float = (float(i) - float(k - 1) * 0.5) * spacing
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = 900 + i
		var cnt: int = int(lu.get("count", 10))
		for m: int in cnt:
			var r: float = 0.85 * sqrt(rng.randf())
			var a: float = rng.randf() * TAU
			var p2: Vector2 = _to_xz(uc + cos(a) * r, sin(a) * r)
			var p: Vector3 = Vector3(_centre.x + p2.x, 0.0, p2.y)
			var h: float = rng.randf_range(float(hr[0]), float(hr[1]))
			if not bool(lu.get("stones", false)) and kind != "debris":
				h = float(as_["cells"][str(ids[i])]["h"]) * rng.randf_range(0.75, 1.25) # scanned size
			var anchor: Vector2 = Vector2(p.x, p.z)
			var g: float = 1.0 + rng.randf_range(-0.1, 0.1)
			var id: String = str(ids[i])
			if bool(lu.get("stones", false)):
				var pick: Array = []
				for sid: String in (as_["stones"] as Dictionary):
					if sid.begins_with(id):
						pick.append(sid)
				var st: Dictionary = as_["stones"][pick[rng.randi() % pick.size()]]
				CoverScatter._stone(rng, st, p, Vector3.UP, h / maxf(float(st["size_m"][1]), 0.01) if lu.get("real_size", false) == false else 1.0, g, anchor, sv, sn, sc, su, s2)
			elif kind == "debris":
				CoverScatter._flat(rng, as_["cells"][id], p, Vector3.UP, h, Color(g * 0.5, g * 0.5, g * 0.48, 0.0), anchor, cv, cn, ccol, cu, c2)
			else:
				CoverScatter._cross(rng, as_["cells"][id], p, h, 3 if kind == "fern" else 2, 12.0, Color(g, g, g), [1.0, 1.0, 1.0], 0.62, 0.0, anchor, cv, cn, ccol, cu, c2)
		var lb: Label3D = Label3D.new()
		lb.text = str(ids[i])
		lb.font_size = 40
		lb.pixel_size = 0.003
		lb.outline_size = 12
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		var lp: Vector2 = _to_xz(uc, 1.15)
		lb.position = Vector3(lp.x, 0.05, lp.y)
		add_child(lb)
	for kv: Array in [[cv, cn, ccol, cu, c2, as_["card"]], [sv, sn, sc, su, s2, as_["stone"]]]:
		if (kv[0] as PackedVector3Array).is_empty():
			continue
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = kv[0]
		arr[Mesh.ARRAY_NORMAL] = kv[1]
		arr[Mesh.ARRAY_COLOR] = kv[2]
		arr[Mesh.ARRAY_TEX_UV] = kv[3]
		arr[Mesh.ARRAY_TEX_UV2] = kv[4]
		var me: ArrayMesh = ArrayMesh.new()
		me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = me
		mi.material_override = kv[5]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.top_level = true
		add_child(mi)
	# scale: golem and a villager at the left of the row
	var u0: float = -2.2
	var gp: Vector2 = _to_xz(u0, -4.2)
	var gv: GolemView = GolemView.new()
	gv.position = Vector3(gp.x, 0.0, gp.y)
	gv.rotation.y = 0.8
	add_child(gv)
	_focus = _centre + gv.position
	# a villager (1.75 m) from its rig parts, idle pose, plain cloth colour (scale reference only)
	var hp: Vector2 = _to_xz(u0 + 2.4, -3.4)
	var vroot: Node3D = Node3D.new()
	vroot.position = Vector3(hp.x, 0.0, hp.y)
	vroot.rotation.y = 0.8
	add_child(vroot)
	var parts: Dictionary = VillagerView.meshes(0)
	var tr: Array[Transform3D] = VillagerView.pose("idle", 0.0)
	var cloth: StandardMaterial3D = StandardMaterial3D.new()
	cloth.albedo_color = Color(0.32, 0.27, 0.22)
	cloth.roughness = 0.95
	for pi: int in VillagerView.PARTS.size():
		var nm: String = VillagerView.PARTS[pi]
		if not parts.has(nm):
			continue
		var pm: MeshInstance3D = MeshInstance3D.new()
		pm.mesh = parts[nm]
		pm.material_override = cloth
		pm.transform = tr[pi]
		vroot.add_child(pm)


# ---------------------------------------------------------------- Aşama 32.3a moving test

func _stream() -> void:
	var ch: float = _cv["ch"]
	var keep: float = _cv["keep"]
	var fc: Vector2 = Vector2(_focus.x, _focus.z)
	var r: int = ceili(keep / ch)
	var c0: Vector2i = Vector2i(floori(fc.x / ch), floori(fc.y / ch))
	var want: Dictionary = {}
	for j: int in range(-r, r + 1):
		for i: int in range(-r, r + 1):
			var k: Vector2i = c0 + Vector2i(i, j)
			var rect: Rect2 = Rect2(float(k.x) * ch, float(k.y) * ch, ch, ch)
			var d: float = Vector2(clampf(fc.x, rect.position.x, rect.end.x), clampf(fc.y, rect.position.y, rect.end.y)).distance_to(fc)
			if d <= keep:
				want[k] = rect
	for k: Vector2i in want:
		if not _chunks.has(k):
			_chunks[k] = []
			_ev["disp"] = int(_ev["disp"]) + 1
			var rect2: Rect2 = want[k]
			_tasks.append(WorkerThreadPool.add_task(func() -> void:
				var t0: int = Time.get_ticks_usec()
				var out: Dictionary = CoverScatter.build(_cv["f"], _cv["cfg"], _cv["as"]["cells"], _cv["as"]["stones"], rect2, _cv["opts"])
				out["k"] = k
				out["ms"] = float(Time.get_ticks_usec() - t0) / 1000.0
				_q_mx.lock()
				_ready_q.append(out)
				_q_mx.unlock()))
	for k: Vector2i in _chunks.keys():
		if not want.has(k) and not (_chunks[k] as Array).is_empty():
			for mi: Node in _chunks[k]:
				mi.queue_free()
			_chunks.erase(k)
	# at most two finished chunks become meshes per frame (no frame spike)
	_q_mx.lock()
	var take: Array = _ready_q.slice(0, 2)
	_ready_q = _ready_q.slice(2)
	_q_mx.unlock()
	var ta: int = Time.get_ticks_usec()
	for out: Dictionary in take:
		var k2: Vector2i = out["k"]
		_builds += 1
		_build_ms_max = maxf(_build_ms_max, float(out["ms"]))
		if not _chunks.has(k2):
			continue
		var mis: Array = []
		for kv: Array in [[out["cards"], _cv["as"]["card"]], [out["stones"], _cv["as"]["stone"]]]:
			var arr: Array = kv[0]
			if arr.is_empty():
				continue
			var m: ArrayMesh = ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var mi2: MeshInstance3D = MeshInstance3D.new()
			mi2.mesh = m
			mi2.material_override = kv[1]
			mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi2.top_level = true
			add_child(mi2)
			mis.append(mi2)
		if mis.is_empty():
			mis.append(Node3D.new()) # built, nothing to draw (keeps the chunk marked)
			add_child(mis[0])
		_chunks[k2] = mis
		_ev["adds"] = int(_ev["adds"]) + 1
	if not take.is_empty():
		_ev["add_us"] = int(_ev["add_us"]) + Time.get_ticks_usec() - ta


## Scripted route beside the path (in the cover): walk 3 m/s, run 6 m/s, three dashes (14 m/s, 0.25 s), then run
## back to the start. Camera B follows. A frame at the start and the same frame after returning are compared
## (placement must be identical; wind is off in this test). Prints GOLEM_WALK with frame-time statistics.
func _walk_step(dt: float) -> void:
	if _golem == null:
		return
	if _wt < 0.0:
		_wt = 0.0
		_walk["v"] = 0.0
		_walk["dir"] = -1.0
		_walk["phase"] = "settle"
	_wt += dt
	var v: float = float(_walk["v"])
	var ph: String = _walk["phase"]
	var sp: float = 0.0
	match ph:
		"settle":
			if _wt > 3.0:
				_walk["phase"] = "shotA"
		"shotA":
			if bool(_walk.get("shots", true)):
				_grab("a")
			_walk["phase"] = "walk"
			_walk["t0"] = _wt
		"walk":
			sp = 3.0
			if v < -8.0:
				_walk["phase"] = "run"
		"run":
			sp = 6.0
			if v < -20.0:
				_walk["phase"] = "dash"
				_walk["t0"] = _wt
		"dash":
			var tt: float = fmod(_wt - float(_walk["t0"]), 0.8)
			sp = 14.0 if tt < 0.25 else 4.0
			if v < -27.0:
				_walk["phase"] = "back"
		"back":
			sp = -6.0
			if v >= 0.0:
				v = 0.0
				_walk["phase"] = "hold"
				_walk["t0"] = _wt
		"hold":
			if _wt - float(_walk["t0"]) > 2.0:
				var lap: int = int(_walk.get("lap", 1))
				if lap < int(_walk.get("laps", 1)):
					# 32.3b-1: the same route again in the same process (lap 1 cold, later laps warm)
					_walk["lap"] = lap + 1
					_walk["phase"] = "walk"
					_walk["t0"] = _wt
				else:
					_walk["phase"] = "done"
					if bool(_walk.get("shots", true)):
						_grab("b")
					else:
						_walk_report(null)
	if ph != "settle" and ph != "shotA" and ph != "hold" and ph != "done":
		_dts.append(dt)
		_trace_row(dt, ph)
	elif ph == "settle" or ph == "hold":
		_trace_row(-1.0, ph) # keeps the counter baseline current, not measured
	v -= sp * dt
	_walk["v"] = v
	var p: Vector2 = _to_xz(_path_u(v) + 2.2, v)
	_golem.position = Vector3(p.x, _h_at(p.x, p.y), p.y)
	_focus = _centre + _golem.position
	if _cam != null:
		var cc: Dictionary = _cfg["cam"]
		var yaw: float = deg_to_rad(float(cc.get("yaw", 45.0)))
		var pitch: float = deg_to_rad(float(cc.get("pitch", 40.0)))
		var dir: Vector3 = Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
		var tgt: Vector3 = _focus + Vector3(0.0, 0.6, 0.0)
		_cam.global_position = tgt + dir * float(cc.get("dist", 12.0))
		_cam.look_at(tgt)


func _grab(which: String) -> void:
	await RenderingServer.frame_post_draw
	var tg: int = Time.get_ticks_usec()
	var img: Image = get_viewport().get_texture().get_image()
	_ev["grab_us"] = int(_ev["grab_us"]) + Time.get_ticks_usec() - tg
	var out: String = str(_walk.get("out", "user://walk"))
	img.save_jpg("%s_%s.jpg" % [out, which], 0.9)
	if which == "a":
		_shot_a = img
		return
	_walk_report(img)


func _walk_report(img: Image) -> void:
	# placement check: mean absolute pixel difference start vs return (same golem / camera position)
	var diff: float = 0.0
	var n: int = 0
	for y: int in range(0, img.get_height() if img != null and _shot_a != null else 0, 4):
		for x: int in range(0, img.get_width(), 4):
			var c1: Color = img.get_pixel(x, y)
			var c2: Color = _shot_a.get_pixel(x, y)
			diff += absf(c1.r - c2.r) + absf(c1.g - c2.g) + absf(c1.b - c2.b)
			n += 1
	var s: PackedFloat32Array = _dts.duplicate()
	s.sort()
	var med: float = s[s.size() / 2]
	var n1: int = maxi(1, s.size() / 100)
	var w1: float = 0.0
	for i: int in n1:
		w1 += s[s.size() - 1 - i]
	w1 /= float(n1)
	var spikes: int = 0
	for d: float in _dts:
		if d > med * 2.0 and d > 1.0 / 50.0:
			spikes += 1
	var tot: float = 0.0
	for d2: float in _dts:
		tot += d2
	print("GOLEM_WALK frames=%d fps=%.1f low1=%.1f max_ms=%.1f median_ms=%.2f spikes=%d builds=%d build_ms_max=%.1f return_diff=%.4f chunks=%d laps=%d shots=%s" % [
		_dts.size(), float(_dts.size()) / maxf(tot, 0.001), 1.0 / maxf(w1, 0.0001), s[s.size() - 1] * 1000.0, med * 1000.0, spikes, _builds, _build_ms_max, diff / float(maxi(n, 1)) / 3.0, _chunks.size(),
		int(_walk.get("laps", 1)), str(bool(_walk.get("shots", true)))])
	_trace_report(med)


## 32.3b-1: per-lap frame statistics and the slowest frames with what happened since the previous frame.
func _trace_report(med: float) -> void:
	var laps: int = int(_walk.get("laps", 1))
	for lp: int in range(1, laps + 1):
		var d: PackedFloat32Array = PackedFloat32Array()
		for r: Array in _trace:
			if int(r[1]) == lp:
				d.append(float(r[0]))
		if d.is_empty():
			continue
		var tot: float = 0.0
		var mx: float = 0.0
		var sp: int = 0
		for x: float in d:
			tot += x
			mx = maxf(mx, x)
			if x > med * 2.0 and x > 1.0 / 50.0:
				sp += 1
		var sd: PackedFloat32Array = d.duplicate()
		sd.sort()
		var n1: int = maxi(1, sd.size() / 100)
		var w1: float = 0.0
		for i: int in n1:
			w1 += sd[sd.size() - 1 - i]
		w1 /= float(n1)
		print("GOLEM_LAP lap=%d frames=%d fps=%.1f low1=%.1f max_ms=%.1f spikes=%d" % [lp, d.size(), float(d.size()) / maxf(tot, 0.001), 1.0 / maxf(w1, 0.0001), mx * 1000.0, sp])
	# the 6 slowest frames: row = events since the previous row; prev = the row before (two-frame attribution)
	var idx: Array = range(_trace.size())
	idx.sort_custom(func(x: int, y: int) -> bool: return float(_trace[x][0]) > float(_trace[y][0]))
	for j: int in mini(6, idx.size()):
		var i2: int = idx[j]
		var r2: Array = _trace[i2]
		var pv: Array = _trace[i2 - 1] if i2 > 0 else []
		print("GOLEM_SPIKE #%d frame=%d dt_ms=%.1f lap=%d phase=%s adds=%d add_ms=%.2f disp=%d readback_ms=%.1f pipelines=%d tex_kb=%d static_kb=%d proc_ms=%.1f | prev dt_ms=%.1f adds=%d readback_ms=%.1f pipelines=%d" % [
			j + 1, i2, float(r2[0]) * 1000.0, int(r2[1]), str(r2[2]), int(r2[3]), float(r2[4]) / 1000.0, int(r2[5]), float(r2[6]) / 1000.0, int(r2[7]), int(r2[8]) / 1024, int(r2[9]) / 1024, float(r2[10]),
			float(pv[0]) * 1000.0 if not pv.is_empty() else 0.0, int(pv[3]) if not pv.is_empty() else 0, float(pv[6]) / 1000.0 if not pv.is_empty() else 0.0, int(pv[7]) if not pv.is_empty() else 0])


func _mon() -> Array:
	var pl: float = 0.0
	for m: int in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
			Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		pl += Performance.get_monitor(m)
	return [pl, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED), Performance.get_monitor(Performance.MEMORY_STATIC)]


## One trace row (dt < 0: baseline only, not stored).
func _trace_row(dt: float, ph: String) -> void:
	var m: Array = _mon()
	if _mon_last.is_empty():
		_mon_last = m
	if dt >= 0.0:
		_trace.append([dt, int(_walk.get("lap", 1)), ph, int(_ev["adds"]), int(_ev["add_us"]), int(_ev["disp"]), int(_ev["grab_us"]),
			int(float(m[0]) - float(_mon_last[0])), int(float(m[1]) - float(_mon_last[1])), int(float(m[2]) - float(_mon_last[2])),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
	_mon_last = m
	_ev = {"adds": 0, "add_us": 0, "disp": 0, "grab_us": 0}


## Worker builds still running at quit would touch freed data (the 32.3a walk runs crashed at exit): wait for them.
func _exit_tree() -> void:
	for t: int in _tasks:
		WorkerThreadPool.wait_for_task_completion(t)
	_tasks.clear()


## One entry per tuft of a card surface (6 vertices per quad, all quads of a tuft share the UV2 anchor).
func _collect_tufts(arr: Array) -> void:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var u2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var last: Vector2 = Vector2(INF, INF)
	for i: int in range(0, v.size(), 6):
		if u2[i] == last:
			continue
		last = u2[i]
		# b0, t1, b1, b0, t0, t1: base y = v[i].y, height = t0.y - b0.y (flat cards: ~0)
		_vis.append([u2[i].x, u2[i].y, v[i].y, v[i + 4].y - v[i].y])


## Aşama 32.3a visibility + memory report (static cover, once the camera is placed). Generated tufts vs the ones the
## camera can actually show: in the view frustum, inside the dither fade (keep = 1 - smoothstep(near, far, distance
## to the golem), as clutter_card.gdshader), and their on-screen height in pixels at the capture size. Atlas: image
## formats and data size, the GPU texture format Godot created (proves whether compression reached the GPU), and
## Godot's texture / video memory counters.
func _cover_report() -> void:
	if not _atlas_tex.is_empty():
		var rd: RenderingDevice = RenderingServer.get_rendering_device()
		var gf: Array = []
		var mips: Array = []
		for t: Texture2D in [_atlas_tex[0], _atlas_tex[1]]:
			var rid: RID = RenderingServer.texture_get_rd_texture(t.get_rid())
			var tf: RDTextureFormat = rd.texture_get_format(rid) if rd != null and rid.is_valid() else null
			var fi: int = tf.format if tf != null else -1
			mips.append("%dx%d/%d" % [tf.width, tf.height, tf.mipmaps] if tf != null else "?")
			var fname: String = str(fi)
			for en: String in ClassDB.class_get_enum_constants("RenderingDevice", "DataFormat"):
				if ClassDB.class_get_integer_constant("RenderingDevice", en) == fi:
					fname = en.trim_prefix("DATA_FORMAT_")
			gf.append(fname)
		# theoretical GPU size from the format Godot created (bytes / texel) x size x mip chain (4/3)
		var theory: float = 0.0
		for i: int in 2:
			var bpt: float = 4.0
			if gf[i].begins_with("ETC2_R8G8B8A8") or gf[i].begins_with("BC3") or gf[i].begins_with("ASTC_4x4") or gf[i].begins_with("BC7"):
				bpt = 1.0
			elif gf[i].begins_with("ETC2_R8G8B8_") or gf[i].begins_with("BC1"):
				bpt = 0.5
			var parts: PackedStringArray = str(mips[i]).split("/")
			if parts.size() == 2:
				var wh: PackedStringArray = parts[0].split("x")
				theory += float(wh[0]) * float(wh[1]) * bpt * (4.0 / 3.0 if int(parts[1]) > 1 else 1.0)
		print("GOLEM_ATLAS compress=%s img_fmt=%s data_kb=%d gpu_fmt=%s/%s size_mips=%s/%s theory_kb=%d tex_mb=%.1f vmem_mb=%.1f" % [_atlas_tex[4], _atlas_tex[2], int(_atlas_tex[3]) / 1024,
			gf[0], gf[1], mips[0], mips[1], int(theory / 1024.0), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	if _vis.is_empty():
		return
	var c: Camera3D = get_viewport().get_camera_3d()
	if c == null:
		return
	var cc: Dictionary = _cfg["cover"]
	var cfg: Dictionary = CoverScatter.load_config(str(cc.get("config", "res://data/art/cover.json")))
	var fade: Array = cc.get("fade", cfg["quality"][str(cc.get("quality", "medium"))]["fade"])
	var near: float = float(fade[0])
	var far: float = float(fade[1])
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var fz: Vector2 = Vector2(_focus.x, _focus.z)
	var n_fr: int = 0
	var n_full: int = 0
	var n_dith: int = 0
	var n_hid: int = 0
	var eff: float = 0.0
	var px: PackedFloat32Array = PackedFloat32Array()
	for t: Array in _vis:
		var base: Vector3 = Vector3(float(t[0]), float(t[2]), float(t[1]))
		var h: float = maxf(float(t[3]), 0.02)
		var top: Vector3 = base + Vector3(0.0, h, 0.0)
		if not (c.is_position_in_frustum(base) or c.is_position_in_frustum(top)):
			continue
		n_fr += 1
		var d: float = Vector2(base.x, base.z).distance_to(fz)
		var keep: float = 1.0 - smoothstep(near, far, d)
		if keep >= 1.0:
			n_full += 1
		elif keep > 0.0:
			n_dith += 1
		else:
			n_hid += 1
			continue
		eff += keep
		if float(t[3]) > 0.02:
			px.append(absf(c.unproject_position(base).y - c.unproject_position(top).y))
	px.sort()
	var pq: Callable = func(q: float) -> float: return px[clampi(int(q * float(px.size())), 0, px.size() - 1)] if not px.is_empty() else 0.0
	var small: int = 0
	for p: float in px:
		if p < 8.0:
			small += 1
	print("GOLEM_VIS tufts=%d in_view=%d full=%d dither=%d faded_out=%d effective=%.0f fade=%.0f-%.0f view=%dx%d px_p10=%.1f px_med=%.1f px_p90=%.1f under8px=%.0f%%" % [
		_vis.size(), n_fr, n_full, n_dith, n_hid, eff, near, far, int(vs.x), int(vs.y), pq.call(0.1), pq.call(0.5), pq.call(0.9), 100.0 * float(small) / float(maxi(px.size(), 1))])
