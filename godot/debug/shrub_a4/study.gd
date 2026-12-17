extends Node3D
## A4 shrub pilot (Session 03H). Isolated study; earlier pilots (debug/bank_a1, debug/bridge_a2, debug/tree_a3 and
## its revision) are only loaded, never written. Production renderer, camera A (IsoCamera), ArtDirector grade and
## DayNight light as they are; the production world is only read (no map, placement, sim, collider or save change).
## Args after --: output directory, phase ("all", "look", "var", "mip", "perf", "world"), chosen candidate.
const DIR := "res://debug/shrub_a4/"
const A3R := "res://debug/tree_a3/rev/"
const A3 := "res://debug/tree_a3/"
const BANK := "res://debug/bank_a1/"
const LIB := "res://assets/materials/bark/"
const Kit = preload("res://debug/bridge_a2/kit.gd")
const CANDS: Array[String] = ["shrub_a", "shrub_b", "shrub_c"]
const VARS: Array[String] = ["shrub_v0", "shrub_v1", "shrub_v2"]
const K3 := "C:/Users/kemik/golem-ref/K3.png"
const D4 := "C:/Users/kemik/golem-ref/dark/d4.png"
## LOD switch distances (camera to shrub origin, m). Camera A targets sit ~26 m away; LOD2 ends at the Medium decor
## range (WorldView.decor_range 80 m), as the old bush.
const LOD_END: Array[float] = [34.0, 52.0, 80.0]
## A3R pine LOD distances (for the revised pines in the joint scene).
const PINE_END: Array[float] = [36.0, 58.0, 220.0]
## Leaf mip compensation variants: [mip_alpha, mip_cap, mip_start]. "fit" is the shader default.
const MIP := {"off": [0.0, 1.0, 0.0], "a3r": [0.1, 1.2, 5.0], "k035": [0.35, 99.0, 0.0], "fit": [0.25, 1.6, 4.0], "k02_s3": [0.2, 1.4, 3.0]}
var camera := IsoCamera.new()
var clock := DayNight.new()
var gen := WorldGen.new()
var folder: String
var phase := "all"
var best := "shrub_c"
var failed := false
var mats: Dictionary = {}
var stage := Node3D.new()
var ground := MeshInstance3D.new()
var heights: Dictionary = {}
var widths: Dictionary = {}
var meshes: Dictionary = {}
var old_mesh: Mesh
var old_mat: Material
var old_h := 1.4
var old_w := 2.0
var reach: Reach
var center: Vector3
var orient: Basis
var new_shrubs: Array[Node3D] = []
var new_pines: Array[Node3D] = []
var golem: GolemView
var metrics: Array[String] = []
var od_step := Color(0, 0, 0)
## Camera A screen right and towards-camera directions on the ground: rows run across the screen.
var right := Vector3.RIGHT
var fwd := Vector3.BACK


class Reach extends WorldView:
	## Production terrain, water, cover and bridge; decor near the bridge only. The old bushes (heath_dry) and the
	## old pines are split off so the new shrubs and the revised pines can stand at exactly the same instances.
	var focus := Vector3.ZERO
	var radius := 52.0
	var shrubs: Array[Layout.Inst] = []
	var pines: Array[Layout.Inst] = []
	var old_shrubs: Array[Node] = []
	var old_pines: Array[Node] = []

	func _build_art() -> void:
		_art_root = Node3D.new()
		add_child(_art_root)
		_build_bridges()
		var keep: Array[Layout.Inst] = []
		for it: Layout.Inst in _gen.layout.instances:
			if Vector2(it.x - focus.x, it.z - focus.z).length() > radius:
				continue
			var rk := ArtAssets.kind_for(DecorMeshes.kind_of(it.model), it.x, it.z)
			if rk.begins_with("asset:heath_dry|"):
				shrubs.append(it)
			elif rk.begins_with("asset:tree_pine|"):
				pines.append(it)
			else:
				keep.append(it)
		_build_decor(keep, "a4keep")
		old_shrubs = _build_decor(shrubs, "a4old")
		old_pines = _build_decor(pines, "a4oldpine")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	if args.size() > 1:
		phase = args[1]
	if args.size() > 2:
		best = args[2]
	DirAccess.make_dir_recursive_absolute(folder)
	var art := ArtDirector.new()
	add_child(art)
	art.setup(1)
	add_child(camera)
	add_child(clock)
	DayNight.hour = 12.0
	DayNight.time_scale = 0
	clock.setup(art, null, null, camera, null)
	clock.set_process(false)
	ArtDirector.ensure_materials()
	RenderingServer.global_shader_parameter_set("focus_pos", Vector3(0, -1000, 0))
	add_child(stage)
	var pad := PlaneMesh.new()
	pad.size = Vector2(220, 220)
	ground.mesh = pad
	var matte := StandardMaterial3D.new()
	matte.albedo_color = Color("#343536")
	matte.roughness = 0.97
	ground.material_override = matte
	stage.add_child(ground)
	golem = GolemView.new()
	add_child(golem)
	golem.pose(0, -1)
	golem.hide()
	game_view(Vector3.ZERO, 1.0)
	right = (camera.global_transform.basis.x * Vector3(1, 0, 1)).normalized()
	fwd = (camera.global_transform.basis.z * Vector3(1, 0, 1)).normalized()
	load_materials()
	load_shrubs()
	gen.build(Data.json)
	old_reference()
	set_hour(12)
	if phase in ["all", "look"]:
		await look()
	if phase in ["all", "var"]:
		await variations()
		await lods()
	if phase in ["all", "mip"]:
		await mip_study()
	if phase in ["all", "perf"]:
		await performance()
	if phase in ["all", "world"]:
		await world()
	var f := FileAccess.open(folder.path_join("metrics_" + phase + ".txt"), FileAccess.WRITE)
	f.store_string("\n".join(metrics))
	f.close()
	print("A4 finished failed=", failed)
	get_tree().quit(1 if failed else 0)


func note(line: String) -> void:
	print("A4 ", line)
	metrics.append(line)


# ------------------------------------------------------------------ assets

func tex_bytes(t: Texture2D) -> int:
	return t.get_image().get_data_size()


func leaf_mat(stem: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(DIR + "leaves.gdshader")
	m.set_shader_parameter("atlas", load(DIR + stem + "_albedo.png"))
	m.set_shader_parameter("atlas_normal", load(DIR + stem + "_normal.png"))
	ArtDirector.register(m, "pbr")
	m.set_shader_parameter("art_dust_amount", 0.0)
	m.set_shader_parameter("art_grime", 0.12)
	return m


func load_materials() -> void:
	var bark := ShaderMaterial.new()
	bark.shader = load(DIR + "bark.gdshader")
	var bark_bytes := 0
	for key: String in ["albedo", "normal", "orm"]:
		var t: Texture2D = load(LIB + key + ".webp")
		bark_bytes += tex_bytes(t)
		bark.set_shader_parameter(key + "_tex", t)
	ArtDirector.register(bark, "pbr")
	bark.set_shader_parameter("art_dust_amount", 0.0)
	bark.set_shader_parameter("gain", 2.6)
	note("texture bytes library bark (shared, already in the game) %d (%.2f MiB)" % [bark_bytes, bark_bytes / 1048576.0])
	for stem: String in ["leaf", "leaf_half"]:
		var bytes := 0
		for key: String in ["albedo", "normal"]:
			bytes += tex_bytes(load(DIR + stem + "_" + key + ".png"))
		note("texture bytes %s atlas (albedo+normal, mips) %d (%.2f MiB)" % [stem, bytes, bytes / 1048576.0])
		mats[stem] = {"shrub_bark": bark, "shrub_leaves": leaf_mat(stem)}
	# Revised A3 pine (A3R files, read only) for the joint scene.
	var pbark := ShaderMaterial.new()
	pbark.shader = load(A3R + "bark.gdshader")
	for key: String in ["albedo", "normal", "orm"]:
		pbark.set_shader_parameter(key + "_tex", load(A3 + "bark_full_" + key + ".png"))
	ArtDirector.register(pbark, "pbr")
	pbark.set_shader_parameter("art_dust_amount", 0.0)
	var needles := ShaderMaterial.new()
	needles.shader = load(A3R + "needles.gdshader")
	needles.set_shader_parameter("atlas", load(A3R + "needle_albedo.png"))
	needles.set_shader_parameter("atlas_normal", load(A3R + "needle_normal.png"))
	ArtDirector.register(needles, "pbr")
	needles.set_shader_parameter("art_dust_amount", 0.0)
	needles.set_shader_parameter("art_grime", 0.12)
	mats["pine"] = {"pine_bark": pbark, "pine_needles": needles}


func load_mesh(key: String, path: String) -> bool:
	if not ResourceLoader.exists(path):
		return false
	var root: Node = (load(path) as PackedScene).instantiate()
	var src := ArtAssets._find(root)
	var m: ArrayMesh = src.mesh
	var tris := {}
	for s: int in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		tris[m.surface_get_material(s).resource_name] = (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		if arr[Mesh.ARRAY_TANGENT] == null or arr[Mesh.ARRAY_COLOR] == null or arr[Mesh.ARRAY_TEX_UV2] == null:
			print("A4 missing channel ", key)
			failed = true
	meshes[key] = m
	var a := m.get_aabb()
	heights[key] = a.end.y
	widths[key] = maxf(a.size.x, a.size.z)
	note("mesh %s tris %s height %.2f width %.2f" % [key, str(tris), a.end.y, maxf(a.size.x, a.size.z)])
	root.free()
	return true


func load_shrubs() -> void:
	for c: String in CANDS:
		if not load_mesh(c + "_lod0", DIR + c + "_lod0.glb"):
			print("A4 missing ", c)
			failed = true
	for v: String in VARS:
		for l: int in 3:
			load_mesh(v + "_lod" + str(l), DIR + v + "_lod" + str(l) + ".glb")
	for l: int in 3:
		load_mesh("pine_r125_lod" + str(l), A3R + "pine_r125_lod" + str(l) + ".glb")


func old_reference() -> void:
	old_mesh = ArtAssets.mesh("asset:heath_dry|bush|wide")
	old_mat = ArtAssets.material("asset:heath_dry|bush|wide")
	var hs: Array[float] = []
	var ws: Array[float] = []
	var kinds := {}
	for it: Layout.Inst in gen.layout.instances:
		var rk := ArtAssets.kind_for(DecorMeshes.kind_of(it.model), it.x, it.z)
		if rk.begins_with("asset:heath_dry|"):
			var a := ArtAssets.mesh(rk).get_aabb()
			hs.append(a.size.y * it.scale)
			ws.append(maxf(a.size.x, a.size.z) * it.scale)
			kinds[rk] = int(kinds.get(rk, 0)) + 1
	hs.sort()
	ws.sort()
	if hs.size() > 0:
		old_h = hs[hs.size() / 2]
		old_w = ws[ws.size() / 2]
		note("world heath_dry instances %d by kind %s height min %.2f median %.2f max %.2f width median %.2f" % [hs.size(), str(kinds), hs[0], old_h, hs[-1], old_w])
	var a := old_mesh.get_aabb()
	var tris := 0
	for s: int in old_mesh.get_surface_count():
		tris += (old_mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	note("old heath_dry mesh tris %d unit height %.3f width %.3f, vertex colour, no texture" % [tris, a.size.y, maxf(a.size.x, a.size.z)])
	var gb := AABB()
	var first := true
	for mi: Node in golem.find_children("*", "MeshInstance3D", true, false):
		var g := (mi as MeshInstance3D)
		var bb := g.global_transform * g.get_aabb()
		gb = bb if first else gb.merge(bb)
		first = false
	note("golem height %.2f" % gb.size.y)


func shrub(stem: String, size: String = "leaf", leaves: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m: Mesh = meshes[stem]
	mi.mesh = m
	for s: int in m.get_surface_count():
		var fam := m.surface_get_material(s).resource_name
		mi.set_surface_override_material(s, leaves if leaves != null and fam == "shrub_leaves" else mats[size][fam])
	return mi


func old_shrub(h: float = -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = old_mesh
	mi.material_override = old_mat
	mi.scale = Vector3.ONE * (old_h if h < 0 else h) / old_mesh.get_aabb().size.y
	return mi


func pine(l: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m: Mesh = meshes["pine_r125_lod" + str(l)]
	mi.mesh = m
	for s: int in m.get_surface_count():
		mi.set_surface_override_material(s, mats["pine"][m.surface_get_material(s).resource_name])
	return mi


func lod_group(v: String, size: String = "leaf") -> Node3D:
	var g := Node3D.new()
	for l: int in 3:
		var mi := shrub(v + "_lod" + str(l), size)
		mi.visibility_range_begin = 0.0 if l == 0 else LOD_END[l - 1]
		mi.visibility_range_end = LOD_END[l]
		mi.visibility_range_begin_margin = 0.0 if l == 0 else 1.0
		mi.visibility_range_end_margin = 1.0
		g.add_child(mi)
	return g


func pine_group() -> Node3D:
	var g := Node3D.new()
	for l: int in 3:
		var mi := pine(l)
		mi.visibility_range_begin = 0.0 if l == 0 else PINE_END[l - 1]
		mi.visibility_range_end = PINE_END[l]
		mi.visibility_range_begin_margin = 0.0 if l == 0 else 1.5
		mi.visibility_range_end_margin = 1.5
		g.add_child(mi)
	return g


func variant(params: Dictionary, size: String = "leaf") -> ShaderMaterial:
	var m: ShaderMaterial = (mats[size]["shrub_leaves"] as ShaderMaterial).duplicate()
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


func fit(n: Node3D, key: String, h: float) -> Node3D:
	n.scale = Vector3.ONE * h / float(heights[key])
	return n


# ------------------------------------------------------------------ capture

func set_hour(hour: float) -> void:
	DayNight.hour = hour
	clock.apply_now(true)


func settle(count: int) -> void:
	for j: int in count:
		await RenderingServer.frame_post_draw


func shot(stem: String, frames: int = 10) -> void:
	await settle(frames)
	var img := get_viewport().get_texture().get_image()
	if img.save_png(folder.path_join(stem + ".png")) != OK:
		failed = true


func row(nodes: Array[Node3D], spacing: float, base := Vector3.ZERO) -> void:
	for i: int in nodes.size():
		nodes[i].position = base + right * (i - (nodes.size() - 1) * 0.5) * spacing
		stage.add_child(nodes[i])


func clear(nodes: Array[Node3D]) -> void:
	for n: Node3D in nodes:
		n.free()
	nodes.clear()


func game_view(target: Vector3, zoom: float) -> void:
	camera.debug_zoom = zoom
	camera.follow(target)


func eye(pos: Vector3, target: Vector3) -> void:
	camera.global_position = pos
	camera.look_at(target, Vector3.UP)


func with_golem(pos: Vector3, yaw: float = 0.6) -> void:
	golem.transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	golem.show()


func pair(a_path: String, b_img: Image, out: String) -> void:
	# Reference (left, local file only) next to a study frame (right) at the same height.
	var a := Image.load_from_file(a_path)
	if a == null:
		note("pair missing " + a_path)
		return
	var h := b_img.get_height()
	a.resize(int(a.get_width() * float(h) / a.get_height()), h, Image.INTERPOLATE_LANCZOS)
	a.convert(b_img.get_format())
	var img := Image.create_empty(a.get_width() + b_img.get_width() + 8, h, false, b_img.get_format())
	img.fill(Color(0.08, 0.09, 0.09))
	img.blit_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i.ZERO)
	img.blit_rect(b_img, Rect2i(Vector2i.ZERO, b_img.get_size()), Vector2i(a.get_width() + 8, 0))
	img.save_png(folder.path_join(out + ".png"))


# ------------------------------------------------------------------ looks: the old bush and the three candidates

func look() -> void:
	# Natural sizes: the old bush at the world median height, each candidate as generated.
	var nodes: Array[Node3D] = [old_shrub()]
	for c: String in CANDS:
		nodes.append(shrub(c + "_lod0"))
	row(nodes, 4.2)
	game_view(Vector3(0, 0.8, 0), 0.62)
	await shot("cands_game")
	front(19.0, 1.3, Vector3(0, 0.9, 0))
	await shot("cands_eye")
	with_golem(right * -8.6 + fwd * 1.0, 0.5)
	game_view(Vector3(0, 0.8, 0), 0.75)
	await shot("cands_golem_game")
	front(20.0, 1.6, right * -1.5 + Vector3(0, 1.1, 0))
	await shot("cands_golem_eye")
	golem.hide()
	for h: Array in [[18.5, "dusk"], [23.0, "night"]]:
		set_hour(h[0])
		game_view(Vector3(0, 0.8, 0), 0.62)
		await shot("cands_" + str(h[1]))
	set_hour(12)
	clear(nodes)
	# Each candidate close: game camera close, the stool and roots, the foliage; the old bush close for comparison.
	for c: String in CANDS + ["old"]:
		nodes = [old_shrub() if c == "old" else shrub(c + "_lod0")]
		row(nodes, 0)
		var top: float = old_h if c == "old" else float(heights[c + "_lod0"])
		game_view(Vector3(0, top * 0.45, 0), 0.26)
		await shot(c + "_game_close")
		eye(Vector3(1.1, 0.5, 1.3), Vector3(0, 0.12, 0))
		await shot(c + "_base_close")
		eye(Vector3(1.6, top * 0.9, 2.2), Vector3(0, top * 0.62, 0))
		await shot(c + "_foliage_close")
		clear(nodes)
	# Golem scale: golem with each candidate, game camera.
	nodes = []
	for c: String in CANDS:
		nodes.append(shrub(c + "_lod0"))
	row(nodes, 3.6)
	with_golem(fwd * 2.4, 0.2)
	game_view(Vector3(0, 1.0, 0.8), 0.5)
	await shot("cands_golem_close")
	golem.hide()
	clear(nodes)


# ------------------------------------------------------------------ variations and LODs of the chosen candidate

func have_vars() -> bool:
	for v: String in VARS:
		if not meshes.has(v + "_lod2"):
			note("variations missing " + v)
			return false
	return true


func variations() -> void:
	if not have_vars():
		return
	var nodes: Array[Node3D] = [old_shrub()]
	for v: String in VARS:
		nodes.append(shrub(v + "_lod0"))
	row(nodes, 4.0)
	game_view(Vector3(0, 0.8, 0), 0.62)
	await shot("var_game")
	front(19.0, 1.3, Vector3(0, 0.9, 0))
	await shot("var_eye")
	with_golem(right * -8.2 + fwd * 1.0, 0.5)
	game_view(Vector3(0, 0.8, 0), 0.75)
	await shot("var_golem_game")
	golem.hide()
	for h: Array in [[18.5, "dusk"], [23.0, "night"]]:
		set_hour(h[0])
		game_view(Vector3(0, 0.8, 0), 0.62)
		await shot("var_" + str(h[1]))
	set_hour(12)
	clear(nodes)
	# Four directions of v0.
	var sheet: Image
	for k: int in 4:
		nodes = [shrub("shrub_v0_lod0")]
		row(nodes, 0)
		nodes[0].rotation.y = k * PI * 0.5
		game_view(Vector3(0, 0.8, 0), 0.24)
		await settle(10)
		var img := get_viewport().get_texture().get_image()
		var crop := img.get_region(Rect2i(img.get_width() / 4, 0, img.get_width() / 2, img.get_height()))
		if k == 0:
			sheet = Image.create_empty(crop.get_width() * 4, crop.get_height(), false, crop.get_format())
		sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), Vector2i(crop.get_width() * k, 0))
		clear(nodes)
	sheet.save_png(folder.path_join("directions.png"))
	# A loose group of the three variations, mixed scale and rotation, with the golem.
	nodes = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4404
	for i: int in 9:
		var g := lod_group(VARS[i % 3])
		g.transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.15)), Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-4, 4)))
		nodes.append(g)
		stage.add_child(g)
	with_golem(Vector3(0.5, 0, 1.0), 0.3)
	game_view(Vector3(0, 0.8, 0), 0.8)
	await shot("var_group_golem")
	golem.hide()
	clear(nodes)


func lods() -> void:
	if not have_vars():
		return
	var nodes: Array[Node3D] = []
	for l: int in 3:
		nodes.append(shrub("shrub_v0_lod" + str(l)))
	row(nodes, 3.6)
	game_view(Vector3(0, 0.8, 0), 0.5)
	await shot("lod_game")
	front(14.0, 1.2, Vector3(0, 0.8, 0))
	await shot("lod_eye")
	game_view(Vector3(0, 0.8, 0), 1.6)
	await shot("lod_far")
	clear(nodes)
	nodes = [shrub("shrub_v0_lod0", "leaf"), shrub("shrub_v0_lod0", "leaf_half")]
	row(nodes, 3.4)
	game_view(Vector3(0, 0.8, 0), 0.4)
	await shot("tex_1024_512")
	clear(nodes)
	# Continuity: each LOD alone at the switch distances, shrub pixels against an empty frame.
	ground.hide()
	var strip: Image
	for d: float in [LOD_END[0], LOD_END[1]]:
		eye(Vector3(0, 0.45 * d, d), Vector3(0, 0.8, 0))
		await settle(8)
		var empty := get_viewport().get_texture().get_image()
		for l: int in 3:
			nodes = [shrub("shrub_v0_lod" + str(l))]
			row(nodes, 0)
			await settle(8)
			var img := get_viewport().get_texture().get_image()
			var px := 0
			var sum := Vector3.ZERO
			var ymin := img.get_height()
			for y: int in range(0, img.get_height(), 2):
				for x: int in range(0, img.get_width(), 2):
					var c := img.get_pixel(x, y)
					var e := empty.get_pixel(x, y)
					if absf(c.r - e.r) + absf(c.g - e.g) + absf(c.b - e.b) > 0.04:
						px += 4
						sum += Vector3(c.r, c.g, c.b)
						ymin = mini(ymin, y)
			var mean := sum / maxf(px / 4.0, 1.0)
			note("lod continuity d%d lod%d px %d mean_rgb %.3f %.3f %.3f top_row %d" % [int(d), l, px, mean.x, mean.y, mean.z, ymin])
			if d == LOD_END[0]:
				var w := img.get_width()
				var hh := img.get_height()
				var crop := img.get_region(Rect2i(w * 3 / 8, hh * 3 / 8, w / 4, hh / 4))
				crop.resize(crop.get_width() * 2, crop.get_height() * 2, Image.INTERPOLATE_NEAREST)
				if l == 0:
					strip = Image.create_empty(crop.get_width() * 3, crop.get_height(), false, crop.get_format())
				strip.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), Vector2i(crop.get_width() * l, 0))
			clear(nodes)
	strip.save_png(folder.path_join("lod_switch_crops.png"))
	ground.show()
	# Motion: zoom sweep across both switches, LOD colour coded and plain.
	DirAccess.make_dir_recursive_absolute(folder.path_join("motion"))
	var tints: Array[Color] = [Color(1.6, 0.6, 0.6), Color(0.6, 1.6, 0.6), Color(0.6, 0.6, 1.8)]
	nodes = []
	for i: int in 5:
		var g := lod_group(VARS[i % 3])
		g.position = Vector3((i - 2) * 3.4, 0, 0)
		nodes.append(g)
		stage.add_child(g)
	for viz: bool in [false, true]:
		if viz:
			for g: Node3D in nodes:
				for l: int in 3:
					var mi: MeshInstance3D = g.get_child(l)
					mi.set_surface_override_material(1, variant({"tint": tints[l]}))
		for i: int in 30:
			game_view(Vector3(0, 0.8, 0), lerpf(0.7, 3.2, i / 29.0))
			await settle(3)
			get_viewport().get_texture().get_image().save_png(folder.path_join("motion/%s%02d.png" % ["lodviz" if viz else "zoom", i]))
	clear(nodes)


func mip_study() -> void:
	var stem := "shrub_v0_lod0" if meshes.has("shrub_v0_lod0") else best + "_lod0"
	var keys: Array = MIP.keys()
	note("mip order left to right " + str(keys))
	for zoom: float in [0.7, 1.4, 2.4]:
		var nodes: Array[Node3D] = []
		for k: String in keys:
			nodes.append(shrub(stem, "leaf", variant({"mip_alpha": MIP[k][0], "mip_cap": MIP[k][1], "mip_start": MIP[k][2]})))
		row(nodes, 3.4)
		game_view(Vector3(0, 0.8, 0), zoom)
		await shot("mip_z%d" % int(zoom * 10))
		clear(nodes)


# ------------------------------------------------------------------ cost

func measure(label: String) -> float:
	# 2 x 90 frames after a 30 frame settle; the lower of the two medians.
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	await settle(30)
	var times: Array[float] = []
	var best_t := INF
	for pass_i: int in 2:
		var run: Array[float] = []
		for j: int in 90:
			await settle(1)
			run.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		run.sort()
		if run[45] < best_t:
			best_t = run[45]
			times = run
	var v := get_viewport()
	note("bench %s gpu_median_ms %.3f p90 %.3f draws %d shadow_draws %d prims %d shadow_prims %d" % [label, best_t, times[81],
		v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		v.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		v.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])
	return best_t


func coverage(label: String) -> void:
	# Overdraw view: covered screen pixels and mean fragment layers of what is on stage (ground hidden).
	var v := get_viewport()
	ground.hide()
	v.debug_draw = Viewport.DEBUG_DRAW_OVERDRAW
	if od_step.r + od_step.g + od_step.b == 0.0:
		var quad := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(400, 400)
		quad.mesh = qm
		add_child(quad)
		quad.global_transform = camera.global_transform.translated_local(Vector3(0, 0, -10))
		await settle(8)
		var cal := v.get_texture().get_image()
		od_step = cal.get_pixel(cal.get_width() / 2, cal.get_height() / 2)
		quad.free()
		note("overdraw step " + str(od_step))
	await settle(8)
	var img := v.get_texture().get_image()
	var covered := 0
	var sum := 0.0
	for y: int in range(0, img.get_height(), 3):
		for x: int in range(0, img.get_width(), 3):
			var c := img.get_pixel(x, y)
			var layers := (c.r + c.g + c.b) / maxf(od_step.r + od_step.g + od_step.b, 0.0001)
			if layers > 0.5:
				covered += 1
				sum += layers
	note("coverage %s covered_px %d mean_layers %.2f fragments %d" % [label, covered * 9, sum / maxf(covered, 1), int(sum * 9)])
	img.save_png(folder.path_join("od_" + label + ".png"))
	v.debug_draw = Viewport.DEBUG_DRAW_DISABLED
	ground.show()


func surface_only(m: Mesh, fam: String) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s: int in m.get_surface_count():
		if m.surface_get_material(s).resource_name == fam:
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(s))
			out.surface_set_material(out.get_surface_count() - 1, m.surface_get_material(s))
	return out


func layout(count: int) -> Array[Vector3]:
	# Same placement for every model: a jittered grid (2.9 m) centred on the origin.
	var cols := 1 if count == 1 else (5 if count == 20 else 10)
	var rows := count / cols
	var rng := RandomNumberGenerator.new()
	rng.seed = 4400 + count
	var out: Array[Vector3] = []
	for i: int in count:
		var gx := i % cols
		var gz := i / cols
		var j := Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6)) if count > 1 else Vector3.ZERO
		out.append(Vector3((gx - (cols - 1) * 0.5) * 2.9, 0, (gz - (rows - 1) * 0.5) * 2.9) + j)
	return out


func xforms(pts: Array[Vector3], s: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i: int in pts.size():
		out.append(Transform3D(Basis(Vector3.UP, i * 2.39).scaled(Vector3.ONE * s), pts[i]))
	return out


func mm_of(mesh: Mesh, xf: Array[Transform3D], size: String, leaves: Material = null, override: Material = null) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = override != null and override == old_mat
	var copy := mesh.duplicate() as Mesh
	if override == null:
		for s: int in copy.get_surface_count():
			var fam := mesh.surface_get_material(s).resource_name
			copy.surface_set_material(s, leaves if leaves != null and fam == "shrub_leaves" else mats[size][fam])
	mm.mesh = copy
	mm.instance_count = xf.size()
	for i: int in xf.size():
		mm.set_instance_transform(i, xf[i])
		if mm.use_colors:
			mm.set_instance_color(i, Color(1, 1, 1))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if override != null:
		mmi.material_override = override
	return mmi


func bench_mm(label: String, mmi: MultiMeshInstance3D, cover: bool = false) -> float:
	stage.add_child(mmi)
	var t := await measure(label)
	if cover:
		await coverage(label)
	mmi.free()
	return t


func performance() -> void:
	# Isolated PC comparison (shadows on as at Medium). Not a device measurement. Every model at the same height
	# (the world median of the old bush), same placement and camera per count.
	var h := old_h
	var views := {1: 0.32, 20: 0.9, 100: 1.7}
	var models: Array[String] = ["old"]
	models.append_array(CANDS)
	if have_vars():
		models.append_array(["shrub_v0_lod0", "shrub_v0_lod1", "shrub_v0_lod2"] as Array[String])
	for count: int in [1, 20, 100]:
		var pts := layout(count)
		game_view(Vector3(0, 0.6, 0), views[count])
		await measure("warmup_x%d" % count)
		await measure("empty_x%d" % count)
		for m: String in models:
			var key := m if m.contains("_lod") else m + "_lod0"
			var mmi: MultiMeshInstance3D
			if m == "old":
				mmi = mm_of(old_mesh, xforms(pts, h / old_mesh.get_aabb().size.y), "", null, old_mat)
			else:
				mmi = mm_of(meshes[key], xforms(pts, h / float(heights[key])), "leaf")
			await bench_mm("x%d_%s" % [count, m], mmi, true)
		if count == 20:
			var stem := "shrub_v0_lod0" if meshes.has("shrub_v0_lod0") else best + "_lod0"
			var mesh: Mesh = meshes[stem]
			var s := h / float(heights[stem])
			await bench_mm("x20_%s_bark_only" % stem, mm_of(surface_only(mesh, "shrub_bark"), xforms(pts, s), "leaf"), true)
			var lv := surface_only(mesh, "shrub_leaves")
			await bench_mm("x20_%s_leaves_only" % stem, mm_of(lv, xforms(pts, s), "leaf"), true)
			var opaque := StandardMaterial3D.new()
			opaque.albedo_color = Color(0.2, 0.25, 0.12)
			opaque.cull_mode = BaseMaterial3D.CULL_DISABLED
			await bench_mm("x20_%s_leaves_opaque_cards" % stem, mm_of(lv, xforms(pts, s), "", null, opaque))
			await bench_mm("x20_%s_leaves_mip_off" % stem, mm_of(lv, xforms(pts, s), "leaf", variant({"mip_alpha": 0.0, "mip_cap": 1.0})))
			await bench_mm("x20_%s_leaves_a3r_mip" % stem, mm_of(lv, xforms(pts, s), "leaf", variant({"mip_alpha": 0.1, "mip_cap": 1.2, "mip_start": 5.0})))
			var sh := mm_of(mesh, xforms(pts, s), "leaf")
			sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			await bench_mm("x20_%s_noshadow" % stem, sh)
			await bench_mm("x20_%s_atlas512" % stem, mm_of(mesh, xforms(pts, s), "leaf_half"))
			var mmi2 := mm_of(mesh, xforms(pts, s), "leaf")
			stage.add_child(mmi2)
			await shot("perf_x20_new")
			mmi2.free()
			mmi2 = mm_of(old_mesh, xforms(pts, h / old_mesh.get_aabb().size.y), "", null, old_mat)
			stage.add_child(mmi2)
			await shot("perf_x20_old")
			mmi2.free()
		if count == 100:
			var stem := "shrub_v0_lod0" if meshes.has("shrub_v0_lod0") else best + "_lod0"
			var mmi3 := mm_of(meshes[stem], xforms(pts, h / float(heights[stem])), "leaf")
			stage.add_child(mmi3)
			await shot("perf_x100_new")
			mmi3.free()


# ------------------------------------------------------------------ world: bridge (A2), rock (A1), pine (A3R), shrubs

func fit_scale(v: String, h: float, w: float) -> float:
	# The bush kind is placed "wide" in production (footprint fitted); the new shrub matches the old instance by the
	# geometric mean of its height and width ratios (so a narrow variation is not shrunk below the old mass).
	return sqrt(h / float(heights[v + "_lod0"]) * w / float(widths[v + "_lod0"]))


func pick(h: float, w: float, x: float, z: float) -> String:
	# Variations whose scale to this instance height stays natural (0.7-1.35), one chosen by a position hash;
	# none fits -> the nearest height.
	var ok: Array[String] = []
	var v: String = VARS[0]
	for cand: String in VARS:
		var s := fit_scale(cand, h, w)
		if s >= 0.7 and s <= 1.35:
			ok.append(cand)
		if absf(float(heights[cand + "_lod0"]) - h) < absf(float(heights[v + "_lod0"]) - h):
			v = cand
	if ok.is_empty():
		return v
	return ok[absi(int(floor(x * 3.7)) * 92837111 ^ int(floor(z * 2.9)) * 689287499) % ok.size()]


func build_new() -> void:
	for g: Node3D in new_shrubs + new_pines:
		g.free()
	new_shrubs.clear()
	new_pines.clear()
	var used := {}
	var hs: Array[float] = []
	for it: Layout.Inst in reach.shrubs:
		var rk := ArtAssets.kind_for(DecorMeshes.kind_of(it.model), it.x, it.z)
		var oa := ArtAssets.mesh(rk).get_aabb()
		var h := oa.size.y * it.scale
		var w := maxf(oa.size.x, oa.size.z) * it.scale
		var ref := DecorMeshes.mesh(rk.get_slice("|", 1)).get_aabb()
		var v := pick(h, w, it.x, it.z)
		var g := lod_group(v)
		var s := fit_scale(v, h, w)
		g.transform = Transform3D(Basis(Vector3.UP, it.rot_y).scaled(Vector3.ONE * s), Vector3(it.x, it.y - 0.03 * ref.size.y * it.scale, it.z))
		reach.add_child(g)
		new_shrubs.append(g)
		used[v] = int(used.get(v, 0)) + 1
		hs.append(float(heights[v + "_lod0"]) * s)
	for it: Layout.Inst in reach.pines:
		# A3R joint scene rule (factor 1.25 of the old pine height), revised pine r125 only.
		var rk := ArtAssets.kind_for(DecorMeshes.kind_of(it.model), it.x, it.z)
		var h := ArtAssets.mesh(rk).get_aabb().size.y * it.scale * 1.25
		var ref := DecorMeshes.mesh(rk.get_slice("|", 1)).get_aabb()
		var g := pine_group()
		var s := h / float(heights["pine_r125_lod0"])
		g.transform = Transform3D(Basis(Vector3.UP, it.rot_y).scaled(Vector3.ONE * s), Vector3(it.x, it.y - 0.03 * ref.size.y * it.scale, it.z))
		reach.add_child(g)
		new_pines.append(g)
	hs.sort()
	note("world shrubs %d %s new height min %.2f median %.2f max %.2f pines %d" % [reach.shrubs.size(), str(used), hs[0], hs[hs.size() / 2], hs[-1], reach.pines.size()])


func show_new(on: bool) -> void:
	for g: Node3D in new_shrubs:
		g.visible = on
	for n: Node in reach.old_shrubs:
		(n as Node3D).visible = not on


func world() -> void:
	if not have_vars():
		return
	stage.hide()
	reach = Reach.new()
	var b := gen.terrain.bridges[0]
	center = Vector3(b.x, b.deck_y, b.z)
	orient = Basis(Vector3.UP, atan2(b.dx, b.dz))
	reach.focus = center
	add_child(reach)
	reach.setup(gen, Data.json("themes")[gen.world_def["theme"]], 1)
	reach.load_radius = 3
	reach.update_focus(b.x, b.z, true)
	(reach._art_root.get_child(0) as MeshInstance3D).hide()
	var full := Kit.materials("oak")
	var kit := Kit.new(0)
	var mesh := kit.assemble(2 * b.half_len, 2 * b.half_wid)
	for s: int in mesh.get_surface_count():
		mesh.surface_set_material(s, full[mesh.surface_get_name(s)])
	var bridge := MeshInstance3D.new()
	bridge.mesh = mesh
	bridge.transform = Transform3D(orient, center)
	add_child(bridge)
	add_rocks()
	build_new()
	for n: Node in reach.old_pines:
		(n as Node3D).visible = false
	var gpos := center + orient * Vector3(0, 0, -5.6)
	golem.transform = Transform3D(orient.rotated(Vector3.UP, PI), gpos)
	golem.show()
	RenderingServer.global_shader_parameter_set("focus_pos", gpos)
	# Nearest shrub to the bridge end for the close views.
	var near := center
	var best_d := INF
	for g: Node3D in new_shrubs:
		var d := g.position.distance_to(gpos)
		if d < best_d:
			best_d = d
			near = g.position
	note("world nearest shrub to the golem %.1f m at %s" % [best_d, str(near)])
	for label: String in ["day", "dusk", "night"]:
		set_hour({"day": 12.0, "dusk": 18.5, "night": 23.0}[label])
		show_new(false)
		game_view(gpos, 1.0)
		await shot("world_old_" + label, 14)
		show_new(true)
		await shot("world_new_" + label, 14)
		if label == "day":
			pair(K3, get_viewport().get_texture().get_image(), "ref_k3_pair")
	set_hour(12)
	game_view(near, 0.45)
	await shot("world_new_shrub_close", 14)
	show_new(false)
	await shot("world_old_shrub_close", 14)
	show_new(true)
	camera.global_position = near + Vector3(4.5, 1.7, 5.5)
	camera.look_at(near + Vector3(0, 0.8, 0), Vector3.UP)
	await shot("world_new_shrub_eye", 14)
	pair(D4, get_viewport().get_texture().get_image(), "ref_d4_pair")
	show_new(false)
	await shot("world_old_shrub_eye", 14)
	show_new(true)
	camera.global_position = center + orient * Vector3(-6, 3.2, 14)
	camera.look_at(center + Vector3.UP * 2.0, Vector3.UP)
	await shot("world_new_reach_eye")
	game_view(gpos, 1.0)
	await measure("world_new_day")
	show_new(false)
	await measure("world_old_day")
	show_new(true)
	DirAccess.make_dir_recursive_absolute(folder.path_join("motion"))
	for i: int in 36:
		game_view(center + orient * Vector3(0, 0, lerpf(-14.0, 12.0, i / 35.0)), 1.0)
		await settle(3)
		get_viewport().get_texture().get_image().save_png(folder.path_join("motion/walk%02d.png" % i))


func add_rocks() -> void:
	# A1 accepted rock (c3) as the A3R joint scene placed it.
	var scene: Node = (load(BANK + "c3_lod0.glb") as PackedScene).instantiate()
	var rock := ArtAssets._find(scene)
	var mat: ShaderMaterial = ArtDirector.pbr_mat("rock").duplicate()
	for key: String in ["albedo", "normal", "orm"]:
		mat.set_shader_parameter(key + "_tex", load(BANK + "c3_" + key + ".png"))
	for offset: Vector3 in [Vector3(2.9, 0, 3.2), Vector3(-3.5, 0, -3.3), Vector3(3.65, 0, -2.65), Vector3(-2.8, 0, 2.63)]:
		var mi := MeshInstance3D.new()
		mi.mesh = rock.mesh
		mi.material_override = mat
		mi.scale = Vector3.ONE * (.68 if offset.z > 0 else .52)
		mi.rotation.y = offset.x
		var p := center + orient * offset
		p.y = gen.terrain.height_grid(p.x, p.z) - .16
		mi.position = p
		reach.add_child(mi)
	scene.free()


func front(dist: float, h: float, target: Vector3) -> void:
	# Eye-level view from the camera A side (the row runs across the frame).
	eye(target + fwd * dist + Vector3(0, h - target.y, 0), target)
