extends GutTest
## Görev 20h visibility invariants (any tier, any device): every live enemy in the camera view has a drawn instance
## whose MultiMesh is not culled away (far frontier camps, ridges); a tier's offscreen budget never hides one in view;
## enemies of a camp that just woke are drawn in the same frame; the GPU ground window always covers the ground the
## camera shows, however starved the streaming queue is; the chunk worker builds the nearest missing ground first and
## drops stale work; the map draws every tile of the explored view. Sim + render state counts (headless); the
## pictures are checked by tools/visual-check (PC and tablet).

const FAR: Vector3 = Vector3(712.0, 0.0, -655.0)


func _camera(target: Vector3) -> Camera3D:
	var cam: Camera3D = Camera3D.new()
	add_child_autofree(cam)
	cam.fov = 28.0
	cam.far = 400.0
	cam.position = target + Vector3(0.0, 20.0, 34.0)
	cam.look_at(target)
	return cam


static func _in_view(planes: Array[Plane], p: Vector3) -> bool:
	for pl: Plane in planes:
		if pl.distance_to(p) > 0.0:
			return false
	return true


## Every MultiMesh with instances: its culling box holds each instance (else the engine culls the whole group).
func _assert_boxes_hold(view: EnemyView, label: String) -> void:
	var held: int = 0
	for c: Node in view.get_children():
		var mmi: MultiMeshInstance3D = c as MultiMeshInstance3D
		if mmi == null or mmi.multimesh == null:
			continue
		var box: AABB = mmi.global_transform * (mmi.custom_aabb if mmi.custom_aabb.has_volume() else mmi.multimesh.get_aabb())
		for i: int in mmi.multimesh.visible_instance_count:
			var o: Vector3 = mmi.global_transform * mmi.multimesh.get_instance_transform(i).origin
			assert_true(box.has_point(o), "%s: %s instance %d at %s outside its culling box" % [label, mmi.name, i, str(o)])
			held += 1
	assert_gt(held, 0, label + ": instances drawn")


func test_far_camp_enemies_drawn_any_tier() -> void:
	var prev: Dictionary = ArtDirector.gfx
	for tier: int in 3:
		for kind: String in ["vat", "placeholder"]:
			ArtDirector.gfx = Graphics.resolve(tier)
			ArtDirector.gfx["maxEnemies"] = 0  # worst case: no offscreen budget at all
			var w: SimWorld = SimFixture.bare_world(31)
			SimFixture.golem(w, FAR.x, FAR.z)
			var view: EnemyView = EnemyView.create(kind)
			add_child_autofree(view)
			var cam: Camera3D = _camera(FAR + Vector3(0, 140.0, 0))
			view.set_camera(cam)
			var n_view: int = 0
			for i: int in 14:
				var a: float = TAU * float(i) / 14.0
				var e: SimEntity = w.spawn_enemy(["minion", "rogue", "warrior", "mage"][i % 4], FAR.x + cos(a) * 7.0, FAR.z + sin(a) * 7.0)
				e.y = 140.0  # a ridge camp: far above the old +-30 m box too
				e.prev_y = e.y
				if _in_view(cam.get_frustum(), Vector3(e.x, e.y + 1.0, e.z)):
					n_view += 1
			view.sync(w, 1.0, 0.016)
			assert_gt(n_view, 10, "camp in view")
			assert_eq(view.visible_count, n_view, "tier %d %s: every enemy in view drawn" % [tier, kind])
			_assert_boxes_hold(view, "tier %d %s" % [tier, kind])
	ArtDirector.gfx = prev


## A camp that wakes (members spawned this tick) is drawn in the same frame.
func test_woken_camp_drawn_at_once() -> void:
	var w: SimWorld = SimFixture.bare_world(32)
	SimFixture.golem(w, FAR.x, FAR.z)
	var view: EnemyView = EnemyView.create("vat")
	add_child_autofree(view)
	view.set_camera(_camera(FAR))
	view.sync(w, 1.0, 0.016)
	assert_eq(view.visible_count, 0)
	for i: int in 6:
		w.spawn_enemy("minion", FAR.x + float(i), FAR.z - 3.0)
	view.sync(w, 1.0, 0.016)
	assert_eq(view.visible_count, 6)


## Walk across the window's cells with a streaming queue that never runs (worst device): the window the shader
## shows always reaches SPLAT_SAFE m around the golem (the walk step on top), through forced completions.
func test_ground_window_covers_view_when_starved() -> void:
	var td: Dictionary = DataStore.load_json("world")["terrain"]
	var w: SplatWindow = SplatWindow.create(TilePack.open(str(td["splatTiles"])), TilePack.open(str(td["lowTiles"])))
	assert_not_null(w)
	var q: StreamQueue = StreamQueue.new(4000)
	w.update(-140.0, -140.0, -1)
	w.apply(ShaderMaterial.new())
	var step: float = 3.0
	var worst: float = INF
	var x: float = -140.0
	while x <= 140.0:
		var z: float = x * 0.8
		w.stream(x, z, q)
		if w.busy() and w.shown_margin(x, z) < WorldView.SPLAT_SAFE:
			w.finish_now()
		worst = minf(worst, w.shown_margin(x, z))
		x += step
	assert_gte(worst, WorldView.SPLAT_SAFE - step * 1.5, "shown ground window margin")
	assert_gt(w.forced, 0, "the starved queue forced completions")
	q.clear()


## The chunk worker: stale jobs (chunk left / resolution changed) dropped, mesh-only before cover, nearest first.
func test_chunk_jobs_nearest_ground_first() -> void:
	var wv: WorldView = WorldView.new()
	wv._focus_c = Vector2i(10, 10)
	wv._want = {Vector2i(10, 10): 32, Vector2i(12, 10): 16, Vector2i(9, 9): 32, Vector2i(10, 12): 16}
	wv._jobs = [Vector4i(30, 30, 16, 1), Vector4i(10, 12, 16, 1), Vector4i(12, 10, 16, 0), Vector4i(10, 10, 32, 1),
		Vector4i(9, 9, 16, 0), Vector4i(9, 9, 32, 0)]
	var order: Array[Vector4i] = []
	while true:
		var j: Vector4i = wv._take_job()
		if j.z == 0:
			break
		order.append(j)
	assert_eq(order, [Vector4i(9, 9, 32, 0), Vector4i(12, 10, 16, 0), Vector4i(10, 10, 32, 1), Vector4i(10, 12, 16, 1)] as Array[Vector4i])
	assert_eq(wv.jobs_dropped, 2, "far chunk + old resolution dropped")
	wv.free()


## The map draws every tile of a view of the whole explored world (bounded update steps).
func test_map_tiles_cover_view() -> void:
	var gen: WorldGen = WorldGen.new().build(func(n: String) -> Dictionary: return DataStore.load_json(n))
	var mt: MapTiles = MapTiles.create(gen.terrain, gen.half_size)
	var lvl: int = mt.level_for(0.0)
	var r: Rect2 = Rect2(-gen.half_size, -gen.half_size, gen.half_size * 2.0, gen.half_size * 2.0)
	var want: Array[Vector3i] = mt.visible(lvl, r)
	assert_gt(want.size(), 0)
	var guard: int = 0
	while guard < 400 and want.any(func(k: Vector3i) -> bool: return mt.texture(k) == null):
		mt.update(want, 1000000)
		guard += 1
	for k: Vector3i in want:
		assert_not_null(mt.texture(k), "tile %s drawn" % str(k))


## Freeing region art in chunks: a plant LOD pair whose LOD2 node is freed first must leave _lod_pairs at once
## (it crashed the release build on the tablet: _update_lod read the freed node).
func test_lod_pair_dropped_when_either_node_freed() -> void:
	var wv: WorldView = WorldView.new()
	add_child_autofree(wv)
	var near: MultiMeshInstance3D = MultiMeshInstance3D.new()
	var far: MultiMeshInstance3D = MultiMeshInstance3D.new()
	wv.add_child(near)
	wv.add_child(far)
	wv._lod_pairs = [[near, far, Vector2.ZERO]]
	wv._free_art([far])
	assert_eq(wv._lod_pairs.size(), 0, "pair dropped with its LOD2 node")
	wv._lod_pairs = [[near, far, Vector2.ZERO]]
	await get_tree().process_frame
	wv._lod_at = Vector2.INF
	wv._update_lod(Vector2(1.0, 1.0))  # a freed node in a pair is skipped, not read
	assert_false(is_instance_valid(far))
