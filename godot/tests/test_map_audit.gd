extends GutTest
## One world look (Aşama 23.8): every decor kind and gathering node maps to a generated model of an allowed family
## or is hidden (no procedural fallback), the terrain uses the one ground set, every generated model exists, no
## second theme / variant files. Full per-region table: tools/map-audit (debug/map_audit.gd).


func before_all() -> void:
	ArtDirector.ensure_materials()
	var art: ArtDirector = ArtDirector.new()
	art.apply()
	art.free()


func test_single_theme_and_ground_set() -> void:
	assert_eq(DirAccess.get_files_at("res://data/themes").size(), 1, "one theme file")
	# Aşama 30.5+31: ground = the biome layer arrays of the CC0 library (data/biomes.json).
	var b: Dictionary = DataStore.load_json("biomes")
	for id: String in b["biomes"]:
		for m: String in ["alb", "nrm"]:
			assert_true(ResourceLoader.exists("res://assets/materials/biomes/%s_%s.webp" % [id, m]), id + " " + m)


func test_every_decor_kind_mapped() -> void:
	var gen: WorldGen = SimFixture.gen()
	var insts: Array[Layout.Inst] = gen.layout.instances.duplicate()
	insts.append_array(gen.village_looks["ruined"])
	var seen: Dictionary = {}
	for it: Layout.Inst in insts:
		var rk: String = ArtAssets.instance_kind(it)
		if rk == ArtAssets.HIDE:
			continue
		assert_true(ArtAssets.is_asset(rk), "procedural fallback: " + rk)
		var model: String = rk.substr(6).get_slice("|", 0)
		seen[model] = true
		assert_ne(ArtAssets.family_of(model), "", model)
	for model: String in seen:
		assert_true(ResourceLoader.exists(ArtAssets.path(model)), model)
	for t: String in Data.json("nodes")["types"]:
		var rk2: String = ArtAssets.node_kind(DecorMeshes.kind_of(str(Data.json("nodes")["types"][t]["model"])))
		assert_true(ArtAssets.is_asset(rk2), "node " + t)


func test_no_variant_files() -> void:
	for f: String in DirAccess.get_files_at("res://assets/gen/models"):
		if f.ends_with(".scn") and not f.begins_with("enemy_"):
			assert_false(f.contains("_v"), "variant file left: " + f)


func test_world_vegetation_surfaces() -> void:
	assert_true(ArtAssets.override("tree_dead") is ShaderMaterial)
	var previous := ArtDirector.quality
	var prev_tier := ArtDirector.tier
	var prev_gfx := ArtDirector.gfx
	for quality: int in [0, 1]:
		# Görev 09: Low (class 0) and Medium (class 1) tiers
		ArtDirector.quality = quality
		ArtDirector.tier = quality + 1
		ArtDirector.gfx = Graphics.resolve(Graphics.preset(quality + 1), quality + 1)
		for kind: String in ["tree", "bush"]:
			var models: Array = ArtDirector.theme["decor"][kind][0]
			var seen := {}
			for model: String in models:
				if model.begins_with("tree_dead") or seen.has(model):
					continue
				seen[model] = true
				var rk := "asset:%s|%s|%s" % [model, kind, ArtDirector.theme["decor"][kind][1]]
				var mesh := ArtAssets.mesh(rk)
				assert_eq(mesh.get_surface_count(), 2, model)
				assert_null(ArtAssets.material(rk))
				for surface: int in mesh.get_surface_count():
					var mat := mesh.surface_get_material(surface) as ShaderMaterial
					assert_not_null(mat, model)
					if mat != null:
						assert_eq(mat.get_shader_parameter("use_normal"), quality > 0)
						assert_true(mat.get_shader_parameter("atlas") is Texture2D or mat.get_shader_parameter("albedo_tex") is Texture2D)
			assert_eq(seen.size(), 3)
	ArtDirector.quality = previous
	ArtDirector.tier = prev_tier
	ArtDirector.gfx = prev_gfx
	ArtAssets.clear_cache()


## Görev 20f: a corruption step (village freed, 5 % steps over 45 s) re-grades only: grade_changed, never
## theme_changed (that rebuilt the whole world art: ~5 s freeze per step on the Realme 8).
func test_corruption_step_regrades_without_art_rebuild() -> void:
	ArtDirector.ensure_materials()
	var art: ArtDirector = ArtDirector.new()
	var seen: Array[String] = []
	art.theme_changed.connect(func(_id: String) -> void: seen.append("theme"))
	art.grade_changed.connect(func() -> void: seen.append("grade"))
	var before: float = ArtDirector.corruption
	art.set_corruption(0.5)
	assert_eq(seen, ["grade"] as Array[String])
	assert_eq(str(ArtDirector.theme["grade"]), str(ArtDirector.mix(Data.json("themes/world"), Data.json("themes/world")["freed"], 0.5)["grade"]), "freed grade mixed in")
	art.apply()
	assert_eq(seen, ["grade", "theme"] as Array[String])
	art.set_corruption(before)
	art.free()
