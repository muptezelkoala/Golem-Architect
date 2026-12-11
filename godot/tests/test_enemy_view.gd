extends GutTest
## EnemyView (render interface): reads the sim only; at most render.json corpse.maxDrawn corpses drawn, newest
## first; living enemies all drawn; HP bars only for hurt ones.


func test_corpse_cap_and_counts() -> void:
	var w: SimWorld = SimFixture.bare_world(21)
	SimFixture.golem(w, 0.0, 0.0)
	var view: EnemyView = EnemyView.new()
	add_child_autofree(view)
	var cap: int = int(DataStore.load_json("render")["corpse"]["maxDrawn"])
	for i: int in cap + 4:
		var e: SimEntity = w.spawn_enemy("minion", float(i), 5.0)
		e.dead_ticks = 1 + i
	var hurt: SimEntity = w.spawn_enemy("rogue", 0.0, 8.0)
	hurt.hp = hurt.max_hp * 0.5
	w.spawn_enemy("mage", 2.0, 8.0)
	view.sync(w, 1.0, 0.016)
	assert_eq(view.corpses_drawn, cap)
	assert_eq(view.visible_count, 2)
	var minion: MultiMeshInstance3D = view.get_node("enemies_minion")
	assert_eq(minion.multimesh.visible_instance_count, cap)
	var bars: MultiMeshInstance3D = view.get_node("hp_bars")
	assert_eq(bars.multimesh.visible_instance_count, 2, "one hurt enemy: back + fill")
