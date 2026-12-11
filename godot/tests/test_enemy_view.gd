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


## Aşama 23.5: the animated views keep the same contract (counts, corpse cap, HP bars) and states pick clips.
func test_animated_views_same_contract() -> void:
	for kind: String in ["vat", "skinned"]:
		var w: SimWorld = SimFixture.bare_world(22)
		SimFixture.golem(w, 0.0, 0.0)
		var view: EnemyView = EnemyView.create(kind)
		add_child_autofree(view)
		var cap: int = int(DataStore.load_json("render")["corpse"]["maxDrawn"])
		for i: int in cap + 2:
			var e: SimEntity = w.spawn_enemy("minion", float(i), 5.0)
			e.dead_ticks = 1 + i
		var hurt: SimEntity = w.spawn_enemy("warrior", 0.0, 8.0)
		hurt.hp = hurt.max_hp * 0.5
		hurt.spawn_ticks = 0
		hurt.windup_total = 10
		hurt.windup_ticks = 5
		w.spawn_enemy("mage", 2.0, 8.0)
		view.sync(w, 1.0, 0.016)
		assert_eq(view.corpses_drawn, cap, kind)
		assert_eq(view.visible_count, 2, kind)
		var bars: MultiMeshInstance3D = view.get_node("hp_bars")
		assert_eq(bars.multimesh.visible_instance_count, 2, kind)
		assert_eq(str(view._anim[hurt.id][0]), "attack", kind + " windup -> attack clip")
		assert_almost_eq(float(view._anim[hurt.id][1]), 0.5 * SkeletonKit.strike("warrior") * SkeletonKit.length("warrior", "attack"), 0.001, kind)


func test_vat_bake_rest_frames() -> void:
	var v: Dictionary = SkeletonKit.vat("minion")
	var tex: ImageTexture = v["tex"]
	var clips: Dictionary = v["clips"]
	assert_eq(clips.size(), 8)
	assert_eq(tex.get_height(), int(v["rows"]))
	assert_lt(int(v["rows"]), 2048, "frame row index stays exact in half-float custom data")
	# Bone matrices are finite and near unit scale.
	var img: Image = tex.get_image()
	var c: Color = img.get_pixel(0, 0)
	assert_true(is_finite(c.r) and absf(c.r) <= 1.5)
