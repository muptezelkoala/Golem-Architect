extends GutTest
## Aşama 28 PBR pipeline (tools/art/make-pbr): every family has its albedo / normal / ORM set, normal maps are
## imported as normal maps, every PBR model loads with real UVs + tangents and one family material per surface
## (no vertex-colour model material), the golem keeps its part structure (body / head / arm / leg) on its own baked
## material, and the old triplanar golem / chains are gone.

const PBR: String = "res://assets/gen/pbr/"


func before_all() -> void:
	ArtDirector.ensure_materials()


func test_family_texture_sets() -> void:
	var fams: Dictionary = Data.json("art/pbr")["families"]
	for fam: String in fams:
		var t: String = str((fams[fam] as Dictionary).get("tex", fam))
		for k: String in ["albedo", "normal", "orm"]:
			var lib: String = str(fams[fam].get("lib", ""))
			var p: String = PBR + "tex/%s_%s.png" % [t, k] if lib.is_empty() else "res://assets/materials/%s/%s.webp" % [lib, k]
			assert_true(ResourceLoader.exists(p), p)
			var imp: String = FileAccess.get_file_as_string(p + ".import")
			assert_true(imp.contains("compress/mode=2"), p + " VRAM compressed")
			assert_true(imp.contains("mipmaps/generate=true"), p + " mipmaps")
			if k == "normal":
				assert_true(imp.contains("compress/normal_map=1"), p + " imported as a normal map")


func test_models_load_with_uvs_and_family_materials() -> void:
	for model: String in Data.json("art/pbr")["models"]:
		assert_true(ArtAssets.is_pbr(model), model)
		if model == "golem":
			continue
		var m: Mesh = ArtAssets.model_mesh(model)
		assert_gt(m.get_surface_count(), 0, model)
		assert_null(ArtAssets.override(model), model + ": surface materials, no override")
		for s: int in m.get_surface_count():
			var a: Array = m.surface_get_arrays(s)
			assert_not_null(a[Mesh.ARRAY_TEX_UV], model + " UV")
			assert_not_null(a[Mesh.ARRAY_TANGENT], model + " tangents")
			var mat: ShaderMaterial = m.surface_get_material(s) as ShaderMaterial
			assert_not_null(mat, model + " family material")
			if mat != null:
				assert_eq(mat.shader, ArtDirector.PBR_SHADER, model)
				assert_true(mat.get_shader_parameter("albedo_tex") is Texture2D, model + " albedo")


func test_golem_parts_and_material() -> void:
	var root: Node = (load(ArtAssets.path("golem")) as PackedScene).instantiate()
	var names: Array[String] = []
	for c: Node in root.get_children():
		if c is MeshInstance3D:
			names.append(str(c.name))
			assert_not_null((c as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV], "golem UV atlas")
	root.free()
	for p: String in ["body", "head", "arm", "leg"]:
		assert_true(p in names, "golem part " + p)
	assert_eq(ArtDirector.golem_mat.shader, ArtDirector.PBR_SHADER, "golem on the PBR shader")
	assert_true(ArtDirector.golem_mat.get_shader_parameter("albedo_tex") is Texture2D, "golem baked albedo")
	var g: GolemView = GolemView.new()
	add_child_autofree(g)
	assert_eq(g.get_child_count() > 0, true, "golem view built")


func test_bridge_kit_matches_world_spans() -> void:
	var gen := SimFixture.gen()
	assert_false(gen.terrain.bridges.is_empty())
	for lod: int in [2, 1]:
		var kit := WorldView.BridgeKit.new(lod)
		var mats := WorldView.BridgeKit.materials(lod == 1)
		for b: Terrain.Bridge in gen.terrain.bridges:
			var mesh := kit.assemble(2.0 * b.half_len, 2.0 * b.half_wid)
			var box := mesh.get_aabb()
			assert_almost_eq(box.size.z, 2.0 * b.half_len, 0.08)
			assert_gt(box.size.x, 2.0 * b.half_wid)
			assert_eq(mesh.get_surface_count(), 2)
			for s: int in mesh.get_surface_count():
				assert_true(mats.has(mesh.surface_get_name(s)))
				assert_not_null(mesh.surface_get_arrays(s)[Mesh.ARRAY_TANGENT])


func test_environment_placement_coverage() -> void:
	var gen := SimFixture.gen()
	var art := ArtDirector.new()
	art.apply()
	art.free()
	var seen := {}
	for it: Layout.Inst in gen.props.instances:
		assert_true(ArtAssets.is_pbr(it.model), it.model)
		seen[it.model] = true
	for it: Layout.Inst in gen.layout.instances + gen.village_looks["ruined"] + gen.village_looks["clean"]:
		var rk := ArtAssets.instance_kind(it)
		if ArtAssets.is_asset(rk):
			seen[rk.substr(6).get_slice("|", 0)] = true
	for name: String in ["tent", "crate", "barrel", "cage", "palisade", "fence", "well", "ruin_column", "ruin_block", "rock_shard", "brazier", "torch_post", "lamp_post", "banner_legion", "banner_town", "tree_log", "tree_stump", "tower_corrupt", "rock_bank"]:
		assert_true(seen.has(name), name)


func test_village_architecture_uses_layout_anchors() -> void:
	var gen := SimFixture.gen()
	var art := ArtDirector.new()
	art.apply()
	art.free()
	var seen := {}
	for state: String in ["clean", "ruined"]:
		var homes := 0
		var stalls := 0
		for it: Layout.Inst in gen.village_looks[state]:
			var rk := ArtAssets.instance_kind(it)
			var model := rk.substr(6).get_slice("|", 0)
			assert_true(ArtAssets.is_pbr(model), it.model)
			var mesh := ArtAssets.mesh(rk)
			var box := mesh.get_aabb()
			seen[model] = true
			if it.model.begins_with("k_house_"):
				homes += 1
				assert_eq(model, "house_%d" % it.item + ("_ruin" if state == "ruined" else ""))
				assert_lt(box.position.y, 0.0)
				assert_almost_eq(box.size.x, 1.12, 0.15)
				assert_almost_eq(box.size.z, 3.0 if it.item == 0 else 2.0, 0.27)
				for s: int in mesh.get_surface_count():
					var mat := mesh.surface_get_material(s) as ShaderMaterial
					assert_eq(mat.shader, preload("res://render/shaders/pbr_occluder.gdshader"))
			elif it.model in ["k_stall_green", "k_stall_red", "k_stall_ruin"]:
				stalls += 1
				assert_eq(model, it.model.trim_prefix("k_"))
			elif it.model == "k_fence":
				assert_almost_eq(box.get_center().x, 0.465, 0.03)
		assert_eq(homes, 6)
		assert_eq(stalls, 3)
	for model: String in ["stall_bench", "stall_stool", "cart_wheel", "cart_ruin", "fence_broken", "lamp_post_ruin", "well_ruin"]:
		assert_true(seen.has(model), model)
