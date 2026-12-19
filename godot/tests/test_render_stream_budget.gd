extends GutTest
## Görev 17 (devam) frame-budgeted render streaming (render/stream_queue.gd): a pump lasts at most the budget plus
## one item, the queue empties at the end, the streamed end state (region decor / node art per resident cell, splat
## window layers) equals the unbudgeted path, and a cell leaving and coming back while its work is queued ends with
## no double and no gap (synthetic 4 x 4 km world, 128 m regions).

const TT := preload("res://tests/test_terrain_tiles.gd")
const HALF: float = 2000.0
const SYN: String = "user://t17_world_h.bin"
const SPLAT: String = "user://t17_splat.bin"
const LOW: String = "user://t17_low.bin"
const SPLAT_HALF: float = 640.0
## Slack on top of "budget + one item" (µs): the OS may preempt the main thread while the worker tasks run (seen ~1.7 ms
## on a 24-thread PC); the start rule (an item starts only below the budget) is checked with START_SLACK.
const SLACK: int = 4000
const START_SLACK: int = 500

static var _pack_done: bool = false
static var _splat_done: bool = false


func before_all() -> void:
	ArtDirector.ensure_materials()
	var art: ArtDirector = ArtDirector.new()
	art.apply()
	art.free()


func _terrain() -> Terrain:
	if not _pack_done:
		var tile: PackedByteArray = TT._syn_tile(0, 0)
		var n: int = int(HALF * 2.0 / 0.5) + 1
		assert_eq(TilePack.write(SYN, TilePack.KIND_F32, 1, n, 0.5, -HALF, 128.0, null, func(_cx: int, _cz: int) -> PackedByteArray: return tile), "")
		_pack_done = true
	return Terrain.new({"heightTiles": SYN, "bitmapHalf": HALF, "seed": 1})


## A regional WorldGen (own RegionGen: the "render" owner refcounts are per view).
func _gen() -> WorldGen:
	var g: WorldGen = WorldGen.new()
	g.space = WorldSpace.from_data({"id": "syn4k", "halfSize": HALF, "walkHalf": HALF - 10.0, "regionSize": 128.0}, {})
	g.terrain = _terrain()
	g.half_size = HALF
	g.walk_half = HALF - 10.0
	var theme: Dictionary = DataStore.load_json("themes")[DataStore.load_json("world")["theme"]]
	g.regions = RegionGen.create(77, g.space, g.terrain, theme, DataStore.load_json("nodes"), DataStore.load_json("colliders")["models"], HALF - 10.0)
	return g


## Region streaming part of a WorldView only (no chunks / bake / worker thread): decor + node art per cell.
func _view(budget_usec: int) -> WorldView:
	ArtAssets.warm_kinds()  # as WorldView.setup (decor kinds resolve on workers)
	var wv: WorldView = WorldView.new()
	wv._gen = _gen()
	wv.quality = 1
	wv.stream_q = StreamQueue.new(budget_usec)
	wv._art_root = Node3D.new()
	wv.add_child(wv._art_root)
	add_child_autofree(wv)
	return wv


## Live art per resident cell: sorted group lines (nodes queued for freeing do not count).
static func _sig(wv: WorldView) -> Dictionary:
	var out: Dictionary = {}
	for k: int in wv._region_art:
		var lines: PackedStringArray = PackedStringArray()
		for n: Variant in wv._region_art[k]:
			if is_instance_valid(n) and not (n as Node).is_queued_for_deletion():
				lines.append(_group_line(n as MultiMeshInstance3D))
		lines.sort()
		out[k] = lines
	return out


## One group: its built name (meta "nm": a node built in the frame its predecessor is queued for freeing gets an
## engine-made node name) and instance count.
static func _group_line(m: MultiMeshInstance3D) -> String:
	return "%s %d" % [m.get_meta("nm", m.name), m.multimesh.instance_count]


## Lines of `a` missing from `b` (multiset), for failure messages.
static func _missing(a: Dictionary, b: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for k: int in a:
		var rest: Array = Array(b.get(k, PackedStringArray()))
		for l: String in a[k]:
			var i: int = rest.find(l)
			if i < 0:
				out.append("%d %s" % [k, l])
			else:
				rest.remove_at(i)
	return out


## Live children of the art root (queued for freeing do not count) and their distinct group lines (a double shows
## as distinct < live).
static func _live(wv: WorldView) -> Array[int]:
	var live: int = 0
	var lines: Dictionary = {}
	for c: Node in wv._art_root.get_children():
		if not c.is_queued_for_deletion():
			live += 1
			lines[_group_line(c as MultiMeshInstance3D)] = true
	return [live, lines.size()]


func _pump_checked(q: StreamQueue) -> void:
	var before: int = q.max_item_usec
	q.pump()
	# an item starts only below the budget (the first one always), so a pump is <= budget + one item
	if q.last_start_usec > 0:
		assert_lt(q.last_start_usec, q.budget_usec + START_SLACK, "item started past the budget")
	assert_lte(q.last_usec, q.budget_usec + maxi(q.max_item_usec, before) + SLACK, "pump %d µs > budget %d + item %d" % [q.last_usec, q.budget_usec, q.max_item_usec])


func _pump_until_empty(q: StreamQueue, frames: int = 4000) -> void:
	var f: int = 0
	while not q.is_empty() and f < frames:
		_pump_checked(q)
		if q.is_empty():
			break
		OS.delay_usec(200)  # worker tasks finish between frames
		f += 1
	assert_true(q.is_empty(), "queue empties (%d pumps)" % f)


func test_pump_budget_order_and_async() -> void:
	var q: StreamQueue = StreamQueue.new(2000)
	var seen: Array[String] = []
	for i: int in 40:
		q.push(func() -> void:
			var t: int = Time.get_ticks_usec()
			while Time.get_ticks_usec() - t < 300 + (i % 4) * 150:
				pass
			seen.append("n%d" % i))
	q.push(func() -> void: seen.append("u0"), true)
	q.run_async(func() -> int: return 7, func(r: Variant) -> void: seen.append("a%d" % int(r)))
	var pumps: int = 0
	while not q.is_empty():
		q.pump()
		pumps += 1
		assert_lte(q.last_usec, q.budget_usec + q.max_item_usec + SLACK)
		OS.delay_usec(100)
	assert_eq(seen[0], "u0", "urgent item first")
	assert_eq(seen.size(), 42)
	assert_true(seen.has("a7"), "async result applied as an item")
	assert_gt(pumps, 3, "40 x ~0.5 ms items spread over several 2 ms frames")
	for i: int in 39:
		assert_lt(seen.find("n%d" % i), seen.find("n%d" % (i + 1)), "normal items in order")
	# budget 0: exactly one item per pump; drain() runs everything at once
	for i: int in 5:
		q.push(func() -> void: pass)
	assert_eq(q.pump(0), 1)
	q.drain()
	assert_true(q.is_empty())


func test_region_art_budgeted_equals_unbudgeted() -> void:
	var budget: int = StreamQueue.budget_from_data()
	assert_eq(budget, 4000, "render.json streamBudgetMs 4")
	var a: WorldView = _view(budget)
	var b: WorldView = _view(budget)
	# walk ~900 m east then north (several region crossings), a step per frame
	var path: Array[Vector2] = []
	var p: Vector2 = Vector2(-300.0, 40.0)
	for i: int in 160:
		p.x += 4.0
		path.append(p)
	for i: int in 80:
		p.y += 4.0
		path.append(p)
	for q2: Vector2 in path:
		a._stream_regions(q2.x, q2.y)
		a.stream_q.drain()
		b._stream_regions(q2.x, q2.y)
		_pump_checked(b.stream_q)
	_pump_until_empty(b.stream_q)
	var sa: Dictionary = _sig(a)
	var sb: Dictionary = _sig(b)
	if _sig(a) != sb:
		gut.p("T17 DIFF missing %s extra %s" % [_missing(_sig(a), sb), _missing(sb, _sig(a))])
	assert_eq(sb.keys().size(), sa.keys().size(), "same resident cells")
	var groups: int = 0
	for k: int in sa:
		assert_true(sb.has(k), "cell %d resident in the streamed view" % k)
		assert_eq(sb.get(k, PackedStringArray()), sa[k], "cell %d art == unbudgeted" % k)
		groups += (sa[k] as PackedStringArray).size()
	assert_gt(groups, 20, "decor / node groups in the resident cells")
	assert_eq(_live(b), _live(a), "live art nodes (no leftovers from unloaded cells)")
	assert_eq(_live(b)[0], _live(b)[1], "no doubles")
	assert_lte(b.stream_q.max_pump_usec, budget + b.stream_q.max_item_usec + SLACK)
	gut.p("T17 STREAM %d cells, %d groups, %d steps / %d pumps, worst pump %d µs, worst item %d µs" % [sa.size(), groups, b.stream_q.steps, b.stream_q.pumps, b.stream_q.max_pump_usec, b.stream_q.max_item_usec])


## Görev 17 artığı: with the decor / node / village meshes warmed at world setup (ArtAssets.warm_meshes, cold cache
## before), no queue item loads a model: every single item stays <= 4 ms.
func test_item_after_warm_at_most_4ms() -> void:
	ArtAssets.clear_cache()
	var t0: int = Time.get_ticks_usec()
	ArtAssets.warm_meshes()
	gut.p("T17 WARM meshes %.1f ms" % [(Time.get_ticks_usec() - t0) / 1000.0])
	var b: WorldView = _view(4000)
	var p: Vector2 = Vector2(-300.0, 40.0)
	for i: int in 120:
		p.x += 4.0
		b._stream_regions(p.x, p.y)
		b.stream_q.pump()
		OS.delay_usec(200)
	_pump_until_empty(b.stream_q)
	assert_gt(b.stream_q.steps, 20, "items ran")
	gut.p("T17 WARM worst item %d µs over %d items" % [b.stream_q.max_item_usec, b.stream_q.steps])
	assert_lte(b.stream_q.max_item_usec, 4000, "single item after warm-up <= 4 ms")


func test_region_exit_enter_race_no_double_no_gap() -> void:
	var ref: WorldView = _view(4000)
	var at: Vector2 = Vector2(100.0, 100.0)
	ref._stream_regions(at.x, at.y)
	ref.stream_q.drain()
	var b: WorldView = _view(4000)
	b._stream_regions(at.x, at.y)
	_pump_checked(b.stream_q)  # part of the cells' work applied, the rest queued / on workers
	# jump away (every cell unloads) and straight back (they reload) while the older work is still queued
	b._stream_regions(at.x + 1000.0, at.y)
	b._stream_regions(at.x, at.y)
	# and once more after a few frames: half-applied cells leave and come back
	for i: int in 3:
		_pump_checked(b.stream_q)
		OS.delay_usec(300)
	b._stream_regions(at.x + 1000.0, at.y)
	_pump_checked(b.stream_q)
	b._stream_regions(at.x, at.y)
	_pump_until_empty(b.stream_q)
	if _sig(b) != _sig(ref):
		gut.p("T17 RACE missing %s extra %s" % [_missing(_sig(ref), _sig(b)), _missing(_sig(b), _sig(ref))])
	assert_eq(_sig(b), _sig(ref), "every cell built once from its current version")
	assert_eq(_live(b), _live(ref), "no double, no gap, the far cells' art freed")
	assert_eq(b._region_art.size(), ref._region_art.size())


## Synthetic splat / Low packs (periodic tiles; per-plane distinct) over a 1.28 km grid.
func _packs() -> Array:
	if not _splat_done:
		var n: int = int(SPLAT_HALF * 2.0 / 0.5) + 1
		var t5: PackedByteArray = _tile(5, 0)
		var t1: PackedByteArray = _tile(1, 3)
		# every cell distinct (a stale slot shows): the first row of each plane carries the cell's salt
		var mark: Callable = func(cx: int, cz: int) -> PackedByteArray:
			var t: PackedByteArray = t5.duplicate()
			var salt: int = posmod(cx * 31 + cz * 7, 251) + 1
			for p: int in 5:
				for i: int in 257:
					t[(p * 257 * 257 + i) * 4 + 2] = (salt + p) & 255
			return t
		assert_eq(TilePack.write(SPLAT, TilePack.KIND_RGBA8, 5, n, 0.5, -SPLAT_HALF, 128.0, null, mark), "")
		assert_eq(TilePack.write(LOW, TilePack.KIND_RGBA8, 1, n, 0.5, -SPLAT_HALF, 128.0, null, func(_cx: int, _cz: int) -> PackedByteArray: return t1), "")
		_splat_done = true
	return [TilePack.open(SPLAT), TilePack.open(LOW)]


static func _tile(planes: int, salt: int) -> PackedByteArray:
	var b: PackedByteArray = PackedByteArray()
	b.resize(planes * 257 * 257 * 4)
	for p: int in planes:
		for j: int in 257:
			for i: int in 257:
				var k: int = ((p * 257 + j) * 257 + i) * 4
				b[k] = i % 256
				b[k + 1] = j % 256
				b[k + 2] = (p * 40 + 10 + salt * 13) & 255
				b[k + 3] = (i + j + salt) % 256
	return b


static func _same_layers(a: SplatWindow, b: SplatWindow) -> int:
	var bad: int = 0
	for i: int in a.cpu_layers.size():
		if a.cpu_layers[i].get_data() != b.cpu_layers[i].get_data():
			bad += 1
	return bad


func test_splat_window_streamed_equals_unbudgeted_with_reversal() -> void:
	var pa: Array = _packs()
	var pb: Array = _packs()
	var a: SplatWindow = SplatWindow.create(pa[0], pa[1], true)
	var b: SplatWindow = SplatWindow.create(pb[0], pb[1], true)
	var q: StreamQueue = StreamQueue.new(4000)
	var x: float = -SPLAT_HALF + 200.0
	var z: float = 60.0
	a.update(x, z, -1)
	b.update(x, z, -1)
	assert_eq(_same_layers(a, b), 0)
	var c0: Vector2i = b.center
	# move east one cell: the entering column overwrites the slots of the leaving column, layers spread over frames
	x += 128.0 + SplatWindow.HYST
	a.update(x, z, -1)
	b.stream(x, z, q)
	assert_true(b.busy(), "streamed recentre in flight")
	assert_eq(b.shown, c0, "shader stays on the previous centre until the window is complete")
	# one entering cell complete, the next one half written (budget 0: one item per pump)
	var up0: int = b.uploads
	var f: int = 0
	while b.uploads == up0 and f < 20000:
		q.pump(0)
		OS.delay_usec(50)
		f += 1
	assert_eq(b.uploads, up0 + 1, "one cell in")
	f = 0
	while q.pump(0) == 0 and f < 20000:  # the next cell's first two layers
		OS.delay_usec(50)
		f += 1
	assert_true(b.busy())
	# reverse before completion: the leaving column comes back, its partly overwritten slot must be re-uploaded
	x -= 128.0 + SplatWindow.HYST * 2.0
	a.update(x, z, -1)
	b.stream(x, z, q)
	_pump_until_empty(q)
	assert_false(b.busy())
	assert_eq(b.center, a.center)
	assert_eq(b.shown, b.center, "shader flipped to the complete window")
	assert_eq(b.slot_key, a.slot_key, "same cell per slot")
	assert_eq(_same_layers(a, b), 0, "streamed layers == unbudgeted layers after the reversal")
	# a longer streamed walk (diagonal too) ends identical
	for i: int in 60:
		x += 9.0
		z += 4.0
		a.update(x, z, -1)
		b.stream(x, z, q)
		_pump_checked(q)
	_pump_until_empty(q)
	assert_eq(b.slot_key, a.slot_key)
	assert_eq(_same_layers(a, b), 0, "streamed walk == unbudgeted walk")
	assert_eq(b.shown, b.center)


static var _kind_miss: int = 0


static func _kind_hammer(n: int) -> void:
	for i: int in n:
		if not ArtAssets.kind_for("bush", float(i % 97) * 1.7, float(i % 89) * 2.3).begins_with("asset:"):
			_kind_miss += 1


## Görev 20b: the stream workers resolve render kinds (kind_for / path) while the main thread flips the far-LOD
## override around mesh(); the override is main-thread-only, so a worker's kind never changes (before: a bush of a
## group randomly became the procedural kind, "live art nodes 4905 != 4904" in region_art_budgeted_equals_unbudgeted).
func test_worker_kind_ignores_main_thread_lod_override() -> void:
	ArtAssets.warm_kinds()
	_kind_miss = 0
	var ids: Array[int] = []
	for t: int in 4:
		ids.append(WorkerThreadPool.add_task(_kind_hammer.bind(20000), false, "kind hammer"))
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 400:
		ArtAssets.lod_override = 2
		ArtAssets.lod_override = -1
	for id: int in ids:
		WorkerThreadPool.wait_for_task_completion(id)
	ArtAssets.lod_override = -1
	assert_eq(_kind_miss, 0, "worker-side kind_for ignores lod_override")
