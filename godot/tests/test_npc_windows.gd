extends GutTest
## Aşama 25 windows: dialogue / forge / trade / training build and act through sim commands; the dialogue walks
## the elder's intro, accepts Q1 and closes; direct NPCs open their window without a dialogue.

var gu: GameUi


func before_each() -> void:
	Sim.start_new(1, true)
	Sim.paused = false
	VillageSys.force_state(Sim.world, "start", "repaired")
	gu = GameUi.new()
	add_child_autofree(gu)


func after_each() -> void:
	if gu.is_open():
		gu.close()
	Sim.paused = false


func _stand(npc: String) -> void:
	var p: SimEntity = Sim.player()
	var n: Dictionary = Sim.data.npcs_by_id[npc]
	var vd: Dictionary = Sim.data.village
	var sp: Dictionary = VillageSys.npc_spot(n, Sim.world.village_state)
	p.x = float(vd["x"]) + float(sp["x"])
	p.z = float(vd["z"]) + float(sp["z"])


func test_direct_npcs_open_their_window() -> void:
	for pair: Array in [["smith", "craft"], ["trader", "trade"], ["master", "master"]]:
		_stand(str(pair[0]))
		gu.open_npc(str(pair[0]))
		await wait_process_frames(1)
		assert_eq(gu.current, str(pair[1]))
		assert_gt(gu.window().get_child_count(), 0)
		gu.close()


func test_elder_dialogue_offers_and_accepts_q1() -> void:
	VillageSys.force_state(Sim.world, "start", "invaded")
	_stand("elder")
	var p: SimEntity = Sim.player()
	QuestSys.add_flag(p, "escort_go")
	QuestSys.add_flag(p, "escort_done")
	gu.open_npc("elder")
	await wait_process_frames(1)
	assert_eq(gu.current, "dialog")
	assert_eq(gu.dlg_node, "intro")
	assert_not_null(gu.window().find_child("Choice0", true, false))
	(gu.window().find_child("Choice0", true, false) as Button).pressed.emit()
	await wait_process_frames(1)
	assert_eq(gu.dlg_node, "offer")
	(gu.window().find_child("Choice0", true, false) as Button).pressed.emit()
	await wait_process_frames(1)
	assert_eq(QuestSys.status(Sim.world, p, "clear_raiders"), "active")
	assert_eq(gu.dlg_node, "accepted")
	(gu.window().find_child("Choice0", true, false) as Button).pressed.emit()
	await wait_process_frames(1)
	assert_false(gu.is_open())


func test_trade_window_sells_through_the_sim() -> void:
	_stand("trader")
	var p: SimEntity = Sim.player()
	p.materials = {"iron": 4}
	gu.open_npc("trader")
	await wait_process_frames(1)
	gu.trade_buy = false
	gu.sel = "iron"
	gu.trade_qty = 4
	gu.refresh()
	await wait_process_frames(1)
	(gu.window().find_child("Confirm", true, false) as Button).pressed.emit()
	assert_eq(p.gold, 4 * EconOps.sell_price(Sim.world, "iron"))
	assert_false(p.materials.has("iron"))


func test_forge_crafts_when_affordable() -> void:
	_stand("smith")
	var p: SimEntity = Sim.player()
	p.materials = {"bone": 6, "cloth": 3}
	gu.open_npc("smith")
	await wait_process_frames(1)
	gu.sel = "head_rare"
	gu.refresh()
	await wait_process_frames(1)
	var mk: Button = gu.window().find_child("Make", true, false)
	assert_false(mk.disabled)
	mk.pressed.emit()
	assert_true(p.inventory.has("head_rare"))
	assert_true(p.materials.is_empty())
