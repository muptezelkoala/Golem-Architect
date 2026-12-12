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
			var p: String = PBR + "tex/%s_%s.png" % [t, k]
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
