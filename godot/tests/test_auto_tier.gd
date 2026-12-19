extends GutTest
## Görev 20i: automatic graphics tier (render/auto_tier.gd), its stored flag (Settings.gfx_auto) and the shortened
## loading pre-warm (Prewarm.pick_spots). Tier values are untouched; only the choice is automatic.

var _before: Dictionary


func before_each() -> void:
	_before = Settings.to_dict()


func after_each() -> void:
	Settings.from_dict(_before)


func test_choice_from_gpu_time() -> void:
	var c: Dictionary = AutoTier.cfg()
	assert_true(c.has("cost") and c.has("targetMs"), "graphics.json autoDetect")
	# measured at Medium: the tablet (~31 ms at the camp) keeps Medium, a 10 FPS phone gets Low, a fast GPU High
	assert_eq(AutoTier.choose(31.0, 1, c), 1)
	assert_eq(AutoTier.choose(100.0, 1, c), 0)
	assert_eq(AutoTier.choose(12.0, 1, c), 2)
	# measured at High: 65 ms (tablet 15 FPS) -> Medium
	assert_eq(AutoTier.choose(65.0, 2, c), 1)
	# measured at Low: 15 ms predicts Medium ~27 ms, High ~57 ms -> Medium
	assert_eq(AutoTier.choose(15.0, 0, c), 1)


func test_failed_measurement_is_low() -> void:
	assert_eq(AutoTier.choose(0.0, 1, AutoTier.cfg()), 0)
	assert_eq(AutoTier.choose(-1.0, 2, AutoTier.cfg()), 0)
	assert_eq(AutoTier.median(PackedFloat32Array()), 0.0)
	assert_eq(AutoTier.median(PackedFloat32Array([5.0, 40.0, 7.0])), 7.0)


func test_tier_values_untouched() -> void:
	assert_almost_eq(float(Graphics.resolve(0)["scale"]), 0.70, 0.001)
	assert_almost_eq(float(Graphics.resolve(1)["scale"]), 0.85, 0.001)
	assert_almost_eq(float(Graphics.resolve(2)["scale"]), 1.00, 0.001)
	assert_false(Graphics.resolve(1).has("autoDetect"), "detection config is not a render key")


func test_flag_stored_and_old_files_measured_once() -> void:
	Settings.from_dict({"gfxTier": 2})
	assert_false(Settings.gfx_auto, "a file without gfxAuto (first start / before 20i) is measured")
	assert_eq(Settings.quality, 2)
	Settings.gfx_auto = true
	var d: Dictionary = Settings.to_dict()
	assert_true(bool(d["gfxAuto"]))
	Settings.from_dict({"gfxTier": 0, "gfxAuto": true})
	assert_true(Settings.gfx_auto, "a chosen tier is not measured again")
	assert_eq(Settings.quality, 0)


func test_prewarm_spots_near_only() -> void:
	var start: Vector3 = Vector3(22.0, 0.0, -59.0)
	var village: Dictionary = {"x": 17.0, "z": -17.0}
	var camps: Array = [{"x": 17.0, "z": -17.0}, {"x": -21.0, "z": 16.0}, {"x": -25.0, "z": -10.0}, {"x": -480.0, "z": -520.0}, {"x": 560.0, "z": -320.0}]
	var s: Array[Vector3] = Prewarm.pick_spots(start, village, camps)
	assert_eq(s.size(), 3, "nearest real camp, village, start")
	assert_eq(s[0], Vector3(-25.0, 0.0, -10.0), "the raiders camp in the village is skipped, far camps too")
	assert_eq(s[1], Vector3(17.0, 0.0, -17.0))
	assert_eq(s[2], start, "ends (and holds) at the start")
	assert_eq(Prewarm.pick_spots(start, {"x": 900.0, "z": 900.0}, []), [start] as Array[Vector3])
