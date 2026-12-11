extends GutTest
## Aşama 24 windows: opening one pauses the sim, hides the HUD and the controls and stops the 3D world; closing
## restores all of it; every window builds; Android back steps out.

var gu: GameUi
var hud: Control
var ctl: TouchControls
var world: Node3D


func before_each() -> void:
	Sim.start_new(1, false)
	Sim.paused = false
	gu = GameUi.new()
	ctl = TouchControls.new()
	hud = Control.new()
	add_child_autofree(ctl)
	add_child_autofree(hud)
	gu.controls = ctl
	world = Node3D.new()
	add_child_autofree(world)
	gu.world_nodes = [world] as Array[Node3D]
	gu.hide_nodes = [hud] as Array[CanvasItem]
	add_child_autofree(gu)


func after_each() -> void:
	if gu.is_open():
		gu.close()
	Sim.paused = false


func test_open_pauses_and_hides() -> void:
	gu.open("bag")
	assert_true(Sim.paused, "sim paused")
	assert_false(hud.visible, "HUD hidden")
	assert_false(ctl.visible, "controls hidden")
	assert_false(world.visible, "3D world not drawn")
	gu.open("map")
	assert_true(Sim.paused, "still paused when switching tabs")
	gu.close()
	assert_false(Sim.paused)
	assert_true(hud.visible)
	assert_true(ctl.visible)
	assert_true(world.visible)


func test_every_window_builds() -> void:
	for id: String in ["map", "bag", "quests", "codex", "skills", "pause", "settings", "saves_save", "saves_load"]:
		gu.open(id)
		await wait_process_frames(1)
		assert_eq(gu.current, id)
		assert_not_null(gu.window(), id)
		if id != "map":
			assert_gt(gu.window().get_child_count(), 0, "empty window " + id)
	gu.close()


func test_back_button() -> void:
	gu.back()
	assert_eq(gu.current, "pause", "back opens Pause")
	gu.open("settings")
	gu.back()
	assert_eq(gu.current, "pause", "back from Settings returns to Pause")
	gu.back()
	assert_eq(gu.current, "", "back closes")
	assert_false(Sim.paused)


func test_tab_hit_test() -> void:
	gu._fit()
	assert_eq(gu.bar().size(), 5)
	assert_eq(gu.hit_test(gu.bar()[1].get_center()), "bag")
	assert_eq(gu.hit_test(gu.pause_button().get_center()), "pause")
	assert_eq(gu.hit_test(Vector2(-10, -10)), "")
	# The joystick ignores touches that start on the bar.
	assert_true(ctl._in_blocked(gu.bar()[0].get_center()))


func test_codex_and_discovery() -> void:
	Sim.start_new(1, true)
	Save.reset_progress()
	var e: SimEntity = Sim.world.spawn_enemy("minion", 5.0, 5.0)
	gu.on_events([{"type": "damage", "target": e.id, "source": Sim.player_id, "amount": 5.0}, {"type": "death", "id": e.id, "by": Sim.player_id}, {"type": "lootGain", "id": Sim.player_id, "material": "bone", "count": 2}] as Array[Dictionary], Sim.player_id)
	assert_eq(int(Save.codex["enemies"]["minion"]), 1)
	assert_eq(int(Save.codex["loot"]["bone"]), 2)
	var c: SimWorld.CampState = Sim.world.camps[0]
	gu.discover(c.x + 1.0, c.z)
	assert_true(Save.discovered.has(c.id))
	Save.reset_progress()
