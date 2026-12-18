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


## Aşama 23.7: looks per sim type (Aşama 23.8: the chosen 1-2, data/art/choices.json enemies), mixed by entity id (seeded), one VAT MultiMesh per look.
func test_looks_mixed_per_type() -> void:
	for type: String in ["minion", "rogue", "warrior", "mage"]:
		var l: PackedStringArray = SkeletonKit.looks(type)
		assert_between(l.size(), 8, 8, type + ": 8 looks (Aşama 23.9)")
		var seen: Dictionary = {}
		for id: int in range(1, 60):
			var look: String = SkeletonKit.look_of(type, id)
			assert_eq(look, SkeletonKit.look_of(type, id), "deterministic")
			assert_true(ResourceLoader.exists(SkeletonKit.look_path(look)), look)
			seen[look] = true
		assert_eq(seen.size(), l.size(), type + ": every look used")
	assert_gt(SkeletonKit.look_scale("warrior_v3"), 1.0, "warrior is bigger")
	var w: SimWorld = SimFixture.bare_world(23)
	SimFixture.golem(w, 0.0, 0.0)
	var view: EnemyView = EnemyView.create("vat")
	add_child_autofree(view)
	for i: int in 24:
		var e: SimEntity = w.spawn_enemy("minion", float(i % 6), 5.0 + float(i / 6))
		e.spawn_ticks = 0
	view.sync(w, 1.0, 0.016)
	var drawn: int = 0
	var batches: int = 0
	for c: Node in view.get_children():
		if c.name.begins_with("enemies_minion_v"):
			drawn += (c as MultiMeshInstance3D).multimesh.visible_instance_count
			batches += 1
	assert_eq(drawn, 24)
	assert_eq(batches, SkeletonKit.looks("minion").size(), "one MultiMesh per look")


func test_visible_crowd_exceeds_even_ultra() -> void:
	var w: SimWorld = SimFixture.bare_world(24)
	SimFixture.golem(w, 0.0, 0.0)
	var view := EnemyView.new()
	add_child_autofree(view)
	var cam := Camera3D.new()
	add_child_autofree(cam)
	cam.position = Vector3(0, 1, 10)
	view.set_camera(cam)
	for i: int in 60:
		w.spawn_enemy("minion", float(i % 4) * 0.25, 0.0)
	w.spawn_enemy("minion", 1000.0, 0.0)
	view.sync(w, 1.0, 0.016)
	assert_eq(view.visible_count, 60)
	assert_eq(w.entities.size(), 62)


func test_particle_pool_expiry_and_reuse() -> void:
	var fx := VfxView.new()
	add_child_autofree(fx)
	fx.setup(null, 0)
	fx.set_sources([{"kind": "campfire", "id": "a"}])
	assert_gt(fx._sources[0]["keys"].size(), 0)
	fx.enabled = false
	var mm: MultiMesh = fx._add.multimesh
	assert_eq(mm.visible_instance_count, 0)
	for i: int in mm.instance_count + 1:
		fx.emit(true, 0, 0, Vector3.ZERO, Vector3.ZERO, Color.WHITE, 0.25, 1.0, 1.0)
	assert_eq(mm.visible_instance_count, mm.instance_count)
	fx.sync(null, 0.5, Vector3.ZERO)
	assert_eq(mm.visible_instance_count, 0)
	fx.emit(true, 0, 0, Vector3.ZERO, Vector3.ZERO, Color.WHITE, 0.25, 1.0, 1.0)
	assert_eq(fx.alive(), 1)
	assert_gt(mm.visible_instance_count, 0)
	assert_eq(fx._alpha.multimesh.visible_instance_count, 0)
