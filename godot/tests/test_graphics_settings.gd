extends GutTest
## Görev 20h: three fixed graphics tiers (render/graphics.gd, data/art/graphics.json, Settings; user decision
## 2026-12-19): Low 0 / Medium 1 / High 2, fixed 3D scale 70 / 85 / 100 %, FPS cap 60, no dynamic resolution, no
## Custom; old settings files map (Minimum / Low -> Low, Medium -> Medium, High / Ultra / Custom -> High); first
## start Medium; a tier changes visual detail only (gameplay keys equal in every tier).

var _before: Dictionary


func before_each() -> void:
	_before = Settings.to_dict()


func after_each() -> void:
	Settings.from_dict(_before)


func test_three_tiers_same_keys() -> void:
	assert_eq(Graphics.TIERS, PackedStringArray(["low", "medium", "high"]))
	var keys: Array = Graphics.resolve(0).keys()
	keys.sort()
	for t: int in 3:
		var k: Array = Graphics.resolve(t).keys()
		k.sort()
		assert_eq(k, keys, "tier %d has the same keys" % t)


func test_fixed_scale_and_cap() -> void:
	assert_almost_eq(float(Graphics.resolve(0)["scale"]), 0.70, 0.001)
	assert_almost_eq(float(Graphics.resolve(1)["scale"]), 0.85, 0.001)
	assert_almost_eq(float(Graphics.resolve(2)["scale"]), 1.00, 0.001)
	for t: int in 3:
		var r: Dictionary = Graphics.resolve(t)
		assert_eq(int(r["fpsCap"]), 60)
		for gone: String in ["scaleMin", "gpuBudget", "dynRes", "targetFps"]:
			assert_false(r.has(gone), "%s removed" % gone)
	assert_false(ClassDB.class_exists("AutoScale"))
	for c: Dictionary in ProjectSettings.get_global_class_list():
		assert_ne(str(c["class"]), "AutoScale", "no dynamic resolution class")
	assert_false(FileAccess.file_exists("res://render/auto_scale.gd"))


## Low lowest / off, High highest; every tier differs.
func test_low_medium_high_order() -> void:
	var lo: Dictionary = Graphics.resolve(0)
	var me: Dictionary = Graphics.resolve(1)
	var hi: Dictionary = Graphics.resolve(2)
	assert_false(bool(lo["shadowsOn"]))
	assert_true(bool(me["shadowsOn"]) and bool(hi["shadowsOn"]))
	assert_true(bool(lo["terrainLow"]))
	assert_eq(str(lo["cover"]), "")
	assert_false(bool(lo["glow"]))
	for k: String in ["decorRange", "particles", "localLights", "shadowSize", "aniso", "maxCorpses"]:
		assert_true(float(lo[k]) <= float(me[k]) and float(me[k]) <= float(hi[k]), "%s ordered" % k)
	assert_lt(float(lo["particles"]), float(hi["particles"]))
	assert_eq(int(hi["msaa"]), 2)
	assert_ne(lo, me)
	assert_ne(me, hi)


## A tier never changes gameplay: enemy warm budget and terrain load radius are common.
func test_gameplay_keys_common() -> void:
	for k: String in ["maxEnemies", "loadRadius"]:
		assert_eq(Graphics.resolve(0)[k], Graphics.resolve(2)[k], k)
	assert_gte(int(Graphics.resolve(0)["loadRadius"]), 2, "the ground fills the camera at every tier")


func test_old_files_map() -> void:
	var cases: Array = [[{"tier": 0}, 0], [{"tier": 1}, 0], [{"tier": 2}, 1], [{"tier": 3}, 2], [{"tier": 4}, 2],
		[{"tier": 1, "gfxCustom": true, "gfx": {"scale": 0.5}}, 2], [{"quality": 0}, 0], [{"quality": 1}, 1], [{"quality": 2}, 2],
		[{"gfxTier": 0}, 0], [{"gfxTier": 2}, 2], [{}, 1]]
	for c: Array in cases:
		Settings.from_dict(c[0])
		assert_eq(Settings.quality, int(c[1]), str(c[0]))
	Settings.set_tier(0)
	var d: Dictionary = Settings.to_dict()
	assert_eq(int(d["gfxTier"]), 0)
	assert_false(d.has("gfx") or d.has("gfxCustom") or d.has("tier"))
	Settings.from_dict(d)
	assert_eq(Settings.quality, 0)


func test_first_start_medium() -> void:
	assert_eq(Graphics.default_tier(), 1)


## Moving MultiMeshes (enemies, effects) are never culled by a box smaller than the world (frontier far camps).
func test_world_aabb_covers_worlds() -> void:
	for w: String in ["world", "worlds/frontier"]:
		var hs: float = float(Data.json(w).get("halfSize", 150.0))
		assert_true(MeshKit.WORLD_AABB.has_point(Vector3(hs, 0, hs)) and MeshKit.WORLD_AABB.has_point(Vector3(-hs, 300, -hs)), w)
