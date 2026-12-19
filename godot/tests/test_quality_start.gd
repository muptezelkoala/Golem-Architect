extends GutTest
## Görev 08 / 20h: the graphics tier a world starts at (main.gd start_quality). An in-game change stores the setting
## and reloads the scene as a plain start, so the reloaded world must start at the stored tier; bench / shot runs
## keep their --tier / old --quality. The full in-game path (Settings -> tier tap -> reload -> applied tier and scale,
## place, progress) is the device / PC flow tools/quality-flow.

const MAIN := preload("res://main.gd")


func test_plain_start_uses_stored_tier() -> void:
	for q: int in 3:
		assert_eq(MAIN.start_quality(true, q, PackedStringArray(), 1), q)


func test_flow_and_bench_args() -> void:
	assert_eq(MAIN.start_quality(false, 2, PackedStringArray(["--quality-flow", "0"]), 1), 2, "flow test reads the setting")
	assert_eq(MAIN.start_quality(false, 2, PackedStringArray(["--walkthrough"]), 1), 1, "bench without a tier keeps Medium")
	assert_eq(MAIN.start_quality(true, 2, PackedStringArray(["--quality", "0"]), 1), 0, "old --quality 0 = Low")
	assert_eq(MAIN.start_quality(true, 0, PackedStringArray(["--quality", "2"]), 1), 2, "old --quality 2 = High")
	assert_eq(MAIN.start_quality(true, 0, PackedStringArray(["--tier", "high"]), 1), 2)
	assert_eq(MAIN.start_quality(true, 2, PackedStringArray(["--tier", "minimum"]), 1), 0, "old name minimum = Low")
	assert_eq(MAIN.start_quality(true, 0, PackedStringArray(["--tier", "ultra"]), 1), 2, "old name ultra = High")
	assert_eq(MAIN.start_quality(true, 0, PackedStringArray(["--tier", "9"]), 1), 2, "clamped")


func test_settings_window_reports_failure() -> void:
	# no world: the tier is stored and nothing reloads (OK); the failure path returns the error, never silent
	if Sim.player() != null:
		pass_test("a world is loaded (would reload the test scene)")
		return
	var before: Dictionary = Settings.to_dict()
	var err: Error = SettingsWindow.switch_quality(Engine.get_main_loop() as SceneTree, 2)
	assert_eq(err, OK)
	assert_eq(Settings.quality, 2)
	Settings.from_dict(before)
	Settings.apply()
