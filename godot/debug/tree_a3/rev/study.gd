extends Node3D
## A3 pine revision (Session 03G). Isolated study next to the A3 pilot (godot/debug/tree_a3/, kept as it was):
## production renderer, camera A (IsoCamera), ArtDirector grade and DayNight light as they are; the production world
## is only read. Args after --: output directory, phase ("all", "look", "mip", "perf", "forest", "world").
const DIR := "res://debug/tree_a3/rev/"
const A3 := "res://debug/tree_a3/"
const BANK := "res://debug/bank_a1/"
const Kit = preload("res://debug/bridge_a2/kit.gd")
const SIZES: Array[String] = ["pine_r100", "pine_r125", "pine_r150"]
const VARS: Array[String] = ["pine_r125", "pine_rv1", "pine_rv2"]
const POOL: Array[String] = ["pine_r100", "pine_r125", "pine_r150", "pine_rv1", "pine_rv2"]
const OLD_B := "a3:pine_v0"
## LOD switch distances (camera to tree origin, m), as A3. Camera A targets sit ~26 m away.
const LOD_END: Array[float] = [36.0, 58.0, 220.0]
## Needle mip compensation variants: [mip_alpha, mip_cap, mip_start]. "fit" is the shader default.
const MIP := {"k035": [0.35, 99.0, 0.0], "k015": [0.15, 99.0, 0.0], "off": [0.0, 1.0, 0.0], "k035_cap15": [0.35, 1.5, 0.0], "fit": [0.1, 1.2, 5.0]}
var camera := IsoCamera.new()
var clock := DayNight.new()
var gen := WorldGen.new()
var folder: String
var phase := "all"
var failed := false
var mats: Dictionary = {}
var stage := Node3D.new()
var ground := MeshInstance3D.new()
var heights: Dictionary = {}
var meshes: Dictionary = {}
var old_mesh: Mesh
var old_mat: Material
var old_height := 5.5
var reach: Reach
var center: Vector3
var orient: Basis
var new_trees: Array[Node3D] = []
var golem: GolemView
var metrics: Array[String] = []
var od_step := Color(0, 0, 0)


class Reach extends WorldView:
	## Production terrain, water, cover and bridge; decor near the bridge only, pines split off so the old and the
	## new pines can be shown at exactly the same instances.
	var focus := Vector3.ZERO
	var radius := 48.0
	var pines: Array[Layout.Inst] = []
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
			if rk.begins_with("asset:tree_pine|"):
				pines.append(it)
			else:
				keep.append(it)
		_build_decor(keep, "a3keep")
		old_pines = _build_decor(pines, "a3old")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	if args.size() > 1:
		phase = args[1]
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
	# No golem near the trees on the neutral stage: keep the foreground dither away.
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
	load_materials()
	load_trees()
	gen.build(Data.json)
	old_reference()
	set_hour(12)
	if phase in ["all", "look"]:
		await compare()
		await variations()
		await close_ups()
		await lods()
	if phase in ["all", "mip"]:
		await mip_study()
	if phase in ["all", "perf"]:
		await performance()
		await overdraw()
	if phase in ["all", "forest"]:
		await forest()
	if phase in ["all", "world"]:
		await world()
	var f := FileAccess.open(folder.path_join("metrics_" + phase + ".txt"), FileAccess.WRITE)
	f.store_string("\n".join(metrics))
	f.close()
	print("A3R finished failed=", failed)
	get_tree().quit(1 if failed else 0)


func note(line: String) -> void:
	print("A3R ", line)
	metrics.append(line)


# ------------------------------------------------------------------ assets

func needle_mat(dir: String, stem: String, shader: String) -> ShaderMaterial:
	var needles := ShaderMaterial.new()
	needles.shader = load(shader)
	needles.set_shader_parameter("atlas", load(dir + stem + "_albedo.png"))
	needles.set_shader_parameter("atlas_normal", load(dir + stem + "_normal.png"))
	ArtDirector.register(needles, "pbr")
	needles.set_shader_parameter("art_dust_amount", 0.0)
	needles.set_shader_parameter("art_grime", 0.12)
	return needles


func load_materials() -> void:
	for size: String in ["1024", "512"]:
		var bark := ShaderMaterial.new()
		bark.shader = load(DIR + "bark.gdshader")
		var bytes := 0
		for key: String in ["albedo", "normal", "orm"]:
			var tex: Texture2D = load(A3 + ("bark_full_" if size == "1024" else "bark_half_") + key + ".png")
			bytes += tex.get_image().get_data_size()
			bark.set_shader_parameter(key + "_tex", tex)
		ArtDirector.register(bark, "pbr")
		bark.set_shader_parameter("art_dust_amount", 0.0)
		var stem := "needle" if size == "1024" else "needle_half"
		var needles := needle_mat(DIR, stem, DIR + "needles.gdshader")
		for key: String in ["albedo", "normal"]:
			bytes += (load(DIR + stem + "_" + key + ".png") as Texture2D).get_image().get_data_size()
		mats["rev" + size] = {"pine_bark": bark, "pine_needles": needles}
		note("texture bytes rev %s %d (%.2f MiB, mips included)" % [size, bytes, bytes / 1048576.0])
		if size == "1024":
			var a3bark := ShaderMaterial.new()
			a3bark.shader = load(A3 + "bark.gdshader")
			for key: String in ["albedo", "normal", "orm"]:
				a3bark.set_shader_parameter(key + "_tex", load(A3 + "bark_full_" + key + ".png"))
			ArtDirector.register(a3bark, "pbr")
			a3bark.set_shader_parameter("art_dust_amount", 0.0)
			mats["a3"] = {"pine_bark": a3bark, "pine_needles": needle_mat(A3, "needle", A3 + "needles.gdshader")}


func load_mesh(key: String, path: String) -> void:
	if not ResourceLoader.exists(path):
		print("A3R missing ", path)
		failed = true
		return
	var root: Node = (load(path) as PackedScene).instantiate()
	var src := ArtAssets._find(root)
	var m: ArrayMesh = src.mesh
	var tris := {}
	for s: int in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		tris[m.surface_get_material(s).resource_name] = (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		if arr[Mesh.ARRAY_TANGENT] == null or arr[Mesh.ARRAY_COLOR] == null or arr[Mesh.ARRAY_TEX_UV2] == null:
			print("A3R missing channel ", key)
			failed = true
	meshes[key] = m
	heights[key] = m.get_aabb().end.y
	note("mesh %s tris %s height %.2f" % [key, str(tris), m.get_aabb().end.y])
	root.free()


func load_trees() -> void:
	for t: String in POOL:
		for l: int in 3:
			load_mesh(t + "_lod" + str(l), DIR + t + "_lod" + str(l) + ".glb")
	for l: int in 3:
		load_mesh(OLD_B + "_lod" + str(l), A3 + "pine_v0_lod" + str(l) + ".glb")


func old_reference() -> void:
	old_mesh = ArtAssets.mesh("asset:tree_pine|pine|tall")
	old_mat = ArtAssets.material("asset:tree_pine|pine|tall")
	var hs: Array[float] = []
	for it: Layout.Inst in gen.layout.instances:
		var rk := ArtAssets.kind_for(DecorMeshes.kind_of(it.model), it.x, it.z)
		if rk.begins_with("asset:tree_pine|"):
			hs.append(ArtAssets.mesh(rk).get_aabb().size.y * it.scale)
	hs.sort()
	if hs.size() > 0:
		old_height = hs[hs.size() / 2]
		note("world pines %d height min %.2f median %.2f max %.2f" % [hs.size(), hs[0], old_height, hs[-1]])


func set_of(stem: String, size: String) -> Dictionary:
	return mats["a3"] if stem.begins_with("a3:") else mats["rev" + size]


func tree(stem: String, size: String = "1024", needles: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m: Mesh = meshes[stem]
	mi.mesh = m
	for s: int in m.get_surface_count():
		var fam := m.surface_get_material(s).resource_name
		mi.set_surface_override_material(s, needles if needles != null and fam == "pine_needles" else set_of(stem, size)[fam])
	return mi


func old_tree(h: float = -1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = old_mesh
	mi.material_override = old_mat
	mi.scale = Vector3.ONE * (old_height if h < 0 else h) / old_mesh.get_aabb().size.y
	return mi


func lod_group(v: String, size: String = "1024") -> Node3D:
	var g := Node3D.new()
	for l: int in 3:
		var mi := tree(v + "_lod" + str(l), size)
		mi.visibility_range_begin = 0.0 if l == 0 else LOD_END[l - 1]
		mi.visibility_range_end = LOD_END[l]
		mi.visibility_range_begin_margin = 0.0 if l == 0 else 1.5
		mi.visibility_range_end_margin = 1.5
		g.add_child(mi)
	return g


func variant(params: Dictionary, size: String = "1024") -> ShaderMaterial:
	var m: ShaderMaterial = (mats["rev" + size]["pine_needles"] as ShaderMaterial).duplicate()
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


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
		nodes[i].position = base + Vector3((i - (nodes.size() - 1) * 0.5) * spacing, 0, 0)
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


# ------------------------------------------------------------------ looks

func compare() -> void:
	# Old B (A3 variation v0) against the revision at the same height, then the three heights with the old cone
	# and the golem for scale.
	var nodes: Array[Node3D] = [tree(OLD_B + "_lod0"), tree("pine_r100_lod0")]
	row(nodes, 7.0)
	game_view(Vector3(0, 2.6, 0), 0.62)
	await shot("oldB_rev_game")
	eye(Vector3(0, 2.6, 17), Vector3(0, 3.2, 0))
	await shot("oldB_rev_eye")
	clear(nodes)
	nodes = [old_tree()]
	for t: String in SIZES:
		nodes.append(tree(t + "_lod0"))
	row(nodes, 8.0)
	with_golem(Vector3(-8.0, 0, 3.0))
	game_view(Vector3(0, 3.0, 0), 1.2)
	await shot("sizes_game")
	eye(Vector3(0, 3.2, 30), Vector3(0, 4.2, 0))
	await shot("sizes_eye")
	golem.hide()
	clear(nodes)


func variations() -> void:
	var nodes: Array[Node3D] = []
	for v: String in VARS:
		nodes.append(tree(v + "_lod0"))
	row(nodes, 8.0)
	game_view(Vector3(0, 3.0, 0), 0.95)
	await shot("var_game")
	eye(Vector3(0, 3.0, 26), Vector3(0, 4.0, 0))
	await shot("var_eye")
	set_hour(18.5)
	game_view(Vector3(0, 3.0, 0), 0.95)
	await shot("var_dusk")
	set_hour(23)
	await shot("var_night")
	set_hour(12)
	clear(nodes)
	var sheet: Image
	for k: int in 4:
		nodes = [tree("pine_r125_lod0")]
		row(nodes, 0)
		nodes[0].rotation.y = k * PI * 0.5
		game_view(Vector3(0, 3.4, 0), 0.5)
		await settle(10)
		var img := get_viewport().get_texture().get_image()
		var crop := img.get_region(Rect2i(img.get_width() / 4, 0, img.get_width() / 2, img.get_height()))
		if k == 0:
			sheet = Image.create_empty(crop.get_width() * 4, crop.get_height(), false, crop.get_format())
		sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), Vector2i(crop.get_width() * k, 0))
		clear(nodes)
	sheet.save_png(folder.path_join("directions.png"))


func close_ups() -> void:
	var nodes: Array[Node3D] = [tree("pine_r125_lod0")]
	row(nodes, 0)
	eye(Vector3(2.3, 1.2, 2.8), Vector3(0, 0.5, 0))
	await shot("trunk_close")
	eye(Vector3(-2.8, 1.0, -2.0), Vector3(0, 0.3, 0))
	await shot("roots_close")
	var top: float = heights["pine_r125_lod0"]
	eye(Vector3(3.8, top * 0.7, 3.2), Vector3(0, top * 0.66, 0))
	await shot("foliage_close")
	eye(Vector3(0.8, top * 0.4, 6.2), Vector3(0, top * 0.62, 0))
	await shot("crown_under")
	game_view(Vector3(0, 3.6, 0), 0.45)
	await shot("r125_game_close")
	clear(nodes)
	nodes = [tree(OLD_B + "_lod0")]
	row(nodes, 0)
	eye(Vector3(2.3, 1.2, 2.8), Vector3(0, 0.5, 0))
	await shot("oldB_trunk_close")
	clear(nodes)


func lods() -> void:
	var nodes: Array[Node3D] = []
	for l: int in 3:
		nodes.append(tree("pine_r125_lod" + str(l)))
	row(nodes, 8.0)
	game_view(Vector3(0, 3.0, 0), 0.95)
	await shot("lod_game")
	eye(Vector3(0, 3.0, 26), Vector3(0, 4.0, 0))
	await shot("lod_eye")
	game_view(Vector3(0, 3.0, 0), 2.2)
	await shot("lod_far")
	clear(nodes)
	nodes = [tree("pine_r125_lod0", "1024"), tree("pine_r125_lod0", "512")]
	row(nodes, 6.0)
	game_view(Vector3(0, 3.0, 0), 0.6)
	await shot("tex_1024_512")
	clear(nodes)
	# Continuity: each LOD alone at the A3 switch distances, tree pixels against an empty frame.
	ground.hide()
	for d: float in [36.0, 58.0]:
		eye(Vector3(0, 0.35 * d, d), Vector3(0, 3.5, 0))
		await settle(8)
		var empty := get_viewport().get_texture().get_image()
		for l: int in 3:
			nodes = [tree("pine_r125_lod" + str(l))]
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
					if absf(c.r - e.r) + absf(c.g - e.g) + absf(c.b - e.b) > 0.06:
						px += 4
						sum += Vector3(c.r, c.g, c.b)
						ymin = mini(ymin, y)
			var mean := sum / maxf(px / 4.0, 1.0)
			note("lod continuity d%d lod%d px %d mean_rgb %.3f %.3f %.3f top_row %d" % [int(d), l, px, mean.x, mean.y, mean.z, ymin])
			if d == 36.0:
				img.save_png(folder.path_join("lodcont_lod%d.png" % l))
			clear(nodes)
	ground.show()


func mip_study() -> void:
	# The same tree four times, needle mip compensation varied; near (A) and far (zoomed out) views.
	var keys: Array = MIP.keys()
	note("mip order left to right " + str(keys))
	for zoom: float in [1.0, 2.0]:
		var nodes: Array[Node3D] = []
		for k: String in keys:
			nodes.append(tree("pine_r125_lod0", "1024", variant({"mip_alpha": MIP[k][0], "mip_cap": MIP[k][1], "mip_start": MIP[k][2]})))
		row(nodes, 7.0)
		game_view(Vector3(0, 3.0, 0), zoom)
		await shot("mip_z%d" % int(zoom * 10))
		clear(nodes)
	# A3's B at its A3 setting (0.35, uncapped) against compensation off: the blob cause on the accepted pilot.
	var pair: Array[Node3D] = [tree(OLD_B + "_lod0")]
	var m: ShaderMaterial = (mats["a3"]["pine_needles"] as ShaderMaterial).duplicate()
	m.set_shader_parameter("mip_alpha", 0.0)
	pair.append(tree(OLD_B + "_lod0", "1024", m))
	row(pair, 8.0)
	game_view(Vector3(0, 3.0, 0), 2.0)
	await shot("mip_oldB_k035_off")
	clear(pair)
	# Shimmer: a slow zoom sweep, uncapped against capped side by side.
	DirAccess.make_dir_recursive_absolute(folder.path_join("motion"))
	pair = [tree("pine_r125_lod0", "1024", variant({"mip_alpha": 0.35, "mip_cap": 99.0, "mip_start": 0.0})), tree("pine_r125_lod0", "1024")]
	row(pair, 8.0)
	for i: int in 24:
		game_view(Vector3(0, 3.0, 0), lerpf(0.8, 2.4, i / 23.0))
		await settle(3)
		get_viewport().get_texture().get_image().save_png(folder.path_join("motion/mip%02d.png" % i))
	clear(pair)


# ------------------------------------------------------------------ cost

func measure(label: String) -> float:
	# 2 x 90 frames after a 30 frame settle; the lower of the two medians (a GPU clock change or a hitch in one pass
	# does not carry the result).
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	await settle(30)
	var times: Array[float] = []
	var best := INF
	for pass_i: int in 2:
		var run: Array[float] = []
		for j: int in 90:
			await settle(1)
			run.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		run.sort()
		if run[45] < best:
			best = run[45]
			times = run
	times.sort()
	var v := get_viewport()
	note("bench %s gpu_median_ms %.3f p90 %.3f draws %d shadow_draws %d prims %d shadow_prims %d" % [label, best, times[81],
		v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		v.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		v.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])
	return best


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


func grid(i: int, gap: float) -> Vector3:
	return Vector3((i % 5 - 2) * gap + (i / 5 % 2) * gap * 0.38, 0, (i / 5 - 1.5) * gap)


func mm_of(mesh: Mesh, xforms: Array[Transform3D], set_key: String, needles: Material = null, override: Material = null) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var copy := mesh.duplicate() as Mesh
	if override == null:
		for s: int in copy.get_surface_count():
			var fam := mesh.surface_get_material(s).resource_name
			copy.surface_set_material(s, needles if needles != null and fam == "pine_needles" else mats[set_key][fam])
	mm.mesh = copy
	mm.instance_count = xforms.size()
	for i: int in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if override != null:
		mmi.material_override = override
	return mmi


func grid20(gap: float, scale: float = 1.0) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for i: int in 20:
		out.append(Transform3D(Basis(Vector3.UP, i * 2.39).scaled(Vector3.ONE * scale), grid(i, gap)))
	return out


func bench_mm(label: String, mmi: MultiMeshInstance3D, cover: bool = false) -> float:
	stage.add_child(mmi)
	var t := await measure(label)
	if cover:
		await coverage(label)
	mmi.free()
	return t


func performance() -> void:
	# Isolated PC comparison at camera A (one view, shadows on as at Medium). Not a device measurement.
	game_view(Vector3(0, 1.5, 0), 1.0)
	await measure("warmup")
	var empty := await measure("empty")
	var gap := 4.2
	var r100: Mesh = meshes["pine_r100_lod0"]
	var a3b: Mesh = meshes[OLD_B + "_lod0"]
	# Like for like: A3 B and revised r100 have the same height (6.6 m); the old cone is scaled to it.
	await bench_mm("x20_old_cone_6.6m", mm_of(old_mesh, grid20(gap, 6.6 / old_mesh.get_aabb().size.y), "", null, old_mat), true)
	await bench_mm("x20_a3B_lod0", mm_of(a3b, grid20(gap), "a3"), true)
	await bench_mm("x20_a3B_lod0_bark_only", mm_of(surface_only(a3b, "pine_bark"), grid20(gap), "a3"))
	await bench_mm("x20_a3B_lod0_needles_only", mm_of(surface_only(a3b, "pine_needles"), grid20(gap), "a3"), true)
	var a3n: ShaderMaterial = (mats["a3"]["pine_needles"] as ShaderMaterial).duplicate()
	a3n.set_shader_parameter("mip_alpha", 0.0)
	await bench_mm("x20_a3B_lod0_needles_mipoff", mm_of(surface_only(a3b, "pine_needles"), grid20(gap), "a3", a3n))
	await bench_mm("x20_r100_lod0", mm_of(r100, grid20(gap), "rev1024"), true)
	await bench_mm("x20_r100_lod0_bark_only", mm_of(surface_only(r100, "pine_bark"), grid20(gap), "rev1024"), true)
	var nd := surface_only(r100, "pine_needles")
	await bench_mm("x20_r100_needles_only", mm_of(nd, grid20(gap), "rev1024"), true)
	var toggles := {
		"early_discard": {"early_discard": true},
		"pixel_grime": {"vertex_grime": false},
		"no_normal": {"use_normal": false},
		"no_wind": {"use_wind": false},
		"no_occlusion": {"use_occlusion": false},
		"no_grade": {"use_grade": false},
		"mip_k035_uncapped_a3": {"mip_alpha": 0.35, "mip_cap": 99.0, "mip_start": 0.0},
		"mip_off": {"mip_alpha": 0.0, "mip_cap": 1.0},
		"early_discard_and_vertex_grime": {"early_discard": true},
		"all_off": {"use_normal": false, "use_wind": false, "use_occlusion": false, "use_grade": false},
	}
	for k: String in toggles:
		await bench_mm("x20_r100_needles_" + k, mm_of(nd, grid20(gap), "rev1024", variant(toggles[k])))
	var sh := mm_of(nd, grid20(gap), "rev1024")
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	await bench_mm("x20_r100_needles_noshadow", sh)
	var opaque := StandardMaterial3D.new()
	opaque.albedo_color = Color(0.2, 0.3, 0.15)
	opaque.cull_mode = BaseMaterial3D.CULL_DISABLED
	await bench_mm("x20_r100_needles_opaque_cards", mm_of(nd, grid20(gap), "", null, opaque))
	await bench_mm("x20_r100_lod0_512", mm_of(r100, grid20(gap), "rev512"))
	var shadowless := mm_of(r100, grid20(gap), "rev1024")
	shadowless.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	await bench_mm("x20_r100_lod0_noshadow", shadowless)
	for l: int in [1, 2]:
		await bench_mm("x20_r100_lod%d" % l, mm_of(meshes["pine_r100_lod%d" % l], grid20(gap), "rev1024"), true)
	for t: String in ["pine_r125", "pine_r150"]:
		var g := gap * float(heights[t + "_lod0"]) / float(heights["pine_r100_lod0"])
		await bench_mm("x20_%s_lod0_gap%.1f" % [t.substr(5), g], mm_of(meshes[t + "_lod0"], grid20(g), "rev1024"), true)
	var mmi := mm_of(r100, grid20(gap), "rev1024")
	stage.add_child(mmi)
	await shot("perf_x20_r100")
	mmi.free()
	mmi = mm_of(a3b, grid20(gap), "a3")
	stage.add_child(mmi)
	await shot("perf_x20_a3B")
	mmi.free()
	note("empty frame %.3f ms" % empty)


func overdraw() -> void:
	game_view(Vector3(0, 3.2, 0), 0.5)
	for stem: String in [OLD_B + "_lod0", "pine_r100_lod0", "pine_r125_lod0", "pine_r125_lod1", "pine_r125_lod2"]:
		var nodes: Array[Node3D] = [tree(stem)]
		row(nodes, 0)
		await coverage("single_" + stem.replace(":", "_"))
		clear(nodes)


# ------------------------------------------------------------------ forest: mixed LOD as separate MultiMesh groups

func forest_points() -> Array[Vector3]:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6303
	var pts: Array[Vector3] = []
	for gx: int in range(-6, 7):
		for gz: int in range(-8, 6):
			if rng.randf() < 0.3:
				continue
			pts.append(Vector3(gx * 6.2 + rng.randf_range(-2.0, 2.0), 0, gz * 6.2 + rng.randf_range(-2.0, 2.0)))
	return pts


func forest_xf(i: int, p: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, i * 2.39).scaled(Vector3.ONE * (0.9 + 0.18 * fposmod(i * 0.618, 1.0))), p)


func forest_groups(pts: Array[Vector3]) -> Array[Node3D]:
	var nodes: Array[Node3D] = []
	for i: int in pts.size():
		var g := lod_group(VARS[i % 3])
		g.transform = forest_xf(i, pts[i])
		nodes.append(g)
		stage.add_child(g)
	return nodes


func forest() -> void:
	var pts := forest_points()
	for zoom: float in [1.0, 1.7]:
		game_view(Vector3(0, 1.5, 0), zoom)
		await settle(4)
		var cam := camera.global_position
		# Per variation and LOD the instance transforms; LOD by camera distance, as the visibility ranges pick it.
		var groups: Dictionary = {}
		var all0: Dictionary = {}
		var counts := [0, 0, 0]
		var cones: Array[Transform3D] = []
		for i: int in pts.size():
			var v: String = VARS[i % 3]
			var xf := forest_xf(i, pts[i])
			var d := cam.distance_to(pts[i])
			var l := 0 if d < LOD_END[0] else (1 if d < LOD_END[1] else 2)
			counts[l] += 1
			var key := v + "_lod" + str(l)
			if not groups.has(key):
				var arr: Array[Transform3D] = []
				groups[key] = arr
			(groups[key] as Array[Transform3D]).append(xf)
			if not all0.has(v):
				var arr0: Array[Transform3D] = []
				all0[v] = arr0
			(all0[v] as Array[Transform3D]).append(xf)
			var hs := xf.basis.get_scale().x * float(heights[v + "_lod0"]) / old_mesh.get_aabb().size.y
			cones.append(Transform3D(Basis(Vector3.UP, i * 2.39).scaled(Vector3.ONE * hs), pts[i]))
		var tag := "z%d" % int(zoom * 10)
		note("forest %s trees %d lod counts %s" % [tag, pts.size(), str(counts)])
		var cone := mm_of(old_mesh, cones, "", null, old_mat)
		stage.add_child(cone)
		await measure("forest_%s_old_cones_same_height" % tag)
		await shot("forest_%s_old" % tag)
		cone.free()
		var nodes: Array[Node3D] = []
		for v: String in all0:
			nodes.append(mm_of(meshes[v + "_lod0"], all0[v], "rev1024"))
		for n: Node3D in nodes:
			stage.add_child(n)
		await measure("forest_%s_all_lod0_mm%d" % [tag, nodes.size()])
		clear(nodes)
		for key: String in groups:
			nodes.append(mm_of(meshes[key], groups[key], "rev1024"))
		for n: Node3D in nodes:
			stage.add_child(n)
		await measure("forest_%s_mixed_lod_mm%d" % [tag, groups.size()])
		await shot("forest_%s_new" % tag)
		if zoom == 1.0:
			with_golem(Vector3(0, 0, 3.0))
			await shot("forest_golem_new")
			golem.hide()
		clear(nodes)
		nodes = forest_groups(pts)
		await measure("forest_%s_visibility_ranges_meshinstances" % tag)
		clear(nodes)
	var eye_nodes := forest_groups(pts)
	eye(Vector3(0, 3.5, 46), Vector3(0, 5.0, 0))
	await shot("forest_eye_new")
	clear(eye_nodes)


# ------------------------------------------------------------------ world: bridge, rocks, golem, production cover

func build_new(factor: float) -> void:
	for g: Node3D in new_trees:
		g.free()
	new_trees.clear()
	var used: Array[String] = []
	for it: Layout.Inst in reach.pines:
		var rk := ArtAssets.kind_for(DecorMeshes.kind_of(it.model), it.x, it.z)
		var h := ArtAssets.mesh(rk).get_aabb().size.y * it.scale * factor
		var ref := DecorMeshes.mesh(rk.get_slice("|", 1)).get_aabb()
		var v: String = POOL[0]
		for cand: String in POOL:
			if absf(float(heights[cand + "_lod0"]) - h) < absf(float(heights[v + "_lod0"]) - h):
				v = cand
		var g := lod_group(v)
		var s := h / float(heights[v + "_lod0"])
		g.transform = Transform3D(Basis(Vector3.UP, it.rot_y).scaled(Vector3.ONE * s), Vector3(it.x, it.y - 0.03 * ref.size.y * it.scale, it.z))
		reach.add_child(g)
		new_trees.append(g)
		used.append("%s s%.2f" % [v.substr(5), s])
	note("world factor %.2f pines %d %s" % [factor, reach.pines.size(), str(used)])


func world() -> void:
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
	var gpos := center + orient * Vector3(0, 0, -5.6)
	golem.transform = Transform3D(orient.rotated(Vector3.UP, PI), gpos)
	golem.show()
	RenderingServer.global_shader_parameter_set("focus_pos", gpos)
	show_new(false)
	game_view(gpos, 1.0)
	await shot("world_old", 14)
	for factor: float in [1.0, 1.25, 1.5]:
		build_new(factor)
		show_new(true)
		game_view(gpos, 1.0)
		await shot("world_x%d" % int(factor * 100), 14)
	build_new(1.25)
	show_new(true)
	for label: String in ["dusk", "night"]:
		set_hour({"dusk": 18.5, "night": 23.0}[label])
		game_view(gpos, 1.0)
		await shot("world_x125_" + label, 14)
		show_new(false)
		await shot("world_old_" + label, 14)
		show_new(true)
	set_hour(12)
	camera.global_position = center + orient * Vector3(10, 6, -7)
	camera.look_at(center, Vector3.UP)
	await shot("bank_x125")
	camera.global_position = center + orient * Vector3(-6, 3.2, 14)
	camera.look_at(center + Vector3.UP * 2.6, Vector3.UP)
	await shot("reach_eye_x125")
	show_new(false)
	await shot("reach_eye_old")
	show_new(true)
	game_view(center, 1.0)
	await measure("world_x125_day")
	show_new(false)
	await measure("world_old_day")
	show_new(true)
	await motion()


func show_new(on: bool) -> void:
	for g: Node3D in new_trees:
		g.visible = on
	for n: Node in reach.old_pines:
		(n as Node3D).visible = not on


func motion() -> void:
	DirAccess.make_dir_recursive_absolute(folder.path_join("motion"))
	for i: int in 36:
		var along := lerpf(-12.0, 12.0, i / 35.0)
		game_view(center + orient * Vector3(0, 0, along), 1.0)
		await settle(3)
		get_viewport().get_texture().get_image().save_png(folder.path_join("motion/walk%02d.png" % i))
	for i: int in 30:
		game_view(center, lerpf(1.0, 2.6, i / 29.0))
		await settle(3)
		get_viewport().get_texture().get_image().save_png(folder.path_join("motion/zoom%02d.png" % i))
	var tints: Array[Color] = [Color(1.6, 0.6, 0.6), Color(0.6, 1.6, 0.6), Color(0.6, 0.6, 1.8)]
	for g: Node3D in new_trees:
		for l: int in 3:
			var mi: MeshInstance3D = g.get_child(l)
			var nm: ShaderMaterial = (mi.get_surface_override_material(1) as ShaderMaterial).duplicate()
			nm.set_shader_parameter("tint", tints[l])
			mi.set_surface_override_material(1, nm)
	for i: int in 30:
		game_view(center, lerpf(1.0, 2.6, i / 29.0))
		await settle(3)
		get_viewport().get_texture().get_image().save_png(folder.path_join("motion/lodviz%02d.png" % i))


func add_rocks() -> void:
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
