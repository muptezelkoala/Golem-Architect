extends Node3D
## A3 pine pilot (Session 03F). Isolated study: production renderer, camera A (IsoCamera), ArtDirector grade and the
## DayNight light are used as they are; the production world is only read. Args after --: output directory, phase
## ("cand" = candidates only, "all").
const DIR := "res://debug/tree_a3/"
const BANK := "res://debug/bank_a1/"
const Kit = preload("res://debug/bridge_a2/kit.gd")
const CAND: Array[String] = ["pine_a", "pine_b", "pine_c"]
const VARS: Array[String] = ["pine_v0", "pine_v1", "pine_v2"]
## LOD switch distances (camera to tree origin, m). Camera A targets sit ~26 m away; on screen trees span ~19-42 m.
const LOD_END: Array[float] = [36.0, 58.0, 220.0]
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
var a2_bridge: MeshInstance3D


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
	# No golem on the neutral stage: keep the foreground dither away (the world study sets it to the golem).
	RenderingServer.global_shader_parameter_set("focus_pos", Vector3(0, -1000, 0))
	add_child(stage)
	var pad := PlaneMesh.new()
	pad.size = Vector2(160, 160)
	ground.mesh = pad
	var matte := StandardMaterial3D.new()
	matte.albedo_color = Color("#343536")
	matte.roughness = 0.97
	ground.material_override = matte
	stage.add_child(ground)
	load_materials()
	load_trees()
	gen.build(Data.json)
	old_reference()
	set_hour(12)
	if phase == "dbg":
		await debug_bark()
		get_tree().quit(0)
		return
	if phase == "perf":
		await performance()
		print("A3 finished failed=", failed)
		get_tree().quit(1 if failed else 0)
		return
	await candidates()
	if phase == "all":
		await variations()
		await close_ups()
		await lods()
		await performance()
		await overdraw()
		await world()
	print("A3 finished failed=", failed)
	get_tree().quit(1 if failed else 0)


# ------------------------------------------------------------------ assets

func load_materials() -> void:
	for size: String in ["1024", "512"]:
		var bark := ShaderMaterial.new()
		bark.shader = load(DIR + "bark.gdshader")
		var bytes := 0
		for key: String in ["albedo", "normal", "orm"]:
			var path := DIR + ("bark_full_" if size == "1024" else "bark_half_") + key + ".png"
			var tex: Texture2D = load(path)
			bytes += tex.get_image().get_data_size()
			bark.set_shader_parameter(key + "_tex", tex)
			print("A3 map bark ", size, " ", key, " ", tex.get_size(), " format ", tex.get_image().get_format(), " mips ", tex.get_image().has_mipmaps())
		ArtDirector.register(bark, "pbr")
		bark.set_shader_parameter("art_dust_amount", 0.0)
		var needles := ShaderMaterial.new()
		needles.shader = load(DIR + "needles.gdshader")
		var stem := "needle" if size == "1024" else "needle_half"
		for key: String in ["albedo", "normal"]:
			var tex: Texture2D = load(DIR + stem + "_" + key + ".png")
			bytes += tex.get_image().get_data_size()
			needles.set_shader_parameter("atlas" if key == "albedo" else "atlas_normal", tex)
			print("A3 map needles ", size, " ", key, " ", tex.get_size(), " format ", tex.get_image().get_format())
		ArtDirector.register(needles, "pbr")
		needles.set_shader_parameter("art_dust_amount", 0.0)
		needles.set_shader_parameter("art_grime", 0.12)
		mats[size] = {"pine_bark": bark, "pine_needles": needles}
		print("A3 texture bytes ", size, " ", bytes, " (", snappedf(bytes / 1048576.0, 0.01), " MiB, mips included)")


func load_trees() -> void:
	var names: Array[String] = []
	names.append_array(CAND)
	for v: String in VARS:
		for l: int in 3:
			names.append(v + "_lod" + str(l))
	for i: int in CAND.size():
		names[i] = CAND[i] + "_lod0"
	for stem: String in names:
		var path := DIR + stem + ".glb"
		if not ResourceLoader.exists(path):
			continue
		var root: Node = (load(path) as PackedScene).instantiate()
		var src := ArtAssets._find(root)
		var m: ArrayMesh = src.mesh
		var tris := {}
		for s: int in m.get_surface_count():
			var fam := m.surface_get_material(s).resource_name
			var arr := m.surface_get_arrays(s)
			tris[fam] = (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			if arr[Mesh.ARRAY_TANGENT] == null or arr[Mesh.ARRAY_COLOR] == null or arr[Mesh.ARRAY_TEX_UV2] == null:
				print("A3 missing channel ", stem, " ", fam)
				failed = true
		meshes[stem] = m
		heights[stem] = m.get_aabb().end.y
		print("A3 mesh ", stem, " surfaces ", m.get_surface_count(), " tris ", tris, " aabb ", m.get_aabb(), " xf ", src.transform)
		root.free()


func old_reference() -> void:
	# The production cone pine exactly as the world draws it (theme decor kind "pine", fit "tall").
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
		print("A3 world pines ", hs.size(), " height min ", hs[0], " median ", old_height, " max ", hs[-1])


func tree(stem: String, size: String = "1024") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = meshes[stem]
	var m: Mesh = meshes[stem]
	for s: int in m.get_surface_count():
		mi.set_surface_override_material(s, mats[size][m.surface_get_material(s).resource_name])
	return mi


func old_tree() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = old_mesh
	mi.material_override = old_mat
	mi.scale = Vector3.ONE * old_height / old_mesh.get_aabb().size.y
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


# ------------------------------------------------------------------ studies

func candidates() -> void:
	var nodes: Array[Node3D] = []
	for c: String in CAND:
		nodes.append(tree(c + "_lod0"))
	row(nodes, 6.5)
	game_view(Vector3(0, 2.2, 0), 0.82)
	await shot("cand_game")
	eye(Vector3(0, 2.4, 21), Vector3(0, 3.0, 0))
	await shot("cand_eye")
	eye(Vector3(-15, 3.2, -15), Vector3(0, 3.0, 0))
	await shot("cand_back")
	set_hour(18.5)
	game_view(Vector3(0, 2.2, 0), 0.82)
	await shot("cand_dusk")
	set_hour(12)
	clear(nodes)
	if not meshes.has("pine_v0_lod0"):
		return
	# Old cone pine against the selected approach (same light, A).
	nodes = [old_tree(), tree("pine_v0_lod0")]
	row(nodes, 6.0)
	game_view(Vector3(0, 2.2, 0), 0.62)
	await shot("old_new_game")
	eye(Vector3(0, 2.2, 15), Vector3(0, 2.8, 0))
	await shot("old_new_eye")
	clear(nodes)


func variations() -> void:
	var nodes: Array[Node3D] = []
	for v: String in VARS:
		nodes.append(tree(v + "_lod0"))
	row(nodes, 6.5)
	game_view(Vector3(0, 2.2, 0), 0.82)
	await shot("var_game")
	eye(Vector3(0, 2.4, 21), Vector3(0, 3.0, 0))
	await shot("var_eye")
	clear(nodes)
	# Four directions of v0 (rotated tree, fixed light and camera A).
	var sheet: Image
	for k: int in 4:
		nodes = [tree("pine_v0_lod0")]
		row(nodes, 0)
		nodes[0].rotation.y = k * PI * 0.5
		game_view(Vector3(0, 2.6, 0), 0.42)
		await settle(10)
		var img := get_viewport().get_texture().get_image()
		img.save_png(folder.path_join("dir" + str(k) + ".png"))
		var crop := img.get_region(Rect2i(img.get_width() / 4, 0, img.get_width() / 2, img.get_height()))
		if k == 0:
			sheet = Image.create_empty(crop.get_width() * 4, crop.get_height(), false, crop.get_format())
		sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), Vector2i(crop.get_width() * k, 0))
		clear(nodes)
	sheet.save_png(folder.path_join("directions.png"))


func close_ups() -> void:
	var nodes: Array[Node3D] = [tree("pine_v0_lod0")]
	row(nodes, 0)
	eye(Vector3(1.9, 1.05, 2.3), Vector3(0, 0.45, 0))
	await shot("trunk_close")
	eye(Vector3(-2.2, 0.9, -1.6), Vector3(0, 0.35, 0))
	await shot("roots_close")
	var top: float = heights["pine_v0_lod0"]
	eye(Vector3(3.6, top * 0.72, 3.0), Vector3(0, top * 0.68, 0))
	await shot("foliage_close")
	eye(Vector3(0.6, top * 0.45, 5.6), Vector3(0, top * 0.62, 0))
	await shot("crown_under")
	game_view(Vector3(0, 2.5, 0), 0.4)
	await shot("v0_game_close")
	set_hour(23)
	await shot("v0_night_close")
	set_hour(18.5)
	await shot("v0_dusk_close")
	set_hour(12)
	clear(nodes)


func lods() -> void:
	var nodes: Array[Node3D] = []
	for l: int in 3:
		nodes.append(tree("pine_v0_lod" + str(l)))
	row(nodes, 6.5)
	game_view(Vector3(0, 2.2, 0), 0.82)
	await shot("lod_game")
	eye(Vector3(0, 2.4, 21), Vector3(0, 3.0, 0))
	await shot("lod_eye")
	game_view(Vector3(0, 2.2, 0), 2.2)
	await shot("lod_far")
	clear(nodes)
	# 512 against 1024 maps at A on the same tree.
	nodes = [tree("pine_v0_lod0", "1024"), tree("pine_v0_lod0", "512")]
	row(nodes, 5.0)
	game_view(Vector3(0, 2.4, 0), 0.5)
	await shot("tex_1024_512")
	eye(Vector3(0, 1.0, 3.6), Vector3(0, 0.8, 0))
	await shot("tex_1024_512_close")
	clear(nodes)


func measure(label: String) -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	await settle(20)
	var times: Array[float] = []
	for j: int in 60:
		await settle(1)
		times.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	times.sort()
	var v := get_viewport()
	print("A3 bench ", label, " gpu_median_ms ", snappedf(times[30], 0.001), " p90 ", snappedf(times[54], 0.001),
		" draws ", v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		" shadow_draws ", v.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
		" prims ", v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		" shadow_prims ", v.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
		" tex_mem_mib ", snappedf(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, 0.1))


func multimesh(mesh: Mesh, count: int, size: String, old: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	if not old:
		# MultiMeshInstance3D has no per-surface override: bake the chosen texture set into a copy of the mesh.
		var copy := mesh.duplicate() as Mesh
		for s: int in copy.get_surface_count():
			copy.surface_set_material(s, mats[size][mesh.surface_get_material(s).resource_name])
		mesh = copy
	mm.mesh = mesh
	mm.instance_count = count
	for i: int in count:
		var x := (i % 5 - 2) * 4.2 + (i / 5 % 2) * 1.6
		var z := (i / 5 - 1.5) * 4.0
		var s := old_height / old_mesh.get_aabb().size.y if old else 1.0
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.39).scaled(Vector3.ONE * s), Vector3(x, 0, z)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if old:
		mmi.material_override = old_mat
	return mmi


func performance() -> void:
	# Isolated PC comparison at camera A (one view, shadows on as at Medium). Not a device measurement.
	game_view(Vector3(0, 1.5, 0), 1.0)
	await measure("empty")
	var one: Array[Node3D] = [old_tree()]
	row(one, 0)
	await measure("old_x1")
	clear(one)
	for l: int in 3:
		one = [tree("pine_v0_lod" + str(l))]
		row(one, 0)
		await measure("new_lod" + str(l) + "_x1")
		clear(one)
	var mmi := multimesh(old_mesh, 20, "1024", true)
	stage.add_child(mmi)
	await measure("old_x20_multimesh")
	mmi.free()
	for size: String in ["1024", "512"]:
		for l: int in 3:
			mmi = multimesh(meshes["pine_v0_lod" + str(l)], 20, size, false)
			stage.add_child(mmi)
			await measure("new_lod" + str(l) + "_x20_multimesh_" + size)
			if l == 0 and size == "1024":
				await shot("perf_x20")
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				await measure("new_lod0_x20_noshadow")
			mmi.free()
	var group: Array[Node3D] = []
	for i: int in 20:
		var g := lod_group(VARS[i % 3])
		g.position = Vector3((i % 5 - 2) * 4.2 + (i / 5 % 2) * 1.6, 0, (i / 5 - 1.5) * 4.0)
		g.rotation.y = i * 2.39
		group.append(g)
		stage.add_child(g)
	await measure("new_lodgroups_x20_meshinstances")
	await shot("perf_x20_groups")
	clear(group)


func overdraw() -> void:
	# Debug overdraw view: every rasterised fragment adds the same amount, alpha-tested or not. One full-screen layer
	# calibrates the step; the tree's covered pixels are then divided by it.
	var v := get_viewport()
	ground.hide()
	game_view(Vector3(0, 2.6, 0), 0.42)
	v.debug_draw = Viewport.DEBUG_DRAW_OVERDRAW
	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(60, 60)
	quad.mesh = qm
	add_child(quad)
	quad.global_transform = camera.global_transform.translated_local(Vector3(0, 0, -10))
	await settle(8)
	var cal := v.get_texture().get_image()
	var step := cal.get_pixel(cal.get_width() / 2, cal.get_height() / 2)
	quad.free()
	print("A3 overdraw step ", step)
	var names: Array[String] = ["old", "pine_v0_lod0", "pine_v0_lod1", "pine_v0_lod2"]
	for stem: String in names:
		var nodes: Array[Node3D] = [old_tree() if stem == "old" else tree(stem)]
		row(nodes, 0)
		await settle(8)
		var img := v.get_texture().get_image()
		img.save_png(folder.path_join("overdraw_" + stem + ".png"))
		var covered := 0
		var sum := 0.0
		var high := 0
		for y: int in range(0, img.get_height(), 2):
			for x: int in range(0, img.get_width(), 2):
				var c := img.get_pixel(x, y)
				var layers := (c.r + c.g + c.b) / maxf(step.r + step.g + step.b, 0.0001)
				if layers > 0.5:
					covered += 1
					sum += layers
					if layers > 4.5:
						high += 1
		print("A3 overdraw ", stem, " covered_px ", covered * 4, " mean_layers ", snappedf(sum / maxf(covered, 1), 0.01), " share_over_4 ", snappedf(float(high) / maxf(covered, 1), 0.001))
		clear(nodes)
	v.debug_draw = Viewport.DEBUG_DRAW_DISABLED
	ground.show()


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
	var old_bridge: MeshInstance3D = reach._art_root.get_child(0)
	old_bridge.hide()
	# A2 kit and C3 rocks exactly as in the A2 pilot.
	var full := Kit.materials("oak")
	var kit := Kit.new(0)
	var mesh := kit.assemble(2 * b.half_len, 2 * b.half_wid)
	for s: int in mesh.get_surface_count():
		mesh.surface_set_material(s, full[mesh.surface_get_name(s)])
	a2_bridge = MeshInstance3D.new()
	a2_bridge.mesh = mesh
	a2_bridge.transform = Transform3D(orient, center)
	add_child(a2_bridge)
	add_rocks()
	var near: Array[String] = []
	for it: Layout.Inst in reach.pines:
		var rk := ArtAssets.kind_for(DecorMeshes.kind_of(it.model), it.x, it.z)
		var h := ArtAssets.mesh(rk).get_aabb().size.y * it.scale
		var ref := DecorMeshes.mesh(rk.get_slice("|", 1)).get_aabb()
		# nearest natural height, so the instance scale stays close to 1 (old instance height kept)
		var v: String = VARS[0]
		for cand: String in VARS:
			if absf(float(heights[cand + "_lod0"]) - h) < absf(float(heights[v + "_lod0"]) - h):
				v = cand
		var g := lod_group(v)
		var s := h / float(heights[v + "_lod0"])
		g.transform = Transform3D(Basis(Vector3.UP, it.rot_y).scaled(Vector3.ONE * s), Vector3(it.x, it.y - 0.03 * ref.size.y * it.scale, it.z))
		reach.add_child(g)
		new_trees.append(g)
		near.append("%s h%.1f s%.2f d%.0f" % [v, h, s, Vector2(it.x - center.x, it.z - center.z).length()])
	print("A3 world pines near bridge ", reach.pines.size(), " ", near)
	var golem := GolemView.new()
	add_child(golem)
	golem.transform = Transform3D(orient.rotated(Vector3.UP, PI), center + orient * Vector3(0, 0, -5.6))
	golem.pose(0, -1)
	golem.hide()
	for label: String in ["day", "dusk", "night"]:
		set_hour({"day": 12.0, "dusk": 18.5, "night": 23.0}[label])
		for state: int in 2:
			show_new(state == 1)
			game_view(center, 1.0)
			await shot(label + ("_new" if state == 1 else "_old"), 14)
	set_hour(12)
	show_new(true)
	golem.show()
	game_view(center + orient * Vector3(0, 0, -5.6), 1.0)
	await shot("game_golem", 14)
	show_new(false)
	await shot("game_golem_old", 14)
	show_new(true)
	golem.hide()
	camera.global_position = center + orient * Vector3(10, 6, -7)
	camera.look_at(center, Vector3.UP)
	await shot("bank_new")
	show_new(false)
	await shot("bank_old")
	show_new(true)
	camera.global_position = center + orient * Vector3(-6, 3.2, 14)
	camera.look_at(center + Vector3.UP * 2.0, Vector3.UP)
	await shot("reach_eye_new")
	show_new(false)
	await shot("reach_eye_old")
	show_new(true)
	game_view(center, 1.0)
	await measure("world_new_day")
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
	# Walk along the road across the bridge at A, then a zoom-out sweep through the LOD distances.
	DirAccess.make_dir_recursive_absolute(folder.path_join("motion"))
	DayNight.time_scale = 0
	for i: int in 36:
		var along := lerpf(-12.0, 12.0, i / 35.0)
		game_view(center + orient * Vector3(0, 0, along), 1.0)
		await settle(3)
		get_viewport().get_texture().get_image().save_png(folder.path_join("motion/walk%02d.png" % i))
	for i: int in 30:
		game_view(center, lerpf(1.0, 2.6, i / 29.0))
		await settle(3)
		get_viewport().get_texture().get_image().save_png(folder.path_join("motion/zoom%02d.png" % i))
	# Same sweep with each LOD tinted (LOD0 red, LOD1 green, LOD2 blue) to show where the switches happen.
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
	var dists: Array[float] = []
	game_view(center, 1.0)
	for g: Node3D in new_trees:
		dists.append(camera.global_position.distance_to(g.global_position))
	dists.sort()
	print("A3 camera A tree distances ", dists)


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


func debug_bark() -> void:
	var nodes: Array[Node3D] = [tree("pine_a_lod0"), tree("pine_a_lod0"), tree("pine_a_lod0")]
	row(nodes, 4.0)
	var white := StandardMaterial3D.new()
	white.vertex_color_use_as_albedo = true
	(nodes[0] as MeshInstance3D).set_surface_override_material(0, white)
	var nn: ShaderMaterial = (mats["1024"]["pine_bark"] as ShaderMaterial).duplicate()
	nn.set_shader_parameter("use_normal", false)
	(nodes[1] as MeshInstance3D).set_surface_override_material(0, nn)
	eye(Vector3(0, 1.6, 9), Vector3(0, 1.2, 0))
	await shot("dbg_bark")
	clear(nodes)
