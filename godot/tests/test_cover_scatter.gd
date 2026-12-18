extends GutTest
## Aşama 32.3a: data-driven ground cover (render/cover_scatter.gd + data/art/cover.json) and the metadata atlas grid
## of GroundClutter (production UVs unchanged for the 4 x 2 atlas).


func _cfg() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/art/cover.json"))


func test_config_valid() -> void:
	var cfg: Dictionary = _cfg()
	assert_eq(CoverScatter.validate(cfg).size(), 0, str(CoverScatter.validate(cfg)))


func test_config_errors_reported() -> void:
	var cfg: Dictionary = _cfg()
	cfg["types"][0].erase("cluster")
	cfg["types"][1]["ground"]["Z9"] = 1.0
	cfg["types"][2]["h"] = [0.4, 0.1]
	cfg.erase("macro")
	assert_gt(CoverScatter.validate(cfg).size(), 0)
	var c2: Dictionary = _cfg()
	c2["types"][1]["ground"]["Z9"] = 1.0
	c2["types"][2]["h"] = [0.4, 0.1]
	var e: PackedStringArray = CoverScatter.validate(c2)
	assert_eq(e.size(), 2, str(e))


func test_field_check() -> void:
	var f: CoverScatter.Field = CoverScatter.Field.new()
	f.n = 3
	assert_gt(f.check().size(), 0, "missing channels must be reported")
	_fill(f, 3)
	assert_eq(f.check().size(), 0, str(f.check()))


func _fill(f: CoverScatter.Field, n: int) -> void:
	f.n = n
	f.step = 2.0
	var nn: int = n * n
	f.zw.clear()
	for i: int in 6:
		var a: PackedFloat32Array = PackedFloat32Array()
		a.resize(nn)
		a.fill(1.0 if i == 2 else 0.0)
		f.zw.append(a)
	for nm: String in ["height", "moist", "slope", "path_d", "settle", "rock_d", "tree_d", "water"]:
		var b: PackedFloat32Array = PackedFloat32Array()
		b.resize(nn)
		b.fill(0.5 if nm == "moist" else (50.0 if nm.ends_with("_d") else 0.0))
		f.set(nm, b)


func _cells() -> Dictionary:
	var out: Dictionary = {}
	var cfg: Dictionary = _cfg()
	for t: Dictionary in cfg["types"]:
		for c: Variant in t["cells"]:
			out[str(c)] = {"uv": Rect2(0, 0, 0.25, 0.25), "w": 0.2, "h": 0.2, "kind": str(t["kind"])}
	return out


func _stones() -> Dictionary:
	var out: Dictionary = {}
	var tri: PackedFloat32Array = PackedFloat32Array([0, 0, 0, 0.1, 0, 0, 0, 0.1, 0])
	var ids: Array = []
	for t: Dictionary in _cfg()["types"]:
		if str(t["kind"]) == "stone":
			ids.append_array(t["cells"])
	for i: Variant in ids:
		out[i] = {"size_m": [0.1, 0.1, 0.1], "v": tri, "n": PackedFloat32Array([0, 1, 0, 0, 1, 0, 0, 1, 0]), "u": PackedFloat32Array([0, 0, 1, 0, 0, 1])}
	return out


## Same world rect built as one chunk or as four: identical tuft count (no duplicates, no gaps at chunk edges)
## and identical output for a rebuild (deterministic).
func test_deterministic_and_seamless() -> void:
	var cfg: Dictionary = _cfg()
	var f: CoverScatter.Field = CoverScatter.Field.new()
	_fill(f, 21)
	var cells: Dictionary = _cells()
	var st: Dictionary = _stones()
	assert_eq(CoverScatter.check_cells(cfg, cells, st).size(), 0)
	var opts: Dictionary = {"profile": "V2", "quality": "medium", "macro": CoverScatter.make_macro(cfg)}
	var whole: Dictionary = CoverScatter.build(f, cfg, cells, st, Rect2(0, 0, 40, 40), opts)
	var again: Dictionary = CoverScatter.build(f, cfg, cells, st, Rect2(0, 0, 40, 40), opts)
	assert_gt(int(whole["tufts"]), 0)
	assert_eq(whole["tufts"], again["tufts"])
	assert_eq((whole["cards"] as Array)[Mesh.ARRAY_VERTEX], (again["cards"] as Array)[Mesh.ARRAY_VERTEX])
	var parts: int = 0
	for r: Rect2 in [Rect2(0, 0, 20, 20), Rect2(20, 0, 20, 20), Rect2(0, 20, 20, 20), Rect2(20, 20, 20, 20)]:
		parts += int(CoverScatter.build(f, cfg, cells, st, r, opts)["tufts"])
	assert_eq(parts, int(whole["tufts"]))


func test_profiles_order() -> void:
	var cfg: Dictionary = _cfg()
	var f: CoverScatter.Field = CoverScatter.Field.new()
	_fill(f, 21)
	var n: Array[int] = []
	for p: String in ["V1", "V2", "V3"]:
		n.append(int(CoverScatter.build(f, cfg, _cells(), _stones(), Rect2(0, 0, 40, 40), {"profile": p, "quality": "medium", "macro": CoverScatter.make_macro(cfg)})["tufts"]))
	assert_lt(n[0], n[1])
	assert_lt(n[1], n[2])


## The production 4 x 2 atlas keeps its exact UVs after the metadata grid (Aşama 32 values).
func test_cell_uv_production_unchanged() -> void:
	GroundClutter.prepare()
	for cell: int in 8:
		var u0: float = float(cell % 4) * 0.25
		var v0: float = float(cell / 4) * 0.5
		var uv: Array[Vector2] = GroundClutter._cell_uv(cell)
		assert_eq(uv[0], Vector2(u0 + 0.004, v0 + 0.5))
		assert_eq(uv[1], Vector2(u0 + 0.246, v0 + 0.004))


## 32.3b-1 optional colour keys: absent = explicit defaults (bit for bit); a hue changes colours only, never placement.
func test_optional_colour_keys() -> void:
	var f: CoverScatter.Field = CoverScatter.Field.new()
	_fill(f, 21)
	var opts: Dictionary = {"profile": "V2", "quality": "medium", "macro": CoverScatter.make_macro(_cfg())}
	# 32.3b-2: the production config carries colour keys itself: compare against the same config without them
	var plain: Dictionary = _cfg()
	for t: Dictionary in plain["types"]:
		for k: String in ["color", "tip", "root"]:
			t.erase(k)
	var base: Dictionary = CoverScatter.build(f, plain, _cells(), _stones(), Rect2(0, 0, 40, 40), opts)
	var c2: Dictionary = plain.duplicate(true)
	for t: Dictionary in c2["types"]:
		t["color"] = [1.0, 1.0, 1.0]
		t["tip"] = [1.0, 1.0, 1.0]
		t["root"] = 0.5 if str(t["kind"]) == "debris" else 0.62
	assert_eq(CoverScatter.validate(c2).size(), 0, str(CoverScatter.validate(c2)))
	var same: Dictionary = CoverScatter.build(f, c2, _cells(), _stones(), Rect2(0, 0, 40, 40), opts)
	assert_eq((same["cards"] as Array)[Mesh.ARRAY_COLOR], (base["cards"] as Array)[Mesh.ARRAY_COLOR])
	var c3: Dictionary = plain.duplicate(true)
	for t: Dictionary in c3["types"]:
		t["color"] = [0.8, 0.9, 0.6]
		t["tip"] = [1.1, 1.0, 0.9]
	var hued: Dictionary = CoverScatter.build(f, c3, _cells(), _stones(), Rect2(0, 0, 40, 40), opts)
	assert_eq((hued["cards"] as Array)[Mesh.ARRAY_VERTEX], (base["cards"] as Array)[Mesh.ARRAY_VERTEX])
	assert_ne((hued["cards"] as Array)[Mesh.ARRAY_COLOR], (base["cards"] as Array)[Mesh.ARRAY_COLOR])
	c3["types"][0]["color"] = [1.0, 1.0]
	assert_eq(CoverScatter.validate(c3).size(), 1)


## 32.3b-1 trial configs (tools/art/cover/*.json, not shipped) stay valid against the scatter schema.
func test_revision_configs_valid() -> void:
	var dir: String = ProjectSettings.globalize_path("res://").path_join("../tools/art/cover")
	var names: PackedStringArray = DirAccess.get_files_at(dir)
	var n: int = 0
	for nm: String in names:
		if nm.begins_with("cover_") and nm.ends_with(".json"):
			var cfg: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(nm)))
			assert_true(cfg is Dictionary, nm)
			if cfg is Dictionary:
				var e: PackedStringArray = CoverScatter.validate(cfg)
				assert_eq(e.size(), 0, nm + ": " + str(e))
				n += 1
	assert_gt(n, 0, "no revision configs found in " + dir)


## Aşama 32.3b-2: the production config matches the shipped atlases (every cell / stone exists), Low has no cover,
## Medium / High use per-tuft fade, and every biome layer has a ground class mapping (32.5 edits only that map).
func test_production_assets_and_mapping() -> void:
	var cfg: Dictionary = CoverScatter.load_config("res://data/art/cover.json")
	assert_false(cfg.is_empty())
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/terrain/cover_r1.json"))
	var smeta: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/terrain/cover_stones.json"))
	var errs: PackedStringArray = CoverScatter.check_cells(cfg, CoverScatter.atlas_cells(meta), CoverScatter.stone_set(smeta))
	assert_eq(errs.size(), 0, str(errs))
	assert_true(load("res://assets/terrain/cover_r1.png") is CompressedTexture2D, "atlas is an imported (VRAM) texture")
	var view: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/view.json"))
	assert_eq(str(view["quality"]["low"]["cover"]), "")
	for qn: String in ["medium", "high"]:
		var q: Dictionary = cfg["quality"][str(view["quality"][qn]["cover"])]
		assert_true(bool(q["tuft_fade"]), qn)
	# Görev 07 budget: Medium 10-17 m, High 13-21 m (were 12-20 / 15-24)
	assert_eq(cfg["quality"]["medium"]["fade"], [10.0, 17.0])
	assert_eq(cfg["quality"]["high"]["fade"], [13.0, 21.0])
	var zones: Dictionary = cfg["world"]["zones"]
	var biomes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes.json"))["biomes"]
	for bn: String in biomes:
		for l: Dictionary in biomes[bn]["layers"]:
			assert_true(zones.has(str(l["mat"])), "%s: layer %s has no zone mapping" % [bn, l["mat"]])
	var r2: Dictionary = CoverScatter.load_config("res://data/art/cover_r2.json")
	assert_false(r2.is_empty(), "R2 kept as a valid alternative")


## Aşama 32.3b-2 D: the LB Low colour map (tools/terrain/bake_lb.gd) has the low.bin layout, stays a gentle change of L0
## (no texel pushed far, path cores almost untouched) and is chosen only through data (view.json quality.low.lowMap).
func test_lb_low_map() -> void:
	var path: String = "res://data/terrain/low_lb.bin"
	assert_true(FileAccess.file_exists(path))
	var tex: ImageTexture = TerrainBake._lb_color(path)
	assert_not_null(tex)
	var base: Texture2D = TerrainBake.low_data()["color"]
	assert_eq(tex.get_width(), base.get_width())
	var a: Image = base.get_image()
	var b: Image = tex.get_image()
	var big: int = 0
	var n: int = 0
	for y: int in range(0, a.get_height(), 13):
		for x: int in range(0, a.get_width(), 13):
			var ca: Color = a.get_pixel(x, y)
			var cb: Color = b.get_pixel(x, y)
			n += 1
			if maxf(absf(ca.r - cb.r), maxf(absf(ca.g - cb.g), absf(ca.b - cb.b))) > 0.2:
				big += 1
	assert_lt(float(big) / float(n), 0.01, "LB changes few texels strongly")
	var view: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/view.json"))
	assert_true(view["quality"]["low"].has("lowMap"))
