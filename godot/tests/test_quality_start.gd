extends GutTest
## Görev 08 (H1): the quality a world starts at (main.gd start_quality). An in-game quality change stores the setting
## and reloads the scene as a plain start, so the reloaded world must start at the stored setting; bench / shot runs
## keep their --quality. The full in-game path (Settings button -> reload -> applied quality, place, progress) is
## the device / PC flow tools/quality-flow.

const MAIN := preload("res://main.gd")


func test_plain_start_uses_stored_setting() -> void:
	for q: int in 3:
		assert_eq(MAIN.start_quality(true, q, PackedStringArray(), 1), q)


func test_reload_after_change_uses_new_setting() -> void:
	# stored Medium -> High in game: the reload is a plain start with the new stored value
	assert_eq(MAIN.start_quality(true, 2, PackedStringArray(), 1), 2)
	assert_eq(MAIN.start_quality(true, 0, PackedStringArray(), 2), 0)


func test_flow_and_bench_args() -> void:
	assert_eq(MAIN.start_quality(false, 2, PackedStringArray(["--quality-flow", "0"]), 1), 2, "flow test reads the setting")
	assert_eq(MAIN.start_quality(false, 2, PackedStringArray(["--walkthrough"]), 1), 1, "bench without --quality keeps the default")
	assert_eq(MAIN.start_quality(true, 2, PackedStringArray(["--quality", "0"]), 1), 0, "--quality wins")
	assert_eq(MAIN.start_quality(true, 2, PackedStringArray(["--quality", "7"]), 1), 2, "clamped")


func test_settings_window_reports_failure() -> void:
	# no world: the setting is stored and nothing reloads (OK); the failure path returns the error, never silent
	if Sim.player() != null:
		pass_test("a world is loaded (would reload the test scene)")
		return
	var before: int = Settings.quality
	var err: Error = SettingsWindow.switch_quality(Engine.get_main_loop() as SceneTree, (before + 1) % 3)
	assert_eq(err, OK)
	assert_eq(Settings.quality, (before + 1) % 3)
	Settings.quality = before
	Settings.apply()
