class_name WorldView
extends Node3D
## Renders the static world from WorldGen (read only): streamed terrain chunks (built on a worker thread,
## uploaded with a per-frame budget), water, bridge, decor/village/nodes as MultiMesh blocks per kind
## (visibility range + frustum culling), environment (light, fog). Quality: Düşük / Orta / Yüksek.

const CHUNK: float = 16.0
const CHUNK_RES: int = 16
const BLOCK: float = 32.0
## TS render/Terrain.ts uDirt / uMud, render/Water.ts uShallow/uDeep mix.
const PATH_COLOR: Color = Color("#cdb88f")
const WET_COLOR: Color = Color("#a39a78")
const WATER_COLOR: Color = Color("#5fa9b0", 0.88)
## three.js (r155+) light intensity I gives albedo * I / PI; Godot energy 1 gives full albedo.
const THREE_TO_GODOT: float = 1.0 / PI
const UPLOADS_PER_FRAME: int = 2
## Görev 20i: stream-queue budget per loading-screen frame (load_step).
const LOAD_PUMP_USEC: int = 40000
## Görev 20i: chunk-building WorkerThreadPool tasks while the loading screen is up (next to the chunk worker).
const LOAD_TASKS: int = 3
## Görev 20h: ground the camera can show around the focus (m, > the loaded chunk ring); the splat window must cover it.
const SPLAT_SAFE: float = 64.0

## 0 low, 1 medium, 2 high
var quality: int = 1
var load_radius: int = 2
var decor_range: float = 80.0

var _gen: WorldGen
var _ground: Dictionary = {}
var _material: Material
var _village_groups: Array[Dictionary] = []
## Görev 07 plant distance LOD: [near MMI (quality LOD), far MMI (LOD2), block centre Vector2]; update_focus shows one
## of the two by the distance from the golem to the block (vegLodDist, view.json).
var _lod_pairs: Array = []
var _lod_at: Vector2 = Vector2.INF
## Görev 14 regional worlds (WorldGen.regions): decor and node art per resident region cell (own residency around the
## focus, same radius as the sim), freed when the cell unloads; node depletion by stable node id (sim events nid).
var _region_res: RegionResidency
var _region_art: Dictionary = {}
## Görev 17 (devam): frame-budgeted streaming (render/stream_queue.gd, data/port/render.json streamBudgetMs):
## region decor / node / village art, props (WorldProps.queue), chunk uploads and splat window layers go through it;
## region key -> version (a load / unload bumps it; stale queued work of an older version is skipped).
var stream_q: StreamQueue = StreamQueue.new()
var _region_ver: Dictionary = {}
var _ver_seq: int = 0
var _chunk_steps: int = 0
var _node_gone: Dictionary = {}
var _rnode_inst: Dictionary = {}
var village_stages: int = -2
var _ground_mat: Material
## Aşama 31.1 ground mist sheets (quality table "mist" > 0).
var _mist_on: bool = false
## Ground layer weights (Aşama 29; read by the chunk worker, set once).
var _layers: GroundLayers
## Ground cover (Aşama 29): density (view.json quality.*.clutter, 0 = off), materials [stones, cards], radius (m).
var _clutter_density: float = 0.0
var _clutter_mats: Array[ShaderMaterial] = []
var _clutter_r: float = 30.0
## Aşama 32.3b-2 ground cover on the production map (render/cover_world.gd + data/art/cover.json): null when the
## quality has none (Low = L0); its cover.json quality key and [card, stone] materials.
var _cover: CoverWorld = null
var _cover_q: String = ""
var _cover_mats: Array[ShaderMaterial] = []
## cover build stats (worker thread, under _mutex): builds, total / worst ms, tufts; debug builds print GOLEM_COVER_BUILD
var cover_stats: Array = [0, 0.0, 0.0, 0]
var _art_root: Node3D
var _npc_mm: Dictionary = {}
var _npc_xf: Array[Transform3D] = []
var _chunks: Dictionary = {}
var _last_ring := Vector3i(-1, -1, -1)
var _uploads: Array[Array] = []
var _pending: Array[Vector2i] = []
var _ready_q: Array[Array] = []
var _mutex: Mutex = Mutex.new()
var _sem: Semaphore = Semaphore.new()
var _thread: Thread
var _quit: bool = false
var _worker_terrain: Terrain
## Görev 20h: chunk jobs (x, z, res, full); full 0 = mesh without ground cover (a missing chunk: the ground first),
## 1 = with cover (follows a 0, LOD changes). The worker takes the nearest wanted job, mesh-only first, and drops
## jobs whose chunk / resolution is no longer wanted (_want, copied from _chunk_res under _mutex). Before: one FIFO
## of full builds (~110 ms each with cover on the tablet) fell behind a moving golem and the ground stayed missing.
var _jobs: Array[Vector4i] = []
var _want: Dictionary = {}
var _focus_c: Vector2i = Vector2i.ZERO
## Stats (tests, logs): stale jobs dropped by the worker.
var jobs_dropped: int = 0
## Aşama 32: baked ground (TerrainBake: splat, fields, relief normal) and the mesh resolution per chunk (cells per
## side; LOD by ring around the focus: near = 0.5 m, far = 1 m). _chunk_res holds the wanted resolution; a chunk
## keeps its old mesh until the rebuild arrives.
var _bake: TerrainBake
var _chunk_res: Dictionary = {}
## Görev 20i: chunks whose node carries its ground cover (mesh-only first uploads are not in it).
var _chunk_full: Dictionary = {}
## Görev 20i: loading-screen mode (load_step): every finished chunk uploads, the stream queue runs a big budget.
var _loading: bool = false
var _load_terrains: Array[Terrain] = []
var _load_tasks: PackedInt64Array = []
var _res_near: int = 32
var _res_far: int = 16
## Aşama 32 erosion rocks per chunk (quality "rocks": count multiplier) and their material (not thinned).
var _rock_amount: float = 1.0
var _rock_mat: ShaderMaterial
## Skirt depth under chunk borders (hides T-junction cracks between LODs).
const SKIRT: float = 0.35
var stats_draw_blocks: int = 0
## node index -> [MultiMesh, instance, Transform3D] (depleted nodes shrink away; sim events drive it).
var _node_inst: Dictionary = {}


func setup(gen: WorldGen, theme: Dictionary, p_quality: int) -> void:
	_gen = gen
	quality = p_quality
	stream_q = StreamQueue.new(StreamQueue.budget_from_data())
	ArtAssets.is_pbr("")  # static model list cached on the main thread (decor groups are prepared on workers)
	ArtAssets.warm_kinds()  # model paths cached on the main thread too (workers only read them)
	_ground = theme["ground"]
	load_radius = int(ArtDirector.quality_settings().get("loadRadius", 2))
	if _gen != null and _gen.space != null and _gen.space.chunk_size != CHUNK:
		push_error("world.json chunkSize %s != WorldView.CHUNK" % _gen.space.chunk_size)
	decor_range = float(ArtDirector.quality_settings().get("decorRange", [60.0, 80.0, 100.0][quality]))  # Görev 07: per quality (view.json)
	# Aşama 23.5: materials, light and environment come from the art theme (ArtDirector, created by main.gd).
	ArtDirector.ensure_materials()
	_material = ArtDirector.model_mat
	_ground_mat = ArtDirector.terrain_mat
	_mist_on = float(ArtDirector.quality_settings().get("mist", 0.0)) > 0.0 and not "nomist" in ArtDirector.diag
	GroundClutter._extra = bool(ArtDirector.quality_settings().get("clutterExtra", false))
	_layers = GroundLayers.new(gen)
	TerrainBake.force_window = "splatwin" in ArtDirector.diag
	# Görev 20h (D): a GPU without the array layers of the ground window draws the vertex-colour ground (GpuCaps warns once)
	GpuCaps.check()
	_bake = TerrainBake.load_for(gen.world_def) if not "nosplat" in ArtDirector.diag and GpuCaps.splat_window_ok else null
	# Aşama 32.3b-2 LB: Low colour map choice (view.json quality.*.lowMap; diag lb forces data/terrain/low_lb.bin, nolb low.bin)
	TerrainBake.low_map = str(ArtDirector.quality_settings().get("lowMap", ""))
	if "lb" in ArtDirector.diag:
		TerrainBake.low_map = "res://data/terrain/low_lb.bin"
	if "nolb" in ArtDirector.diag:
		TerrainBake.low_map = ""
	if _bake != null:
		var low_q: bool = bool(ArtDirector.quality_settings().get("terrainLow", false)) and not "nolow" in ArtDirector.diag
		# Görev 14: big worlds stream the ground textures (sliding window around the focus, update_focus)
		if _bake.windowed():
			_bake.make_window(low_q and TerrainBake.low_map != "")
		_bake.apply(_ground_mat as ShaderMaterial, low_q)
	GroundClutter.bake = _bake
	GroundClutter.prepare()
	_rock_amount = float(ArtDirector.quality_settings().get("rocks", 1.0))
	var qs: Dictionary = ArtDirector.quality_settings()
	_res_near = roundi(CHUNK / float(qs.get("meshNear", 0.5)))
	_res_far = roundi(CHUNK / float(qs.get("meshFar", 1.0)))
	if "meshcoarse" in ArtDirector.diag:  # A/B: near ring at the far resolution (geometry cost of the 0.5 m ring)
		_res_near = _res_far
	_setup_clutter()
	_worker_terrain = Terrain.new(gen.terrain.def)
	_build_water()
	_seed_node_state()
	_build_art()
	_thread = Thread.new()
	_thread.start(_worker)


## Style-dependent geometry (bridges, decor, village, nodes, NPCs) under one container: rebuilt when the world
## style changes (ArtDirector.theme_changed), since the theme picks the decor models (Aşama 23.6).
func _build_art() -> void:
	ArtAssets.warm_kinds()  # Görev 17 (devam): a theme change may bring new models (decor kinds resolve on workers)
	ArtAssets.warm_meshes()  # Görev 17 artığı: meshes / materials loaded here (loading screen), not in the first queue items
	_art_root = Node3D.new()
	_art_root.name = "art"
	add_child(_art_root)
	_node_inst.clear()
	_lod_pairs.clear()
	_release_regions()
	_build_bridges()
	_build_decor(_gen.layout.instances, "decor")
	if _gen.regions == null:
		_build_village()  # Görev 15: regional worlds build it when its region cell loads (_stream_regions)
	_build_nodes()
	_build_npcs()


## Village decor (Aşama 25): every village.json item as ruined and as clean, grouped by the repair stage it is
## repaired at (VillageSys.item_stages), so the stages show / hide whole groups without rebuilding anything:
## ruined group k is visible while fewer than k stages are done, clean group k from stage k on.
func _build_village() -> void:
	_village_groups.clear()
	var stage_of: PackedInt32Array = VillageSys.item_stages(Sim.world, Sim.data.village) if Sim.world != null else PackedInt32Array()
	for state: String in ["ruined", "clean"]:
		var list: Array[Layout.Inst] = _gen.village_looks[state]
		var by: Dictionary = {}
		for it: Layout.Inst in list:
			var k: int = stage_of[it.item] if it.item >= 0 and it.item < stage_of.size() else 1
			if not by.has(k):
				by[k] = [] as Array[Layout.Inst]
			(by[k] as Array[Layout.Inst]).append(it)
		for k: int in by:
			var made: Array[Node] = _build_decor(by[k], "village_%s_%d" % [state, k])
			_village_groups.append({"state": state, "stage": k, "nodes": made})
	var keep: int = maxi(village_stages, 0)
	village_stages = -2
	set_village_stages(keep)


## Görev 15: the village of the region cell `k` (regional worlds): built on load, freed on unload. Görev 17 (devam):
## built through stream_q (version ver of cell k), one MultiMesh group per item; each node takes the visibility of
## the current village_stages when it is built.
func _village_region(k: int, load: bool, ver: int = -1) -> void:
	var v: Dictionary = _gen.village_def
	if v.is_empty() or _gen.space.region_key_at(float(v["x"]), float(v["z"])) != k:
		return
	if not load:
		_free_art(_village_take(k))
		return
	_village_groups.clear()
	var stage_of: PackedInt32Array = VillageSys.item_stages(Sim.world, Sim.data.village) if Sim.world != null else PackedInt32Array()
	village_stages = maxi(village_stages, 0)
	for state: String in ["ruined", "clean"]:
		var list: Array[Layout.Inst] = _gen.village_looks[state]
		var by: Dictionary = {}
		for it: Layout.Inst in list:
			var st: int = stage_of[it.item] if it.item >= 0 and it.item < stage_of.size() else 1
			if not by.has(st):
				by[st] = [] as Array[Layout.Inst]
			(by[st] as Array[Layout.Inst]).append(it)
		for st2: int in by:
			var nodes: Array[Node] = []
			var g: Dictionary = {"state": state, "stage": st2, "nodes": nodes}
			_village_groups.append(g)
			_queue_decor(by[st2], "village_%s_%d" % [state, st2], k, ver, nodes, _village_vis.bind(g))


## Visibility of a village group node at the current village_stages (set_village_stages rule).
func _village_vis(n: Node, g: Dictionary) -> void:
	var on: bool = (village_stages < int(g["stage"])) if g["state"] == "ruined" else (village_stages >= int(g["stage"]))
	(n as MultiMeshInstance3D).visible = on


## The village nodes when the village lies in cell k (groups forgotten; the caller frees them).
func _village_take(k: int) -> Array:
	var v: Dictionary = _gen.village_def
	var out: Array = []
	if v.is_empty() or _gen.space.region_key_at(float(v["x"]), float(v["z"])) != k:
		return out
	for g: Dictionary in _village_groups:
		out.append_array(g["nodes"])
	_village_groups.clear()
	return out


## Stages done (0 = none, N = all): shows the matching groups.
func set_village_stages(done: int) -> void:
	if done == village_stages:
		return
	village_stages = done
	for g: Dictionary in _village_groups:
		var on: bool = (done < int(g["stage"])) if g["state"] == "ruined" else (done >= int(g["stage"]))
		for n: Node in g["nodes"]:
			(n as MultiMeshInstance3D).visible = on


func rebuild_art() -> void:
	if _art_root != null:
		_art_root.free()
	ArtAssets.clear_cache()
	stats_draw_blocks = 0
	_build_art()


func _exit_tree() -> void:
	stream_q.clear()
	if _thread != null:
		_mutex.lock()
		_quit = true
		_mutex.unlock()
		_sem.post()
		_thread.wait_to_finish()
	_wait_load_tasks()


## Görev 07: near plant blocks (closest block edge within vegLodDist of the golem) draw the quality LOD, the rest
## LOD2; re-evaluated after the golem moves 2 m.
func _update_lod(p: Vector2) -> void:
	if _lod_pairs.is_empty() or (_lod_at != Vector2.INF and p.distance_squared_to(_lod_at) < 4.0):
		return
	_lod_at = p
	var r: float = float(ArtDirector.quality_settings().get("vegLodDist", 0.0))
	for pair: Array in _lod_pairs:
		if not is_instance_valid(pair[0]) or not is_instance_valid(pair[1]):
			continue
		var c: Vector2 = pair[2]
		var dx: float = maxf(absf(p.x - c.x) - BLOCK * 0.5, 0.0)
		var dz: float = maxf(absf(p.y - c.y) - BLOCK * 0.5, 0.0)
		var close: MultiMeshInstance3D = pair[0]
		# Keep the current LOD across small camera reversals at a block boundary.
		var threshold: float = r + (2.0 if close.visible else 0.0)
		var near: bool = dx * dx + dz * dz < threshold * threshold
		if close.visible == near and (pair[1] as MultiMeshInstance3D).visible != near:
			continue
		close.visible = near
		(pair[1] as MultiMeshInstance3D).visible = not near


## Görev 20h (visual check, tests): ground render state around (x, z): ring chunks wanted / with a mesh node, the
## GPU ground window's margin around the point (m; -1 = no window), whether all streaming work is done.
func ground_state(x: float, z: float) -> Dictionary:
	var cx: int = floori(x / CHUNK)
	var cz: int = floori(z / CHUNK)
	var want: int = 0
	var built: int = 0
	for dz: int in range(-load_radius, load_radius + 1):
		for dx: int in range(-load_radius, load_radius + 1):
			var k: Vector2i = Vector2i(cx + dx, cz + dz)
			if absf(float(k.x) * CHUNK) > _gen.half_size + 24.0 or absf(float(k.y) * CHUNK) > _gen.half_size + 24.0:
				continue
			want += 1
			if _chunks.get(k) != null:
				built += 1
	var margin: float = -1.0
	var busy: bool = false
	if _bake != null and _bake.window != null:
		margin = _bake.window.shown_margin(x, z)
		busy = _bake.window.busy()
	_mutex.lock()
	var queued: int = _jobs.size() + _ready_q.size()
	_mutex.unlock()
	return {"want": want, "built": built, "splat_margin": margin, "settled": built == want and not busy and queued == 0 and stream_q.is_empty()}


## Keep the chunks around (x, z) built; call every frame.
func update_focus(x: float, z: float, build_now: bool = false) -> void:
	var cx: int = floori(x / CHUNK)
	var cz: int = floori(z / CHUNK)
	var tp: int = FrameProf.now()
	_gen.terrain.sample(x, z)
	RenderingServer.global_shader_parameter_set("focus_pos", Vector3(x, _gen.terrain.out_h, z))
	if _gen.regions != null:
		_stream_regions(x, z)
	tp = FrameProf.lap("w_regions", tp)
	_update_lod(Vector2(x, z))
	tp = FrameProf.lap("w_lod", tp)
	if _bake != null and _bake.window != null:
		var win: SplatWindow = _bake.window
		# Görev 17 (devam): the first fill and the loading screen upload at once, then budgeted through stream_q
		if build_now or _loading or win.uploads == 0:
			if win.update(x, z, -1):
				win.apply(_ground_mat as ShaderMaterial)
		else:
			win.stream(x, z, stream_q)
			# Görev 20h: the visible ground reaches ~SPLAT_SAFE m from the focus; a lagging stream completes at once
			if win.busy() and win.shown_margin(x, z) < SPLAT_SAFE:
				win.finish_now()
	tp = FrameProf.lap("w_splat", tp)
	# Ring membership and requested mesh resolution change only at chunk boundaries.
	var ring := Vector3i(cx, cz, load_radius)
	var moved: bool = ring != _last_ring or build_now
	if moved:
		_last_ring = ring
		for dz: int in range(-load_radius, load_radius + 1):
			for dx: int in range(-load_radius, load_radius + 1):
				var k: Vector2i = Vector2i(cx + dx, cz + dz)
				if absf(float(k.x) * CHUNK) > _gen.half_size + 24.0 or absf(float(k.y) * CHUNK) > _gen.half_size + 24.0:
					continue
				var res: int = _res_for(k, cx, cz)
				if not _chunks.has(k):
					_chunks[k] = null
					_chunk_res[k] = res
					if build_now:
						_chunks[k] = _make_chunk_node(k, _chunk_arrays(k, _gen.terrain, res))
						_chunk_full[k] = true
					else:
						_queue_chunk(k, res)
				elif int(_chunk_res[k]) != res:
					# LOD change: rebuild on the worker, the old mesh stays until the new one is uploaded
					_chunk_res[k] = res
					_queue_chunk(k, res, true)
		# One ring of slack before freeing terrain.
		for k: Vector2i in _chunks.keys():
			if absi(k.x - cx) > load_radius + 1 or absi(k.y - cz) > load_radius + 1:
				var n: Node3D = _chunks[k]
				if n != null:
					n.queue_free()
				_chunks.erase(k)
				_chunk_res.erase(k)
				_chunk_full.erase(k)
		# Görev 20h: the worker's view of the wanted chunks (stale jobs dropped, nearest first)
		_mutex.lock()
		_want = _chunk_res.duplicate()
		_focus_c = Vector2i(cx, cz)
		_mutex.unlock()
	var limit: float = _clutter_r + CHUNK * 0.71
	for k: Vector2i in _chunks:
		var cn: Node3D = _chunks[k]
		var cl: Node3D = cn.get_node_or_null("Clutter") as Node3D if cn != null else null
		if cl != null:
			var offset := Vector2((float(k.x) + 0.5) * CHUNK - x, (float(k.y) + 0.5) * CHUNK - z)
			cl.visible = offset.length_squared() < limit * limit
	# Upload finished chunks: at most UPLOADS_PER_FRAME waiting as urgent stream items (frame budget).
	_uploads.clear()
	_mutex.lock()
	while not _ready_q.is_empty() and (_loading or _uploads.size() + _chunk_steps < UPLOADS_PER_FRAME):
		_uploads.append(_ready_q.pop_front())
	_mutex.unlock()
	for item: Array in _uploads:
		_chunk_steps += 1
		stream_q.push(_upload_chunk.bind(item), true)
	FrameProf.lap("w_ring", tp)
	# Görev 17 (devam): main-thread streaming work, <= streamBudgetMs per frame; setup / loading screen: all of it
	if build_now:
		stream_q.drain()
	elif _loading:
		stream_q.pump(LOAD_PUMP_USEC)
	else:
		stream_q.pump()


## Görev 20i: loading-screen frame at focus (x, z) instead of update_focus(build_now): the chunks are queued (ground
## meshes first, nearest first) and built by the chunk worker plus LOAD_TASKS WorkerThreadPool tasks (each with its
## own Terrain: Terrain is not thread-safe), finished chunks all upload, the stream queue (region decor / props /
## village) runs LOAD_PUMP_USEC. The main thread only uploads, so the loading screen keeps drawing. Returns
## load_progress(inner_only); done at >= 0.999.
func load_step(x: float, z: float, inner_only: bool = false) -> float:
	_loading = true
	update_focus(x, z, false)
	_loading = false
	_mutex.lock()
	var pending: bool = not _jobs.is_empty()
	_mutex.unlock()
	if pending:
		for ti: int in LOAD_TASKS:
			if ti >= _load_terrains.size():
				_load_terrains.append(Terrain.new(_gen.terrain.def))
				_load_tasks.append(-1)
			var id: int = _load_tasks[ti]
			if id >= 0:
				if not WorkerThreadPool.is_task_completed(id):
					continue
				WorkerThreadPool.wait_for_task_completion(id)
			_load_tasks[ti] = WorkerThreadPool.add_task(_load_task.bind(ti), true, "chunk load")
	return load_progress(inner_only)


## Görev 20i (WorkerThreadPool): build queued chunk jobs with load terrain ti until none is left.
func _load_task(ti: int) -> void:
	var t: Terrain = _load_terrains[ti]
	while true:
		_mutex.lock()
		var job: Vector4i = _take_job() if not _jobs.is_empty() and not _quit else Vector4i.ZERO
		_mutex.unlock()
		if job.z <= 0:
			return
		var data: Array = _chunk_arrays(Vector2i(job.x, job.y), t, job.z, job.w == 1)
		_mutex.lock()
		_ready_q.append([Vector2i(job.x, job.y), data, job.z, job.w])
		_mutex.unlock()


func _wait_load_tasks() -> void:
	for id: int in _load_tasks:
		if id >= 0:
			WorkerThreadPool.wait_for_task_completion(id)
	_load_tasks.fill(-1)


## Görev 20i: share of the loading work done: every ring chunk has its ground mesh, the inner 3 x 3 its cover too
## (outer cover streams in after the loading screen) and the stream queue is empty. inner_only (pre-warm spots): the
## inner 3 x 3 meshes + stream queue only (the cover materials are drawn at the start).
func load_progress(inner_only: bool = false) -> float:
	var need: int = 0
	var have: int = 0
	for k: Vector2i in _chunks:
		var inner: bool = maxi(absi(k.x - _last_ring.x), absi(k.y - _last_ring.y)) <= 1
		# inner_only (pre-warm spots, Görev 20i): the view around the spot, the outer ring streams on
		if inner_only and not inner:
			continue
		need += 1
		if _chunks[k] != null:
			have += 1
		if _cover != null and inner and not inner_only:
			need += 1
			if _chunk_full.has(k):
				have += 1
	need += 1
	if stream_q.is_empty():
		have += 1
	return float(have) / float(maxi(1, need))


func load_ready() -> bool:
	return load_progress() >= 0.999


func _upload_chunk(item: Array) -> void:
	_chunk_steps -= 1
	var k: Vector2i = item[0]
	if _chunks.has(k) and int(_chunk_res.get(k, -1)) == int(item[2]):
		var old: Node3D = _chunks[k]
		if old != null:
			old.queue_free()
		_chunks[k] = _make_chunk_node(k, item[1])
		if item.size() <= 3 or int(item[3]) == 1 or _cover == null:
			_chunk_full[k] = true
		# Görev 20h: a mesh-only chunk (ground first) gets its ground cover from a second, lower-priority job
		if item.size() > 3 and int(item[3]) == 0 and _cover != null:
			_queue_chunk(k, int(item[2]), true)


## Görev 20h (worker thread, under _mutex): the next job = among the still-wanted ones (chunk wanted at that
## resolution) the mesh-only jobs first, then the nearest to the focus chunk; stale jobs are dropped. z = 0: none.
func _take_job() -> Vector4i:
	var best: int = -1
	var best_score: int = 0x7FFFFFFF
	var i: int = 0
	while i < _jobs.size():
		var j: Vector4i = _jobs[i]
		if int(_want.get(Vector2i(j.x, j.y), -1)) != j.z:
			_jobs.remove_at(i)
			jobs_dropped += 1
			if best > i:
				best -= 1
			continue
		var score: int = maxi(absi(j.x - _focus_c.x), absi(j.y - _focus_c.y)) + j.w * 1000
		if score < best_score:
			best_score = score
			best = i
		i += 1
	if best < 0:
		return Vector4i.ZERO
	var out: Vector4i = _jobs[best]
	_jobs.remove_at(best)
	return out


func _queue_chunk(k: Vector2i, res: int, full: bool = false) -> void:
	_mutex.lock()
	_jobs.append(Vector4i(k.x, k.y, res, 1 if full or _cover == null else 0))
	_want[k] = res
	_mutex.unlock()
	_sem.post()


## Mesh resolution of chunk k for a focus in chunk (cx, cz).
func _res_for(k: Vector2i, cx: int, cz: int) -> int:
	if _bake == null:
		return CHUNK_RES * 2 if _chunk_has_relief(k, _gen.terrain) else CHUNK_RES
	return _res_near if maxi(absi(k.x - cx), absi(k.y - cz)) <= 1 else _res_far


func _setup_clutter() -> void:
	var view: Dictionary = Data.json("art/view")
	var cfg: Dictionary = view["clutter"]
	_clutter_density = float(ArtDirector.quality_settings().get("clutter", 0.0))
	if "noclutter" in ArtDirector.diag:
		_clutter_density = 0.0
	_clutter_r = float(cfg["radius"])
	var tex: String = "res://assets/gen/pbr/tex/"
	var st: ShaderMaterial = ShaderMaterial.new()
	st.shader = load("res://render/shaders/clutter_stone.gdshader")
	st.set_shader_parameter("rock_alb", load(ArtDirector.LIB + "rock/albedo.webp"))
	var cd: ShaderMaterial = ShaderMaterial.new()
	cd.shader = load("res://render/shaders/clutter_card.gdshader")
	# the 32.3a cards (cover_atlas.png) only where the 32.3b-2 cover is off (GroundClutter then builds no cards)
	if str(ArtDirector.quality_settings().get("cover", "")) == "" or "nocover2" in ArtDirector.diag:
		cd.set_shader_parameter("atlas", load("res://assets/terrain/cover_atlas.png"))
	for m: ShaderMaterial in [st, cd]:
		# Aşama 32: per-quality cover fade (quality.*.clutterFade [near, far], default clutter.fadeNear / fadeFar)
		var cf: Array = ArtDirector.quality_settings().get("clutterFade", [cfg["fadeNear"], cfg["fadeFar"]])
		m.set_shader_parameter("fade_near", float(cf[0]))
		m.set_shader_parameter("fade_far", float(cf[1]))
	_clutter_mats = [st, cd]
	_setup_cover(view)
	_rock_mat = st.duplicate() as ShaderMaterial
	_rock_mat.set_shader_parameter("fade_near", 10000.0)
	_rock_mat.set_shader_parameter("fade_far", 10001.0)


## Aşama 32.3b-2: view.json quality.*.cover = cover.json quality key ("" = no cover); view.json cover {config, atlas,
## atlas_meta, stones, stones_meta}. GroundClutter keeps only the road stones (pilot) when this cover is on.
func _setup_cover(view: Dictionary) -> void:
	_cover = null
	_cover_mats = []
	GroundClutter.cards_off = false
	_cover_q = str(ArtDirector.quality_settings().get("cover", ""))
	if _cover_q == "" or "nocover2" in ArtDirector.diag or _bake == null:
		return
	var vc: Dictionary = view.get("cover", {})
	var cfg: Dictionary = CoverScatter.load_config(str(vc.get("config", "res://data/art/cover.json")))
	if not cfg.is_empty() and (cfg["quality"] as Dictionary).has(_cover_q):
		# Görev 09: graphics grass density + fade over the cover.json quality (a copy: the config is cached)
		cfg = cfg.duplicate(true)
		var cq: Dictionary = cfg["quality"][_cover_q]
		cq["density"] = float(cq["density"]) * float(ArtDirector.quality_settings().get("coverDensity", 1.0))
		var gf: Array = ArtDirector.quality_settings().get("clutterFade", cq["fade"])
		cq["fade"] = [float(gf[0]), float(gf[1])]
	if cfg.is_empty() or not (cfg["quality"] as Dictionary).has(_cover_q):
		push_error("cover: no config / quality " + _cover_q)
		return
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(str(vc.get("atlas_meta", "res://assets/terrain/cover_r1.json"))))
	var smeta: Variant = JSON.parse_string(FileAccess.get_file_as_string(str(vc.get("stones_meta", "res://assets/terrain/cover_stones.json"))))
	_cover = CoverWorld.new(_gen, _layers, _bake, cfg, meta if meta is Dictionary else {}, smeta if smeta is Dictionary else {})
	var errs: PackedStringArray = CoverScatter.check_cells(cfg, _cover.cells, _cover.stones)
	if not errs.is_empty():
		push_error("cover: " + str(errs))
		_cover = null
		return
	GroundClutter.cards_off = true
	var q: Dictionary = cfg["quality"][_cover_q]
	var card: ShaderMaterial = ShaderMaterial.new()
	card.shader = load("res://render/shaders/clutter_card.gdshader")
	var atl: Texture2D = load(str(vc.get("atlas", "res://assets/terrain/cover_r1.png")))
	card.set_shader_parameter("atlas", atl)
	if OS.is_debug_build():
		# device check of the VRAM format (ETC2 on Android): Image format of the imported texture + GPU memory of the RID
		var im: Image = atl.get_image() if atl != null else null
		print("GOLEM_COVER_ATLAS %s format=%s mips=%s size=%dx%d" % [atl.resource_path, Image.new().get_format_name() if im == null else str(im.get_format()), "?" if im == null else str(im.has_mipmaps()), atl.get_width(), atl.get_height()])
	var stone: ShaderMaterial = ShaderMaterial.new()
	stone.shader = load("res://render/shaders/cover_stone.gdshader")
	stone.set_shader_parameter("atlas", load(str(vc.get("stones", "res://assets/terrain/cover_stones.png"))))
	var fade: Array = q["fade"]
	for m: ShaderMaterial in [card, stone]:
		m.set_shader_parameter("fade_near", float(fade[0]))
		m.set_shader_parameter("fade_far", float(fade[1]))
	card.set_shader_parameter("wind_v2", true)
	card.set_shader_parameter("wind", 0.05 if bool(q["wind"]) else 0.0)
	card.set_shader_parameter("normal_bend", float(q.get("normal_bend", 0.35)))
	card.set_shader_parameter("backlight", float(q["backlight"]))
	card.set_shader_parameter("mip_alpha", float(q.get("mip_alpha", 0.0)))
	card.set_shader_parameter("tuft_fade", bool(q.get("tuft_fade", false)))
	_cover_mats = [card, stone]
	# the walkthrough "nocover" diagnostic collapses every cover material (same fade as clutterFade)
	_clutter_mats.append_array(_cover_mats)


func _worker() -> void:
	while true:
		_sem.wait()
		_mutex.lock()
		if _quit:
			_mutex.unlock()
			return
		var job: Vector4i = Vector4i.ZERO
		var has: bool = not _jobs.is_empty()
		if has:
			job = _take_job()
			has = job.z > 0
		_mutex.unlock()
		if not has:
			continue
		var k: Vector2i = Vector2i(job.x, job.y)
		var data: Array = _chunk_arrays(k, _worker_terrain, job.z, job.w == 1)
		_mutex.lock()
		_ready_q.append([k, data, job.z, job.w])
		_mutex.unlock()


## Terrain chunk mesh arrays (pure, thread-safe with its own Terrain instance).
func _chunk_arrays(k: Vector2i, terrain: Terrain, res: int, with_cover: bool = true) -> Array:
	if _bake != null:
		return _chunk_arrays_baked(k, terrain, res, with_cover)
	var n: int = res + 1
	var step: float = CHUNK / float(res)
	var verts: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()
	var norms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	uvs.resize(n * n)
	verts.resize(n * n)
	cols.resize(n * n)
	norms.resize(n * n)
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(n * n)
	var info: PackedFloat32Array = PackedFloat32Array()
	info.resize(n * n * 4)
	for j: int in n:
		for i: int in n:
			var x: float = float(k.x) * CHUNK + float(i) * step
			var z: float = float(k.y) * CHUNK + float(j) * step
			terrain.sample(x, z)
			var h: float = terrain.out_h - terrain.deck_dip(x, z)
			# Art theme masks (terrain.gdshader): r path, g wet, b / a large noise fields (grass / earth patches).
			verts[j * n + i] = Vector3(x, h, z)
			info[(j * n + i) * 4] = terrain.out_path
			info[(j * n + i) * 4 + 1] = terrain.out_wet
			# UV.x = road distance in half-widths (ruts / middle strip / soft edge in terrain.gdshader).
			# UV.y = cliff factor (rock mass: rock texture, mossy top).
			uvs[j * n + i] = Vector2(terrain.out_road_d, terrain.cliff_f(x, z) if not terrain.cliffs.is_empty() else 0.0)
			heights[j * n + i] = h
	for j: int in n:
		for i: int in n:
			var hl: float = heights[j * n + maxi(i - 1, 0)]
			var hr: float = heights[j * n + mini(i + 1, n - 1)]
			var hd: float = heights[maxi(j - 1, 0) * n + i]
			var hu: float = heights[mini(j + 1, n - 1) * n + i]
			norms[j * n + i] = Vector3(hl - hr, 2.0 * step, hd - hu).normalized()
	# Aşama 30: hollows / ridges on a coarse 4 m grid around the chunk (7 x 7 samples), Laplacian at the inner
	# nodes, bilinear per vertex (GroundLayers greenness).
	var cg: PackedFloat32Array = PackedFloat32Array()
	cg.resize(49)
	for gj: int in 7:
		for gi: int in 7:
			terrain.sample(float(k.x) * CHUNK + float(gi - 1) * 4.0, float(k.y) * CHUNK + float(gj - 1) * 4.0)
			cg[gj * 7 + gi] = terrain.out_h
	var lap: PackedFloat32Array = PackedFloat32Array()
	lap.resize(25)
	for lj: int in 5:
		for li: int in 5:
			var c0: int = (lj + 1) * 7 + li + 1
			lap[lj * 5 + li] = clampf(((cg[c0 - 1] + cg[c0 + 1] + cg[c0 - 7] + cg[c0 + 7]) * 0.25 - cg[c0]) * 1.2, -1.0, 1.0)
	# Aşama 30.5+31: biome ground layer weights (data/biomes.json, up to 12 slots) per vertex, render only:
	# COLOR = slots 0-3, CUSTOM0 = 4-7, CUSTOM1 = 8-11 (terrain.gdshader); lws keeps the floats for the clutter.
	var nl: int = _layers.layer_count()
	var uv2: PackedVector2Array = PackedVector2Array()
	uv2.resize(n * n)
	var mist: PackedFloat32Array = PackedFloat32Array()
	mist.resize(n * n)
	var lws: PackedFloat32Array = PackedFloat32Array()
	lws.resize(n * n * nl)
	var w8: PackedByteArray = PackedByteArray()
	w8.resize(n * n * 4)
	var w9: PackedByteArray = PackedByteArray()
	w9.resize(n * n * 4)
	for vi: int in n * n:
		var fx: float = clampf((verts[vi].x - float(k.x) * CHUNK) / 4.0, 0.0, 3.999)
		var fz: float = clampf((verts[vi].z - float(k.y) * CHUNK) / 4.0, 0.0, 3.999)
		var ix: int = int(fx)
		var iz: int = int(fz)
		var tx: float = fx - float(ix)
		var tz: float = fz - float(iz)
		var conc: float = lerpf(lerpf(lap[iz * 5 + ix], lap[iz * 5 + ix + 1], tx), lerpf(lap[(iz + 1) * 5 + ix], lap[(iz + 1) * 5 + ix + 1], tx), tz)
		# fields then weights (no shared state: the main thread and the chunk worker both build chunks)
		var fl: PackedFloat32Array = _layers.fields(verts[vi], norms[vi], info[vi * 4], info[vi * 4 + 1], uvs[vi].x, uvs[vi].y, conc)
		var lw: PackedFloat32Array = _layers.weights_from_fields(fl)
		for q: int in nl:
			lws[vi * nl + q] = lw[q]
		var c4: PackedFloat32Array = PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
		for q: int in mini(nl, 12):
			c4[q] = lw[q]
		cols[vi] = Color(c4[0], c4[1], c4[2], c4[3])
		for q: int in 4:
			w8[vi * 4 + q] = clampi(roundi(c4[4 + q] * 255.0), 0, 255)
			w9[vi * 4 + q] = clampi(roundi(c4[8 + q] * 255.0), 0, 255)
		# Aşama 30.5+31: contact AO at the foot of trees / rocks / walls (UV2.x, terrain.gdshader).
		uv2[vi] = Vector2(_layers.contact_at(verts[vi].x, verts[vi].z), fl[GroundLayers.F_DAMP])
		mist[vi] = clampf(conc * 2.4 + info[vi * 4 + 1] * 0.6 + (fl[GroundLayers.F_DAMP] - 0.55) * 0.9 - fl[GroundLayers.F_SETTLE] * 0.5 + fl[GroundLayers.F_FOREST] * 0.15, 0.0, 1.0)
	var idx: PackedInt32Array = PackedInt32Array()
	for j: int in res:
		for i: int in res:
			var a: int = j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var clutter: Array = [[], []]
	if _clutter_density > 0.0:
		clutter = GroundClutter.build(k, CHUNK, n, verts, norms, _layers, lws, uvs, _clutter_density)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_CUSTOM0] = w8
	arrays[Mesh.ARRAY_CUSTOM1] = w9
	arrays[Mesh.ARRAY_INDEX] = idx
	return [arrays, clutter, _mist_arrays(n, res, verts, mist) if _mist_on else []]


## Aşama 31.1 ground mist sheet for a chunk: every 2nd vertex (2 m), raised 0.4-0.9 m (more over deeper mist),
## triangles only where some corner is foggy (no overdraw on clear ground).
## Aşama 32 chunk on the baked ground: heights from the baked grid (Terrain), layer weights / fields / relief normal
## from the splat (shader), per vertex only road distance + cliff factor (UV), contact AO + moisture (UV2); skirts
## under the borders; ground cover on the 1 m sub-grid with the baked weights; mist from the baked fields.
func _chunk_arrays_baked(k: Vector2i, terrain: Terrain, res: int, with_cover: bool = true) -> Array:
	var n: int = res + 1
	var step: float = CHUNK / float(res)
	var x0: float = float(k.x) * CHUNK
	var z0: float = float(k.y) * CHUNK
	var nv: int = n * n + 4 * n
	var verts: PackedVector3Array = PackedVector3Array()
	var norms: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var uv2: PackedVector2Array = PackedVector2Array()
	# CUSTOM0 (RG float): road-aligned UV (along, across) in metres for the road surface layers
	var ruv: PackedFloat32Array = PackedFloat32Array()
	verts.resize(nv)
	norms.resize(nv)
	uvs.resize(nv)
	uv2.resize(nv)
	ruv.resize(nv * 2)
	var mist: PackedFloat32Array = PackedFloat32Array()
	mist.resize(n * n)
	var has_cliffs: bool = not terrain.cliffs.is_empty()
	for j: int in n:
		for i: int in n:
			var x: float = x0 + float(i) * step
			var z: float = z0 + float(j) * step
			var vi: int = j * n + i
			terrain.sample(x, z)
			verts[vi] = Vector3(x, terrain.out_h - terrain.deck_dip(x, z), z)
			uvs[vi] = Vector2(terrain.out_road_d, terrain.cliff_f(x, z) if has_cliffs else 0.0)
			ruv[vi * 2] = terrain.out_road_s
			ruv[vi * 2 + 1] = terrain.out_road_lat
			var fl: Color = _bake.rgba(3, x, z)
			uv2[vi] = Vector2(_layers.contact_at(x, z), fl.r)
			if _mist_on:
				var conc: float = clampf((_bake.rgba(4, x, z).b - 0.5) / 1.5 * 6.0, -1.0, 1.0)
				mist[vi] = clampf(conc * 2.4 + terrain.out_wet * 0.6 + (fl.r - 0.55) * 0.9 - _layers.settle_at(x, z) * 0.5 + _layers.forest_at(x, z) * 0.15, 0.0, 1.0)
	for j: int in n:
		for i: int in n:
			var hl: float = verts[j * n + maxi(i - 1, 0)].y
			var hr: float = verts[j * n + mini(i + 1, n - 1)].y
			var hd: float = verts[maxi(j - 1, 0) * n + i].y
			var hu: float = verts[mini(j + 1, n - 1) * n + i].y
			var sx: float = step * float(mini(i + 1, n - 1) - maxi(i - 1, 0))
			var sz: float = step * float(mini(j + 1, n - 1) - maxi(j - 1, 0))
			norms[j * n + i] = Vector3((hl - hr) / sx, 1.0, (hd - hu) / sz).normalized()
	var idx: PackedInt32Array = PackedInt32Array()
	for j: int in res:
		for i: int in res:
			var a: int = j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	# skirts: one dropped copy of each border row, quads hanging under the edge (both faces drawn: cull_disabled)
	var borders: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for q: int in n:
		borders[0].append(q)
		borders[1].append((n - 1) * n + q)
		borders[2].append(q * n)
		borders[3].append(q * n + n - 1)
	var base: int = n * n
	for e: int in 4:
		var row: PackedInt32Array = borders[e]
		for q: int in n:
			var src: int = row[q]
			verts[base + q] = verts[src] - Vector3(0.0, SKIRT, 0.0)
			norms[base + q] = norms[src]
			uvs[base + q] = uvs[src]
			uv2[base + q] = uv2[src]
			ruv[(base + q) * 2] = ruv[src * 2]
			ruv[(base + q) * 2 + 1] = ruv[src * 2 + 1]
		for q: int in n - 1:
			idx.append_array([row[q], row[q + 1], base + q, row[q + 1], base + q + 1, base + q])
		base += n
	var clutter: Array = [[], []]
	if _clutter_density > 0.0:
		# ground cover on the 1 m sub-grid (17 x 17) with the baked layer weights
		var sub: int = maxi(1, res / CHUNK_RES)
		var cn: int = CHUNK_RES + 1
		var nl: int = _layers.layer_count()
		var cv: PackedVector3Array = PackedVector3Array()
		var cnr: PackedVector3Array = PackedVector3Array()
		var cuv: PackedVector2Array = PackedVector2Array()
		var lws: PackedFloat32Array = PackedFloat32Array()
		cv.resize(cn * cn)
		cnr.resize(cn * cn)
		cuv.resize(cn * cn)
		lws.resize(cn * cn * nl)
		for j: int in cn:
			for i: int in cn:
				var src: int = (j * sub) * n + i * sub
				var ci: int = j * cn + i
				cv[ci] = verts[src]
				cnr[ci] = norms[src]
				cuv[ci] = uvs[src]
				var w: PackedFloat32Array = _bake.weights(verts[src].x, verts[src].z, nl)
				for q: int in nl:
					lws[ci * nl + q] = w[q]
		clutter = GroundClutter.build(k, CHUNK, cn, cv, cnr, _layers, lws, cuv, _clutter_density)
	var rocks: Array = GroundClutter.build_rocks(k, CHUNK, n, verts, norms, uvs, _rock_amount)
	var cover: Dictionary = {}
	if _cover != null and with_cover:
		var ct0: int = Time.get_ticks_usec()
		cover = _cover.build(k, CHUNK, terrain, _cover_q)
		var cms: float = float(Time.get_ticks_usec() - ct0) / 1000.0
		_mutex.lock()
		cover_stats[0] = int(cover_stats[0]) + 1
		cover_stats[1] = float(cover_stats[1]) + cms
		cover_stats[2] = maxf(float(cover_stats[2]), cms)
		cover_stats[3] = int(cover_stats[3]) + int(cover.get("tufts", 0))
		var nb: int = cover_stats[0]
		_mutex.unlock()
		if OS.is_debug_build() and nb % 25 == 0:
			print("GOLEM_COVER_BUILD builds=%d avg_ms=%.1f max_ms=%.1f tufts=%d" % [nb, float(cover_stats[1]) / float(nb), float(cover_stats[2]), int(cover_stats[3])])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_CUSTOM0] = ruv
	arrays[Mesh.ARRAY_INDEX] = idx
	var mverts: PackedVector3Array = verts.slice(0, n * n)
	return [arrays, clutter, _mist_arrays(n, res, mverts, mist) if _mist_on else [], rocks, cover]


static func _mist_arrays(n: int, res: int, verts: PackedVector3Array, mist: PackedFloat32Array) -> Array:
	var st: int = maxi(1, res / 8)
	var m: int = res / st + 1
	var pv: PackedVector3Array = PackedVector3Array()
	var pc: PackedColorArray = PackedColorArray()
	pv.resize(m * m)
	pc.resize(m * m)
	for j: int in m:
		for i: int in m:
			var vi: int = (j * st) * n + i * st
			var f: float = mist[vi]
			# Aşama 32.1: the sheet rides on the highest ground around the vertex and thins where the ground
			# rises / falls within the 2 m cell (a camp platform bank cut the sheet in a hard curved line)
			var hmin: float = verts[vi].y
			var hmax: float = hmin
			for dj: int in range(-st, st + 1):
				var jj: int = j * st + dj
				if jj < 0 or jj >= n:
					continue
				for di: int in range(-st, st + 1):
					var ii: int = i * st + di
					if ii < 0 or ii >= n:
						continue
					var hy: float = verts[jj * n + ii].y
					hmin = minf(hmin, hy)
					hmax = maxf(hmax, hy)
			f *= 1.0 - smoothstep(0.25, 0.9, hmax - hmin)
			pv[j * m + i] = Vector3(verts[vi].x, hmax + 0.3 + 0.4 * f, verts[vi].z)
			pc[j * m + i] = Color(1, 1, 1, f)
	var idx: PackedInt32Array = PackedInt32Array()
	for j: int in m - 1:
		for i: int in m - 1:
			var a: int = j * m + i
			if maxf(maxf(pc[a].a, pc[a + 1].a), maxf(pc[a + m].a, pc[a + m + 1].a)) < 0.06:
				continue
			idx.append_array([a, a + 1, a + m, a + 1, a + m + 1, a + m])
	if idx.is_empty():
		return []
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pv
	arr[Mesh.ARRAY_COLOR] = pc
	arr[Mesh.ARRAY_INDEX] = idx
	return arr


static func _chunk_has_relief(k: Vector2i, terrain: Terrain) -> bool:
	var x0: float = float(k.x) * CHUNK
	var z0: float = float(k.y) * CHUNK
	for c: Dictionary in terrain.cliffs:
		var bb: PackedFloat64Array = c["bounds"]
		if x0 + CHUNK >= bb[0] and x0 <= bb[2] and z0 + CHUNK >= bb[1] and z0 <= bb[3]:
			return true
	for f: PackedFloat64Array in terrain.falls:
		if f[3] + 8.0 >= x0 and f[3] - 8.0 <= x0 + CHUNK and f[4] + 8.0 >= z0 and f[4] - 8.0 <= z0 + CHUNK:
			return true
	return false


func _make_chunk_node(_k: Vector2i, data: Array) -> Node3D:
	var m: ArrayMesh = ArrayMesh.new()
	var fmt: int = (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	if (data[0] as Array)[Mesh.ARRAY_CUSTOM1] == null:
		fmt = Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT  # Aşama 32 baked chunk: road UV
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data[0], [], {}, fmt)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _ground_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# Aşama 29 ground cover: one child, up to two surfaces (stones, cards), no shadows.
	var cl: Array = data[1]
	# Aşama 32.3b-2: + the cover cards and stones (CoverWorld) in the same child: up to 4 surfaces
	var cv: Dictionary = data[4] if data.size() > 4 else {}
	var cvs: Array = [cv.get("cards", []), cv.get("stones", [])]
	if not (cl[0] as Array).is_empty() or not (cl[1] as Array).is_empty() or not (cvs[0] as Array).is_empty() or not (cvs[1] as Array).is_empty():
		var cm: ArrayMesh = ArrayMesh.new()
		for s: int in 2:
			if not (cl[s] as Array).is_empty():
				cm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cl[s])
				cm.surface_set_material(cm.get_surface_count() - 1, _clutter_mats[s])
		for s2: int in 2:
			if not (cvs[s2] as Array).is_empty():
				cm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, cvs[s2])
				cm.surface_set_material(cm.get_surface_count() - 1, _cover_mats[s2])
		var ci: MeshInstance3D = MeshInstance3D.new()
		ci.name = "Clutter"
		ci.mesh = cm
		ci.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(ci)
	if data.size() > 3 and not (data[3] as Array).is_empty():
		var rm: ArrayMesh = ArrayMesh.new()
		rm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data[3])
		var ri: MeshInstance3D = MeshInstance3D.new()
		ri.name = "Rocks"
		ri.mesh = rm
		ri.material_override = _rock_mat
		ri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(ri)
	if data.size() > 2 and not (data[2] as Array).is_empty():
		var fm: ArrayMesh = ArrayMesh.new()
		fm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data[2])
		var fi: MeshInstance3D = MeshInstance3D.new()
		fi.name = "Mist"
		fi.mesh = fm
		fi.material_override = ArtDirector.mist_mat
		fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(fi)
	return mi


func _build_water() -> void:
	var t: Terrain = _gen.terrain
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for river: Terrain.Polyline in t.rivers:
		for i: int in river.xs.size() - 1:
			var a: Vector3 = _river_pt(t, river, i, -1.0)
			var b: Vector3 = _river_pt(t, river, i, 1.0)
			var c: Vector3 = _river_pt(t, river, i + 1, -1.0)
			var d: Vector3 = _river_pt(t, river, i + 1, 1.0)
			# Aşama 30: UV.x across (-1 .. 1), UV.y along (m), UV2 = (flow 1, half width) for water.gdshader.
			var s0: float = river.s[i]
			var s1: float = river.s[i + 1]
			var hw: float = river.half_w * 1.08
			for q: Array in [[a, -1.0, s0], [c, -1.0, s1], [b, 1.0, s0], [b, 1.0, s0], [c, -1.0, s1], [d, 1.0, s1]]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(float(q[1]), float(q[2])))
				st.set_uv2(Vector2(1.0, hw))
				st.add_vertex(q[0])
	for p: Dictionary in t.def["ponds"]:
		var cx: float = p["x"]
		var cz: float = p["z"]
		var lvl: float = Terrain.pond_level(p) + 0.02
		var segs: int = 28
		for s: int in segs:
			var a0: float = float(s) / float(segs) * TAU
			var a1: float = float(s + 1) / float(segs) * TAU
			var r0: float = Terrain.pond_radius(p, a0) * 1.04
			var r1: float = Terrain.pond_radius(p, a1) * 1.04
			for q2: Array in [[Vector3(cx, lvl, cz), 0.0], [Vector3(cx + cos(a1) * r1, lvl, cz + sin(a1) * r1), 1.0], [Vector3(cx + cos(a0) * r0, lvl, cz + sin(a0) * r0), 1.0]]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(float(q2[1]), 0.0))
				st.set_uv2(Vector2(0.0, r0))
				st.add_vertex(q2[0])
	var mat: Material = ArtDirector.water_mat
	if mat == null:
		var sm: StandardMaterial3D = StandardMaterial3D.new()
		sm.albedo_color = WATER_COLOR
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.roughness = 0.6
		mat = sm
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _river_pt(t: Terrain, river: Terrain.Polyline, i: int, side: float) -> Vector3:
	var i0: int = maxi(i - 1, 0)
	var i1: int = mini(i + 1, river.xs.size() - 1)
	var dx: float = river.xs[i1] - river.xs[i0]
	var dz: float = river.zs[i1] - river.zs[i0]
	var l: float = maxf(0.0001, sqrt(dx * dx + dz * dz))
	var w: float = river.half_w * 1.08 * side
	var y: float = t.river_level(river, river.s[i]) - 0.04
	return Vector3(river.xs[i] - dz / l * w, y, river.zs[i] + dx / l * w)


const BridgeKit = preload("res://render/bridge_kit.gd")


func _build_bridges() -> void:
	if _gen.terrain.bridges.is_empty():
		return
	var lod := int(ArtDirector.quality_settings().get("bridgeLod", 1))
	if not ResourceLoader.exists(BridgeKit.DIR + "kit%d.glb" % lod):
		_build_bridges_procedural()
		return
	var kit := BridgeKit.new(lod)
	var mats := BridgeKit.materials(bool(ArtDirector.quality_settings().get("bridgeDetail", true)))
	var meshes := {}
	for b: Terrain.Bridge in _gen.terrain.bridges:
		var size := Vector2(b.half_len * 2.0, b.half_wid * 2.0)
		if not meshes.has(size):
			var mesh := kit.assemble(size.x, size.y)
			for s: int in mesh.get_surface_count():
				mesh.surface_set_material(s, mats[mesh.surface_get_name(s)])
			meshes[size] = mesh
		var mi := MeshInstance3D.new()
		mi.name = "bridge_%d" % _art_root.get_child_count()
		mi.mesh = meshes[size]
		mi.transform = Transform3D(Basis(Vector3.UP, atan2(b.dx, b.dz)), Vector3(b.x, b.deck_y, b.z))
		_art_root.add_child(mi)


func _build_bridges_procedural() -> void:
	var k: MeshKit = MeshKit.new()
	for b: Terrain.Bridge in _gen.terrain.bridges:
		var yaw: float = atan2(b.dx, b.dz)
		var basis: Basis = Basis(Vector3.UP, yaw)
		var o: Vector3 = Vector3(b.x, b.deck_y, b.z)
		var planks: int = int(b.half_len * 2.0 / 0.5)
		for i: int in planks:
			var along: float = -b.half_len + 0.25 + float(i) * 0.5
			k.box(Vector3(b.half_wid * 2.0, 0.08, 0.44), Transform3D(basis, o + basis * Vector3(0, -0.04, along)), DecorMeshes.WOOD.lightened(0.05 if i % 2 == 0 else 0.0))
		for side: float in [-1.0, 1.0]:
			k.box(Vector3(0.1, 0.1, b.half_len * 2.0), Transform3D(basis, o + basis * Vector3(side * (b.half_wid + 0.12), 0.55, 0)), DecorMeshes.WOOD)
			var posts: int = 5
			for p: int in posts:
				var along2: float = -b.half_len + float(p) * (b.half_len * 2.0 / float(posts - 1))
				k.box(Vector3(0.12, 0.65, 0.12), Transform3D(basis, o + basis * Vector3(side * (b.half_wid + 0.12), 0.25, along2)), DecorMeshes.WOOD.darkened(0.1))
	if k.is_empty():
		return
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = k.commit()
	mi.material_override = _material
	_art_root.add_child(mi)


## Instances -> one MultiMeshInstance3D per (block, kind).
func _build_decor(list: Array[Layout.Inst], tag: String) -> Array[Node]:
	var made: Array[Node] = []
	if "nodecor" in ArtDirector.diag:
		return made
	for g: Dictionary in _decor_prep(list, tag, float(ArtDirector.quality_settings().get("decorDensity", 1.0))):
		made.append_array(_decor_apply(g))
	return made


## Görev 17 (devam): CPU half of _build_decor (thread-safe: grouping + packed transform / colour buffers): one
## {key, kind, buf, n} per (block, kind) group, in the order _build_decor builds them.
static func _decor_prep(list: Array[Layout.Inst], tag: String, dens: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var groups: Dictionary = {}
	for it: Layout.Inst in list:
		var rk: String = ArtAssets.instance_kind(it)
		if rk == ArtAssets.HIDE:
			continue
		# Görev 09: graphics decor density thins the wild decor (not the village, not the big shadow casters), stable per place
		if dens < 1.0 and tag == "decor" and not ArtAssets.big_caster(rk) and _keep_hash(it.x, it.z) >= dens:
			continue
		var key: String = "%d,%d,%s" % [floori(it.x / BLOCK), floori(it.z / BLOCK), rk]
		if not groups.has(key):
			groups[key] = [] as Array[Layout.Inst]
		var arr: Array[Layout.Inst] = groups[key]
		arr.append(it)
	for key: String in groups:
		var arr: Array[Layout.Inst] = groups[key]
		var kind: String = key.get_slice(",", 2)
		var asset: bool = ArtAssets.is_asset(kind)
		# Görev 11: one packed buffer (3x4 transform rows + colour) for the group and its LOD2 twin; reading
		# mm.buffer back was empty without the CPU cache (headless: size error, LOD2 group left blank).
		var buf: PackedFloat32Array = PackedFloat32Array()
		buf.resize(arr.size() * 16)
		for i: int in arr.size():
			var it: Layout.Inst = arr[i]
			var t: Transform3D = inst_transform(it)
			var c: Color = Color(it.bright, it.bright, it.bright) if asset else inst_color(it)
			var j: int = i * 16
			buf[j] = t.basis.x.x
			buf[j + 1] = t.basis.y.x
			buf[j + 2] = t.basis.z.x
			buf[j + 3] = t.origin.x
			buf[j + 4] = t.basis.x.y
			buf[j + 5] = t.basis.y.y
			buf[j + 6] = t.basis.z.y
			buf[j + 7] = t.origin.y
			buf[j + 8] = t.basis.x.z
			buf[j + 9] = t.basis.y.z
			buf[j + 10] = t.basis.z.z
			buf[j + 11] = t.origin.z
			buf[j + 12] = c.r
			buf[j + 13] = c.g
			buf[j + 14] = c.b
			buf[j + 15] = c.a
		out.append({"key": key, "kind": kind, "buf": buf, "n": arr.size(), "nm": "%s_%s" % [tag, key.replace(",", "_").replace(":", "_").replace("|", "_")]})
	return out


## Görev 17 (devam): scene half of _build_decor (main thread): the MultiMesh (+ LOD2 twin) of one prepared group.
func _decor_apply(g: Dictionary) -> Array[Node]:
	var made: Array[Node] = []
	var key: String = g["key"]
	var kind: String = g["kind"]
	var buf: PackedFloat32Array = g["buf"]
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = ArtAssets.mesh(kind)
	mm.instance_count = int(g["n"])
	mm.buffer = buf
	var nm: String = g["nm"]
	# Görev 07: plants switch to LOD2 beyond vegLodDist (Medium / High; Low is LOD2 throughout)
	var lod_d: float = float(ArtDirector.quality_settings().get("vegLodDist", 0.0))
	if lod_d > 0.0 and lod_d < decor_range and ArtAssets.is_plant(kind) and not "nolod" in ArtDirector.diag:
		var far: MultiMesh = MultiMesh.new()
		far.transform_format = MultiMesh.TRANSFORM_3D
		far.use_colors = true
		ArtAssets.lod_override = 2
		far.mesh = ArtAssets.mesh(kind)
		ArtAssets.lod_override = -1
		far.instance_count = mm.instance_count
		far.buffer = buf
		var far_mmi: MultiMeshInstance3D = _decor_node(nm + "_lod2", far, kind)
		var near_mmi: MultiMeshInstance3D = _decor_node(nm, mm, kind)
		made.append(far_mmi)
		made.append(near_mmi)
		near_mmi.visible = false
		_lod_pairs.append([near_mmi, far_mmi, Vector2((float(key.get_slice(",", 0)) + 0.5) * BLOCK, (float(key.get_slice(",", 1)) + 0.5) * BLOCK)])
		_lod_at = Vector2.INF
	else:
		made.append(_decor_node(nm, mm, kind))
	return made


## One decor MultiMeshInstance3D, visible to decor_range (camera distance); Görev 07: only big decor casts a shadow
## (ArtAssets.big_caster).
func _decor_node(node_name: String, mm: MultiMesh, kind: String) -> MultiMeshInstance3D:
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.set_meta("nm", node_name)  # Görev 17 (devam): stable group name (a sibling queued for freeing makes add_child rename it)
	mmi.multimesh = mm
	mmi.material_override = ArtAssets.material(kind)
	mmi.set_meta("kind", kind)
	var shadow: bool = ArtDirector.shadows_on(quality) and (ArtAssets.big_caster(kind) or "allshadow" in ArtDirector.diag)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = decor_range
	mmi.visibility_range_end_margin = 6.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_art_root.add_child(mmi)
	stats_draw_blocks += 1
	return mmi


static func inst_transform(it: Layout.Inst) -> Transform3D:
	var b: Basis = Basis(Vector3.UP, it.rot_y) * Basis(Vector3.RIGHT, it.tilt_x) * Basis(Vector3.BACK, it.tilt_z)
	b = b.scaled(Vector3(it.scale, it.scale, it.scale))
	return Transform3D(b, Vector3(it.x, it.y, it.z))


static func inst_color(it: Layout.Inst) -> Color:
	var t: Color = DecorMeshes.tint_of(it.model)
	var br: float = it.bright
	return Color(t.r * br * (1.0 + it.warm * 0.5), t.g * br, t.b * br * (1.0 - it.warm * 0.6), 1.0)


func _build_nodes() -> void:
	var types: Dictionary = Data.json("nodes")["types"]
	var list: Array[Layout.Inst] = []
	for n: Dictionary in _gen.nodes:
		var td: Dictionary = types[n["type"]]
		var it: Layout.Inst = Layout.Inst.new()
		it.model = str(td["model"])
		it.x = n["x"]
		it.z = n["z"]
		it.y = _gen.terrain.height_at(it.x, it.z)
		it.rot_y = n["rot"]
		it.scale = td["scale"]
		it.bright = 1.0
		list.append(it)
	# Nodes: own MultiMeshes per kind with the node tint (rock / iron share a kind, tint differs per instance).
	var groups: Dictionary = {}
	for i: int in list.size():
		var kind: String = ArtAssets.node_kind(DecorMeshes.kind_of(list[i].model))
		if not groups.has(kind):
			groups[kind] = [] as Array[int]
		var arr: Array[int] = groups[kind]
		arr.append(i)
	for kind: String in groups:
		var ids: Array[int] = groups[kind]
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = ArtAssets.mesh(kind)
		mm.instance_count = ids.size()
		for j: int in ids.size():
			var it: Layout.Inst = list[ids[j]]
			mm.set_instance_transform(j, inst_transform(it))
			_node_inst[ids[j]] = [mm, j, inst_transform(it)]
			mm.set_instance_color(j, Color(str(types[_gen.nodes[ids[j]]["type"]]["tint"])))
		var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.name = "nodes_" + kind.replace(":", "_").replace("|", "_")
		mmi.multimesh = mm
		mmi.material_override = ArtAssets.material(kind)
		mmi.set_meta("kind", kind)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ArtDirector.shadows_on(quality) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = decor_range
		_art_root.add_child(mmi)
	for i: int in _gen.nodes.size():
		if _node_gone.has(str(_gen.nodes[i].get("id", ""))):
			set_node_ready(i, false)


## Görev 15: gathered nodes of a loaded slot (Save.apply ran before the views): whole-world nodes by index after
## _build_nodes, streamed ones by id (_node_gone). Read once at setup, before the sim worker ticks.
func _seed_node_state() -> void:
	_node_gone.clear()
	if Sim.world == null:
		return
	var w: SimWorld = Sim.world
	for i: int in w.nodes.size():
		if not w.nodes[i].is_empty() and w.node_regrow_at[i] > w.tick and w.nodes[i].has("id"):
			_node_gone[str(w.nodes[i]["id"])] = true
	for id: String in w.node_state:
		if int(w.node_state[id]) > w.tick:
			_node_gone[id] = true


## Görev 14: cells entering / leaving the focus neighbourhood build / free their decor and node art.
func _stream_regions(x: float, z: float) -> void:
	if _region_res == null:
		_region_res = RegionResidency.new(_gen.space)
	var d: Dictionary = _region_res.update(x, z)
	# Görev 17 (devam): bookkeeping (cell acquire / release, versions) now, scene work through stream_q: decor groups
	# prepared on the WorkerThreadPool then one MultiMesh group per item, the cell's nodes one item, the village one
	# item per group, freeing one item per cell. A cell that leaves and comes back bumps its version: the older
	# queued work is skipped, the freeing item frees only what the older version built (no double, no gap).
	for k: int in d["unload"]:
		_ver_seq += 1
		_region_ver[k] = _ver_seq
		var gone: Array = _region_art.get(k, [])
		_region_art.erase(k)
		gone.append_array(_village_take(k))
		for n: Dictionary in _gen.regions.acquire(k, "render").nodes:
			_rnode_inst.erase(n["id"])
		_gen.regions.release(k, "render")
		_free_art_queued(gone)
	for k: int in d["load"]:
		_ver_seq += 1
		var v: int = _ver_seq
		_region_ver[k] = v
		var c: RegionGen.Cell = _gen.regions.acquire(k, "render")
		var made: Array[Node] = []
		_region_art[k] = made
		_queue_decor(c.instances, "decor_r%d" % k, k, v, made, Callable())
		_queue_region_nodes(c, k, v, made)
		_village_region(k, true, v)


## Decor of `list` through stream_q (version v of region k): groups prepared on a worker, then one item per group;
## built nodes go into `sink` (and to on_node(node) when valid).
func _queue_decor(list: Array[Layout.Inst], tag: String, k: int, v: int, sink: Array, on_node: Callable) -> void:
	if "nodecor" in ArtDirector.diag or list.is_empty():
		return
	var dens: float = float(ArtDirector.quality_settings().get("decorDensity", 1.0))
	stream_q.run_async(_decor_prep.bind(list, tag, dens), _decor_ready.bind(k, v, sink, on_node))


func _decor_ready(groups: Array, k: int, v: int, sink: Array, on_node: Callable) -> void:
	if int(_region_ver.get(k, -1)) != v:
		return
	for g: Dictionary in groups:
		stream_q.push(_decor_step.bind(g, k, v, sink, on_node))


func _decor_step(g: Dictionary, k: int, v: int, sink: Array, on_node: Callable) -> void:
	if int(_region_ver.get(k, -1)) != v:
		return
	var nodes: Array[Node] = _decor_apply(g)
	sink.append_array(nodes)
	if on_node.is_valid():
		for n: Node in nodes:
			on_node.call(n)


## Node art of cell `c` through stream_q (version v of region k): heights sampled on the main thread (few nodes per
## cell, the shared Terrain is not thread-safe), packed transform/colour buffers on a worker, one MultiMesh per item.
func _queue_region_nodes(c: RegionGen.Cell, k: int, v: int, sink: Array) -> void:
	if c.nodes.is_empty():
		return
	var ys: PackedFloat32Array = PackedFloat32Array()
	ys.resize(c.nodes.size())
	for i: int in c.nodes.size():
		var n: Dictionary = c.nodes[i]
		ys[i] = _gen.terrain.height_at(float(n["x"]), float(n["z"]))
	var types: Dictionary = Data.json("nodes")["types"]
	stream_q.run_async(_nodes_prep.bind(c.nodes, ys, types), _nodes_ready.bind(c, k, v, sink))


## CPU half of the region node art (WorkerThreadPool, no scene tree / RenderingServer): one {kind, buf, n, ids, xfs} per
## render kind; buf = 16 floats per instance (3x4 transform rows + RGBA tint).
static func _nodes_prep(nodes: Array, ys: PackedFloat32Array, types: Dictionary) -> Array[Dictionary]:
	var groups: Dictionary = {}
	var order: Array[String] = []
	for i: int in nodes.size():
		var n: Dictionary = nodes[i]
		var td: Dictionary = types[n["type"]]
		var kind: String = ArtAssets.node_kind(DecorMeshes.kind_of(str(td["model"])))
		if not groups.has(kind):
			groups[kind] = []
			order.append(kind)
		(groups[kind] as Array).append([i, n, td])
	var out: Array[Dictionary] = []
	for kind: String in order:
		var arr: Array = groups[kind]
		var buf: PackedFloat32Array = PackedFloat32Array()
		buf.resize(arr.size() * 16)
		var ids: PackedStringArray = PackedStringArray()
		var xfs: Array[Transform3D] = []
		for j: int in arr.size():
			var e: Array = arr[j]
			var n: Dictionary = e[1]
			var td: Dictionary = e[2]
			var it: Layout.Inst = Layout.Inst.new()
			it.x = n["x"]
			it.z = n["z"]
			it.y = ys[int(e[0])]
			it.rot_y = n["rot"]
			it.scale = td["scale"]
			var xf: Transform3D = WorldView.inst_transform(it)
			var col: Color = Color(str(td["tint"]))
			var b: int = j * 16
			buf[b] = xf.basis.x.x
			buf[b + 1] = xf.basis.y.x
			buf[b + 2] = xf.basis.z.x
			buf[b + 3] = xf.origin.x
			buf[b + 4] = xf.basis.x.y
			buf[b + 5] = xf.basis.y.y
			buf[b + 6] = xf.basis.z.y
			buf[b + 7] = xf.origin.y
			buf[b + 8] = xf.basis.x.z
			buf[b + 9] = xf.basis.y.z
			buf[b + 10] = xf.basis.z.z
			buf[b + 11] = xf.origin.z
			buf[b + 12] = col.r
			buf[b + 13] = col.g
			buf[b + 14] = col.b
			buf[b + 15] = col.a
			ids.append(str(n["id"]))
			xfs.append(xf)
		out.append({"kind": kind, "buf": buf, "n": arr.size(), "ids": ids, "xfs": xfs})
	return out


func _nodes_ready(groups: Array, c: RegionGen.Cell, k: int, v: int, sink: Array) -> void:
	if int(_region_ver.get(k, -1)) != v:
		return
	for g: Dictionary in groups:
		stream_q.push(_nodes_step.bind(g, c, k, v, sink))


func _nodes_step(g: Dictionary, c: RegionGen.Cell, k: int, v: int, sink: Array) -> void:
	if int(_region_ver.get(k, -1)) != v:
		return
	var kind: String = g["kind"]
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = ArtAssets.mesh(kind)
	mm.instance_count = int(g["n"])
	mm.buffer = g["buf"]
	var ids: PackedStringArray = g["ids"]
	var xfs: Array = g["xfs"]
	for j: int in ids.size():
		_rnode_inst[ids[j]] = [mm, j, xfs[j]]
	for j: int in ids.size():
		if _node_gone.has(ids[j]):
			_set_rnode_ready(ids[j], false)
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = "nodes_r%d_%s" % [c.key, kind.replace(":", "_").replace("|", "_")]
	mmi.set_meta("nm", str(mmi.name))
	mmi.multimesh = mm
	mmi.material_override = ArtAssets.material(kind)
	mmi.set_meta("kind", kind)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ArtDirector.shadows_on(quality) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = decor_range
	_art_root.add_child(mmi)
	sink.append(mmi)


## Görev 17 artığı: a cell's art is freed FREE_CHUNK nodes per queue item (one item per cell took 10-16 ms).
const FREE_CHUNK: int = 12


func _free_art_queued(gone: Array) -> void:
	if gone.size() <= FREE_CHUNK:
		stream_q.push(_free_art.bind(gone))
		return
	for i: int in range(0, gone.size(), FREE_CHUNK):
		stream_q.push(_free_art.bind(gone.slice(i, i + FREE_CHUNK)))


func _free_art(gone: Array) -> void:
	var dead: Dictionary = {}
	for n: Variant in gone:
		dead[n] = true
	# Görev 20h: either node of a pair (near / LOD2) may sit in an earlier chunk than the other (FREE_CHUNK split): a
	# pair keeping a freed node crashed the release build in _update_lod (SIGSEGV on the tablet, High).
	_lod_pairs = _lod_pairs.filter(func(p: Array) -> bool: return not dead.has(p[0]) and not dead.has(p[1]))
	for n: Variant in gone:
		if is_instance_valid(n):
			(n as Node).queue_free()


func _release_regions() -> void:
	if _gen.regions != null:
		for k: int in _region_art:
			_gen.regions.release(k, "render")
	_region_art.clear()
	_village_groups.clear()
	_rnode_inst.clear()
	_region_ver.clear()  # queued work of the previous art root is stale
	_region_res = null


func _set_rnode_ready(id: String, ready: bool) -> void:
	if ready:
		_node_gone.erase(id)
	else:
		_node_gone[id] = true
	if not _rnode_inst.has(id):
		return
	var rec: Array = _rnode_inst[id]
	var xf: Transform3D = rec[2]
	if not ready:
		xf = Transform3D(xf.basis.scaled(Vector3(0.35, 0.2, 0.35)), xf.origin)
	(rec[0] as MultiMesh).set_instance_transform(int(rec[1]), xf)


## Sim events: a gathered node is depleted (drawn small and sunk), a regrown one is back.
func on_events(events: Array[Dictionary]) -> void:
	for ev: Dictionary in events:
		var t: String = ev["type"]
		if (t == "gather" and ev["what"] == "done") or t == "nodeRegrow":
			if ev.has("nid"):
				_set_rnode_ready(str(ev["nid"]), t == "nodeRegrow")
			else:
				set_node_ready(int(ev["node"]), t == "nodeRegrow")


func set_node_ready(i: int, ready: bool) -> void:
	if not _node_inst.has(i):
		return
	var rec: Array = _node_inst[i]
	var mm: MultiMesh = rec[0]
	var xf: Transform3D = rec[2]
	if not ready:
		xf = Transform3D(xf.basis.scaled(Vector3(0.35, 0.2, 0.35)), xf.origin)
	mm.set_instance_transform(int(rec[1]), xf)


## Villagers (generated model, VillagerView parts): one MultiMesh per part, idle clip animated in animate_npcs().
func _build_npcs() -> void:
	# Aşama 25: villagers and NPCs are drawn by VillageView (they follow the village state).
	_npc_mm.clear()
	_npc_xf.clear()


## Idle animation of the villagers (render time; 6 transforms per villager).
func animate_npcs(t: float) -> void:
	if _npc_mm.is_empty():
		return
	for i: int in _npc_xf.size():
		var look: int = i % VillagerView.LOOKS
		var body: MultiMesh = _npc_mm["%dbody" % look]
		var head: MultiMesh = _npc_mm["%dhead" % look]
		var arm: MultiMesh = _npc_mm["%darm" % look]
		var leg: MultiMesh = _npc_mm["%dleg" % look]
		var xf: Transform3D = _npc_xf[i]
		var ps: Array[Transform3D] = VillagerView.pose("idle", t, float(i) * 1.3, look)
		var k: int = i / VillagerView.LOOKS
		body.set_instance_transform(k, xf * ps[0])
		head.set_instance_transform(k, xf * ps[1])
		arm.set_instance_transform(k * 2, xf * ps[2])
		arm.set_instance_transform(k * 2 + 1, xf * ps[3])
		leg.set_instance_transform(k * 2, xf * ps[4])
		leg.set_instance_transform(k * 2 + 1, xf * ps[5])


func chunk_count() -> int:
	return _chunks.size()


## Görev 09: stable 0..1 value per decor place (decor density thinning keeps the same items on every rebuild).
static func _keep_hash(x: float, z: float) -> float:
	var h: int = absi(int(floor(x * 13.7)) * 73856093 ^ int(floor(z * 11.3)) * 19349663)
	return float(h % 1000) / 1000.0
