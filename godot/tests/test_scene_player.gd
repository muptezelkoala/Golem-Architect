extends GutTest
## Görev 32a scripted scenes (ScenePlayer): the JSON loads and validates (a broken step is reported and skipped), taps
## advance in order (typewriter first, then the next step), skip ends the scene, the sim runs exactly as without a
## scene (render only: no pause, no command, no write) and every text key is in strings.csv.

const DT: float = 1.0 / 30.0

var gu: GameUi


func before_each() -> void:
	Sim.start_new(1, true)
	Sim.paused = false


func after_each() -> void:
	Sim.paused = false


func _player() -> ScenePlayer:
	var sp: ScenePlayer = ScenePlayer.new()
	sp.resolver = func(spec: Variant) -> Vector2:
		return Vector2(float(spec[0]), float(spec[1])) if spec is Array else Vector2.ZERO
	return sp


func test_json_loads_and_broken_steps_are_skipped() -> void:
	var steps: Array[Dictionary] = ScenePlayer.load_steps("test_scene")
	assert_eq(steps.size(), 6)
	var kinds: Dictionary = {}
	for s: Dictionary in steps:
		kinds[str(s["type"])] = int(kinds.get(str(s["type"]), 0)) + 1
	assert_eq(kinds, {"camera": 2, "line": 2, "thought": 1, "wait": 1})
	var bad: Dictionary = {"id": "bad", "steps": [
		{"type": "line", "speaker": "npc.elder", "text": "scene.test_scene.l1"},
		{"type": "dance"},
		{"type": "line", "text": "scene.test_scene.l1"},
		{"type": "camera", "target": "nowhere", "duration": 1.0},
		{"type": "camera", "target": [3, 4]},
		{"type": "wait"},
		"oops",
		{"type": "camera", "target": [3, 4], "zoom": 0.8, "duration": 0.5},
		{"type": "thought", "text": "scene.test_scene.t1"}]}
	var ok: Array[Dictionary] = ScenePlayer.validate(bad)
	assert_eq(ok.size(), 3)
	assert_eq(str(ok[1]["type"]), "camera")
	assert_eq(ScenePlayer.validate({"id": "none"}).size(), 0)
	assert_false(ScenePlayer.new().start("no_such_scene_32a"))
	# 6 broken steps + no steps array + missing file (GUT counts the test's errors cumulatively)
	assert_push_error_count(8)


func test_advance_order_and_typewriter() -> void:
	var sp: ScenePlayer = _player()
	var list: Array[Dictionary] = [
		{"type": "camera", "target": [10, 0], "zoom": 0.5, "duration": 1.0},
		{"type": "line", "speaker": "npc.elder", "text": "scene.test_scene.l1"},
		{"type": "thought", "text": "scene.test_scene.t1"},
		{"type": "wait", "duration": 0.5},
		{"type": "line", "speaker": "scene.test_scene.voice", "text": "scene.test_scene.l2"}]
	assert_true(sp.start_steps("t", list))
	assert_eq(sp.step_type(), "camera")
	assert_true(sp.cam_active)
	sp.update(0.5)
	# eased halfway: smoothstep(0.5) = 0.5
	assert_almost_eq(sp.cam_point.x, 5.0, 0.01)
	assert_almost_eq(sp.cam_zoom, 0.75, 0.01)
	sp.update(0.6)
	assert_eq(sp.step_type(), "line")
	assert_almost_eq(sp.cam_point.x, 10.0, 0.01)
	assert_eq(sp.speaker(), tr("npc.elder"))
	assert_true(sp.typing())
	sp.update(0.1)
	assert_true(sp.typing())
	sp.advance()  # finishes the typewriter, same step
	assert_false(sp.typing())
	assert_eq(sp.step_type(), "line")
	sp.advance()
	assert_eq(sp.step_type(), "thought")
	assert_eq(sp.text(), tr("scene.test_scene.t1"))
	sp.update(60.0)  # typewriter done by time
	assert_false(sp.typing())
	assert_eq(sp.step_type(), "thought", "a line waits for a tap")
	sp.advance()
	assert_eq(sp.step_type(), "wait")
	sp.update(0.6)
	assert_eq(sp.step_type(), "line")
	watch_signals(sp)
	sp.advance()
	sp.advance()
	assert_signal_emitted(sp, "finished")
	assert_false(sp.is_playing())
	assert_false(sp.cam_active)


func test_skip_finishes() -> void:
	var sp: ScenePlayer = _player()
	assert_true(sp.start_steps("test_scene", ScenePlayer.load_steps("test_scene")))
	watch_signals(sp)
	sp.update(0.3)
	sp.skip()
	assert_signal_emitted(sp, "finished")
	assert_false(sp.is_playing())
	assert_false(sp.cam_active)
	assert_eq(sp.cam_zoom, 1.0)


func test_game_ui_scene_layer_hides_hud_and_skips() -> void:
	gu = GameUi.new()
	add_child_autofree(gu)
	var hudlike: Control = Control.new()
	add_child_autofree(hudlike)
	gu.hide_nodes = [hudlike] as Array[CanvasItem]
	assert_true(gu.play_scene("test_scene"))
	assert_true(gu.scene_playing())
	assert_false(gu.is_open(), "a scene is not a window")
	assert_false(Sim.paused)
	assert_false(hudlike.visible)
	var skip_b: Button = gu.find_child("Skip", true, false) as Button
	assert_not_null(skip_b)
	assert_true(skip_b.size.y >= gu.touch - 0.5, "Skip at touch size")
	assert_not_null(gu.find_child("TalkPanel", true, false))
	skip_b.pressed.emit()
	assert_false(gu.scene_playing())
	assert_true(hudlike.visible)
	assert_false(Sim.paused)


## Golem position, tick, RNG states and every entity's place / hp.
func _sim_hash() -> String:
	var w: SimWorld = Sim.world
	var p: SimEntity = Sim.player()
	var parts: Array = [w.tick, p.x, p.z, p.hp, w.rng.state, w.loot_rng.state, Sim.paused]
	var ids: Array = w.entities.keys()
	ids.sort()
	for i: Variant in ids:
		var e: SimEntity = w.entities[i]
		parts.append([int(i), e.x, e.z, e.hp])
	return str(hash(str(parts))) + ":" + str(w.tick)


func _run(ticks: int, with_scene: bool) -> String:
	Sim.start_new(1, true)
	Sim.paused = false
	Sim.set_move_dir(0.0, 0.0)
	var ui: GameUi = null
	if with_scene:
		ui = GameUi.new()
		add_child_autofree(ui)
		assert_true(ui.play_scene("test_scene"))
	for t: int in ticks:
		if ui != null:
			ui._process(DT)
			if t % 20 == 19 and ui.scene != null:
				ui.scene.advance()
		Sim.step_tick()
	if ui != null and ui.scene != null:
		ui.scene.skip()
	return _sim_hash()


func test_sim_state_same_with_and_without_scene() -> void:
	var plain: String = _run(150, false)
	var scened: String = _run(150, true)
	assert_eq(scened, plain)


func test_all_scene_text_keys_in_strings_csv() -> void:
	var keys: Dictionary = {}
	for line: String in FileAccess.get_file_as_string("res://data/loc/strings.csv").split("\n"):
		keys[line.get_slice(",", 0)] = true
	var dir: DirAccess = DirAccess.open("res://data/scenes")
	assert_not_null(dir)
	var n: int = 0
	for f: String in dir.get_files():
		if not f.ends_with(".json"):
			continue
		var list: Array[Dictionary] = ScenePlayer.load_steps(f.get_basename())
		for k: String in ScenePlayer.text_keys(list):
			n += 1
			assert_true(keys.has(k), "%s: %s missing in strings.csv" % [f, k])
	assert_true(keys.has("scene.skip"))
	assert_gt(n, 0)
