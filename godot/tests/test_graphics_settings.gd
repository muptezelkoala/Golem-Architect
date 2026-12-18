extends GutTest
## Görev 09: graphics tiers + Custom (render/graphics.gd, data/art/graphics.json, Settings): stored / loaded values,
## old 0/1/2 mapping, Custom on a single change, live / reload split, resolved render keys.

var _before: Dictionary


func before_each() -> void:
	_before = Settings.to_dict()


func after_each() -> void:
	Settings.from_dict(_before)


func test_presets_complete_and_ordered() -> void:
	var keys: Array = []
	for d: Dictionary in Graphics.keys():
		keys.append(str(d["key"]))
	for t: int in Graphics.TIERS.size():
		var p: Dictionary = Graphics.preset(t)
		for k: String in keys:
			assert_true(p.has(k), "%s has %s" % [Graphics.TIERS[t], k])
		var r: Dictionary = Graphics.resolve(p, t)
		for rk: String in ["scale", "scaleMin", "gpuBudget", "shadowSplits", "shadowSize", "msaa", "terrainDetail", "decorRange", "cover", "particles", "maxEnemies"]:
			assert_true(r.has(rk), "%s resolves %s" % [Graphics.TIERS[t], rk])
	# visibly different steps: 3D scale, view distance and enemies drawn rise with the tier
	for t: int in range(1, Graphics.TIERS.size()):
		assert_gt(float(Graphics.preset(t)["scale"]), float(Graphics.preset(t - 1)["scale"]))
		assert_true(float(Graphics.preset(t)["viewDistance"]) >= float(Graphics.preset(t - 1)["viewDistance"]))
		assert_gt(int(Graphics.preset(t)["maxEnemies"]), int(Graphics.preset(t - 1)["maxEnemies"]))
	assert_false(bool(Graphics.resolve(Graphics.preset(0), 0)["shadowsOn"]), "Minimum: no sun shadows")
	assert_true(bool(Graphics.resolve(Graphics.preset(0), 0)["terrainLow"]), "Minimum: baked terrain")
	assert_eq(int(Graphics.resolve(Graphics.preset(4), 4)["msaa"]), 2, "Ultra: MSAA 2x")


func test_legacy_quality_maps_to_tiers() -> void:
	for q: int in 3:
		Settings.from_dict({"quality": q})
		assert_eq(Settings.quality, q + 1, "old %d" % q)
		assert_false(Settings.gfx_custom)


func test_store_and_load_custom() -> void:
	Settings.set_tier(3)
	Settings.set_gfx("shadows", "low")
	Settings.set_gfx("scale", 0.65)
	assert_true(Settings.gfx_custom)
	var d: Dictionary = JSON.parse_string(JSON.stringify(Settings.to_dict()))
	Settings.from_dict({})
	Settings.from_dict(d)
	assert_eq(Settings.quality, 3)
	assert_true(Settings.gfx_custom)
	var e: Dictionary = Settings.graphics()
	assert_eq(str(e["shadows"]), "low")
	assert_almost_eq(float(e["scale"]), 0.65, 0.001)
	assert_eq(str(e["terrain"]), str(Graphics.preset(3)["terrain"]), "other keys from the tier")
	# back to the preset value: no override left, not Custom
	Settings.set_gfx("shadows", Graphics.preset(3)["shadows"])
	Settings.set_gfx("scale", Graphics.preset(3)["scale"])
	assert_false(Settings.gfx_custom)
	# a preset clears the overrides
	Settings.set_gfx("glow", false)
	Settings.set_tier(1)
	assert_false(Settings.gfx_custom)
	assert_eq(Settings.graphics(), Graphics.preset(1))


func test_live_and_reload_split() -> void:
	var a: Dictionary = Graphics.preset(2)
	var b: Dictionary = a.duplicate()
	b["scale"] = 0.5
	b["glow"] = false
	b["maxEnemies"] = 10
	assert_eq(Graphics.needs_reload(a, b, 2, 2).size(), 0, "scale / glow / crowd are live")
	b["viewDistance"] = 100
	assert_true("viewDistance" in Graphics.needs_reload(a, b, 2, 2))
	var c: Dictionary = a.duplicate()
	c["shadows"] = "off"
	assert_true("shadows" in Graphics.needs_reload(a, c, 2, 2), "shadows on -> off rebuilds (casters)")
	c["shadows"] = "high"
	assert_eq(Graphics.needs_reload(a, c, 2, 2).size(), 0, "shadow quality is live")
	assert_true("tier" in Graphics.needs_reload(a, a, 2, 3), "tier class change rebuilds")


func test_auto_tier_valid() -> void:
	var t: int = Graphics.auto_tier()
	assert_between(t, 0, Graphics.TIERS.size() - 1)


func test_retired_fsr_override() -> void:
	Settings.from_dict({"tier": 4, "gfxCustom": true, "gfx": {"upscale": "fsr"}})
	assert_false(Settings.gfx_custom)
	Settings.from_dict({"tier": 4, "gfxCustom": true, "gfx": {"upscale": "fsr", "scale": 0.8}})
	assert_eq(Settings.gfx, {"scale": 0.8})


func test_mobile_scaling_hysteresis() -> void:
	assert_false(Graphics.effective(4, {"upscale": "fsr"}).has("upscale"))
	var control: AutoScale = AutoScale.new()
	control.budget = 10.0
	assert_false(control.severe_load(0.5, 10, 300.0)) # cooldown
	control._cool = 0.0
	assert_false(control.severe_load(0.5, 2, 80.0))
	assert_true(control.severe_load(0.5, 10, 300.0))
	assert_false(control.severe_load(0.5, 10, 190.0))
	# Görev 11 warm-up: one window over the budget steps down at once
	assert_true(control.warming())
	assert_lt(control.next_scale(0.7, 12.0), 0.7)
	control._high_run = 0
	control._age = AutoScale.WARMUP
	assert_false(control.warming())
	assert_almost_eq(control.next_scale(0.7, 12.0), 0.7, 0.001)
	assert_lt(control.next_scale(0.7, 12.0), 0.7)
	assert_almost_eq(control.next_scale(0.5, 40.0), 0.5, 0.001)
	for i: int in 2:
		assert_almost_eq(control.next_scale(0.5, 5.0), 0.5, 0.001)
	assert_gt(control.next_scale(0.5, 5.0), 0.5)
	control.free()
