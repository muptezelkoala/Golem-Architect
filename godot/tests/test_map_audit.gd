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
		var rk: String = ArtAssets.kind_for(DecorMeshes.kind_of(it.model), it.x, it.z)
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
