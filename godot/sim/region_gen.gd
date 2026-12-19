class_name RegionGen
extends RefCounted
## Görev 14: regional world content for big worlds: decor (trees, bushes, rocks, ground plants), gathering nodes and
## their static colliders, produced per region cell (WorldSpace streaming grid) on demand and dropped when no owner
## holds the cell. Pure and order-independent: every candidate comes from a world-anchored lattice square hashed with
## the world seed (no RNG stream), and belongs to the one cell that contains its jittered point. So a cell's content
## never depends on which cells were generated before it, there are no doubles at cell borders (one owner) and no
## gaps (the lattice covers the plane). Node clearings use the node lattice directly (recomputed, no neighbour cell
## needed). Densities come from the theme's decor list (count over its zone area at the 300 m reference map, scaled
## by decorKeep) and nodes.json placement (all groups over the reference map, their type mix, spacing): no new content.
## Ids: nodes "g<i>_<j>" (lattice square, stable forever); collider uids UID_BASE | cell key << 16 | local index.
## The 300 m map keeps WorldGen's whole-world layout (goldens); this generator serves worlds with
## world.json regionGen.mode "procedural".

const UID_BASE: int = 1 << 52
const REF_HALF: float = 150.0

class Cell:
	extends RefCounted
	var key: int = 0
	var instances: Array[Layout.Inst] = []
	## [{id, type, x, z, rot}] like NodePlacement.
	var nodes: Array[Dictionary] = []
	var circles: PackedFloat64Array = PackedFloat64Array()
	var cuids: PackedInt64Array = PackedInt64Array()
	var boxes: PackedFloat64Array = PackedFloat64Array()
	var buids: PackedInt64Array = PackedInt64Array()
	## Görev 20e: the cell's colliders plus its fixed colliders (RegionGen.statics), as StaticGrid.plan blocks
	## (built on the worker thread with the content: the sim tick only queues it).
	var plan: Dictionary = {}


var seed: int = 1
var space: WorldSpace
var terrain: Terrain
var defs: Dictionary = {}
var walk_half: float = 0.0
## Decor classes: {id, a (lattice m), shadow, margin, in_clear, scale: [min, max]}.
var classes: Array[Dictionary] = []
## Node placement: {a, p (accept), clearing, mix: [[type, cumulative share]], place (nodes.json group)}.
var node_rule: Dictionary = {}
var node_ctx: Dictionary = {}
## Extra decor-free circles [{x, z, r}] (camps, settlements of the world).
var clearings: Array = []

var _mutex: Mutex = Mutex.new()
## key -> Cell; key -> {owner: true}
var _cells: Dictionary = {}
var _owners: Dictionary = {}
## Görev 15: the world's fixed colliders (settlements, props, gates, bridge rails) bucketed by the region cell of
## each shape's centre: key -> [circles, cuids, boxes, buids] (uids = their index in the whole set, as in the
## whole-world grid). Loaded with the cell like the generated content.
var statics: Dictionary = {}
## Görev 17 (frontier): rects [x0, z0, x1, z1] kept free of generated decor and nodes (a stamped authored area).
var excludes: Array = []
## Görev 17: cells being generated on worker threads (prefetch): key -> WorkerThreadPool task id; keys a thread is
## waiting for. Each task builds the cell with its own Terrain instance (Terrain caches are per instance).
var _tasks: Dictionary = {}
var _waiting: Dictionary = {}
## Terrain instances for the tasks (made once, reused: a big world's Terrain takes ~0.5 s to set up).
var _terrains: Array[Terrain] = []
## Stats (tests): cells generated, released.
var made: int = 0
var released: int = 0
## Görev 20e: cells dropped on the sim thread; the last reference goes on a worker thread (freeing a cell's
## thousands of instances took milliseconds of the region change tick).
var _dead: Array = []
var _bury: Array[int] = []


## theme: themes.json entry (decor, decorKeep); nodes_json: nodes.json; collider_defs: colliders.json models.
static func create(p_seed: int, p_space: WorldSpace, p_terrain: Terrain, theme: Dictionary, nodes_json: Dictionary, collider_defs: Dictionary, p_walk_half: float, p_clearings: Array = []) -> RegionGen:
	var g: RegionGen = RegionGen.new()
	g.seed = p_seed
	g.space = p_space
	g.terrain = p_terrain
	g.defs = collider_defs
	g.walk_half = p_walk_half
	g.clearings = p_clearings
	var zones: Dictionary = Layout.zones_for(REF_HALF)
	var keep_def: Dictionary = theme.get("decorKeep", {})
	for d: Dictionary in theme.get("decor", []):
		var id: String = d["id"]
		if str(d["zone"]) in ["edge", "outside"]:
			continue  # map-border dressing (walls of trees at the walk edge), not open-country density
		var zr: Array = zones[d["zone"]]
		var area_scale: float = Layout.ring_area(zr) / Layout.ring_area(Layout.OLD_ZONES[d["zone"]])
		var n: float = maxf(1.0, float(I32.js_round(float(d["count"]) * area_scale)))
		var kd: Variant = keep_def.get("tree" if Layout.is_tree_id(id) else "ground")
		var keep: float = clampf(float(kd) if kd != null else 1.0, 0.0, 1.0)
		var dens: float = n * keep / Layout.ring_area(zr)
		if dens <= 0.0:
			continue
		g.classes.append({"id": id, "a": 1.0 / sqrt(dens), "shadow": float(d.get("shadow", 0.0)), "margin": Layout._road_margin(id),
			"in_clear": bool(d.get("inClearings", false)), "scale": d["scale"]})
	var pl: Dictionary = nodes_json.get("placement", {})
	if not pl.is_empty():
		# the 300 m map's average: every placement group (base + extra) over the reference map area, their mixes
		# weighted by count; spacing of the base group (lattice >= 2 x spacing, jitter in the middle half)
		var total: float = 0.0
		var shares: Dictionary = {}
		var types: Dictionary = nodes_json["types"]
		for grp: Dictionary in [pl] + Array(pl.get("extra", [])):
			var gm: Dictionary = grp.get("mix", pl["mix"])
			var gt: float = 0.0
			for t: String in gm:
				gt += maxf(0.0, float(gm[t]))
			for t: String in gm:
				if types.has(t) and float(gm[t]) > 0.0 and gt > 0.0:
					shares[t] = float(shares.get(t, 0.0)) + float(grp["count"]) * float(gm[t]) / gt
			total += float(grp["count"])
		var dens_n: float = total / (4.0 * REF_HALF * REF_HALF)
		var a: float = maxf(2.0 * float(pl["spacing"]), 1.0 / sqrt(dens_n))
		var mix: Array = []
		var tot: float = 0.0
		var names: Array = shares.keys()
		names.sort()
		for t: String in names:
			tot += float(shares[t])
			mix.append([t, tot])
		for m: Array in mix:
			m[1] = float(m[1]) / tot
		g.node_rule = {"a": a, "p": minf(1.0, dens_n * a * a), "clearing": float(nodes_json.get("clearing", 0.0)), "mix": mix, "place": pl}
		g.node_ctx = {"terrain": p_terrain, "villages": [], "camps": [], "campClearing": 0.0, "avoid": []}
	return g


## 32-bit integer hash of (seed, a, b, c) -> [0, 1).
func _u(a: int, b: int, c: int, salt: int) -> float:
	var h: int = (seed * 0x27d4eb2d + salt * 0x165667b1) & 0xFFFFFFFF
	for v: int in [a, b, c]:
		h = (h ^ (v & 0xFFFFFFFF)) & 0xFFFFFFFF
		h = (h * 0x85ebca6b) & 0xFFFFFFFF
		h = h ^ (h >> 13)
		h = (h * 0xc2b2ae35) & 0xFFFFFFFF
		h = h ^ (h >> 16)
	return float(h) / 4294967296.0


func set_statics(col: Colliders) -> void:
	statics.clear()
	for i: int in col.circles.size() / 3:
		var b: Array = _static_bucket(space.region_key_at(col.circles[i * 3], col.circles[i * 3 + 1]))
		(b[0] as PackedFloat64Array).append_array(col.circles.slice(i * 3, i * 3 + 3))
		(b[1] as PackedInt64Array).append(i)
	for i: int in col.boxes.size() / 6:
		var b: Array = _static_bucket(space.region_key_at(col.boxes[i * 6], col.boxes[i * 6 + 1]))
		(b[2] as PackedFloat64Array).append_array(col.boxes.slice(i * 6, i * 6 + 6))
		(b[3] as PackedInt64Array).append(i)


func _static_bucket(k: int) -> Array:
	if not statics.has(k):
		statics[k] = [PackedFloat64Array(), PackedInt64Array(), PackedFloat64Array(), PackedInt64Array()]
	return statics[k]


## Görev 17: start generating these cells on worker threads (the cells the golem will need next); cached cells
## nobody holds and that are not in `keys` are dropped. Content is the same as a synchronous build (pure).
func prefetch(keys: PackedInt64Array) -> void:
	_mutex.lock()
	var want: Dictionary = {}
	for k: int in keys:
		want[k] = true
	for k: int in _cells.keys():
		if not want.has(k) and not _owners.has(k):
			_dead.append(_cells[k])
			_cells.erase(k)
			released += 1
	var start: Array[int] = []
	for k: int in keys:
		if not _cells.has(k) and not _tasks.has(k):
			start.append(k)
	for k: int in start:
		_tasks[k] = WorkerThreadPool.add_task(_task.bind(k), true, "region cell")
	var dead: Array = _dead
	_dead = []
	_mutex.unlock()
	if not dead.is_empty():
		_bury.append(WorkerThreadPool.add_task(_free_cells.bind(dead), false, "region free"))
	_reap()


## Görev 20e: a dropped generator waits for its worker tasks (no task outlives the world it reads).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for id: int in _bury:
			WorkerThreadPool.wait_for_task_completion(id)
		_bury.clear()
		for k: int in _tasks:
			if not _waiting.has(k):
				WorkerThreadPool.wait_for_task_completion(int(_tasks[k]))
		_tasks.clear()


static func _free_cells(dead: Array) -> void:
	dead.clear()


## Görev 20e: read the height / cliff tiles of `keys` (the next ring) on a worker thread, so the sim's
## terrain.warm on entering a cell finds them cached. Cache only: values are the same read now or later.
func prefetch_tiles(keys: PackedInt64Array) -> void:
	terrain.keep_tiles("ring", keys)
	# static task, its state bound by reference: safe if the world is dropped while it runs
	_bury.append(WorkerThreadPool.add_task(RegionGen._warm_task.bind(_mutex, _terrains, terrain.def, keys), false, "region tiles"))


static func _warm_task(m: Mutex, pool: Array[Terrain], def: Dictionary, keys: PackedInt64Array) -> void:
	m.lock()
	var tg: Terrain = pool.pop_back() if not pool.is_empty() else null
	m.unlock()
	if tg == null:
		tg = Terrain.new(def)
	tg.warm(keys)
	m.lock()
	pool.append(tg)
	m.unlock()


func _task(key: int) -> void:
	var tg: Terrain = take_terrain()
	var c: Cell = _generate_planned(key, tg)
	give_terrain(tg)
	_mutex.lock()
	if not _cells.has(key):
		_cells[key] = c
		made += 1
	_mutex.unlock()


## A cell's content with its collider plan (cell colliders + the fixed colliders bucketed there). Pure.
func _generate_planned(key: int, tg: Terrain) -> Cell:
	var c: Cell = _generate(key, tg)
	var st: Array = statics.get(key, [])
	if st.is_empty():
		c.plan = StaticGrid.plan(c.circles, c.cuids, c.boxes, c.buids)
	else:
		var cs: PackedFloat64Array = c.circles.duplicate()
		var cu: PackedInt64Array = c.cuids.duplicate()
		var bs: PackedFloat64Array = c.boxes.duplicate()
		var bu: PackedInt64Array = c.buids.duplicate()
		cs.append_array(st[0])
		cu.append_array(st[1])
		bs.append_array(st[2])
		bu.append_array(st[3])
		c.plan = StaticGrid.plan(cs, cu, bs, bu)
	return c


## Görev 20e: a Terrain instance for a worker thread (pooled; Terrain caches are per instance).
func take_terrain() -> Terrain:
	_mutex.lock()
	var tg: Terrain = _terrains.pop_back() if not _terrains.is_empty() else null
	_mutex.unlock()
	return tg if tg != null else Terrain.new(terrain.def)


func give_terrain(tg: Terrain) -> void:
	_mutex.lock()
	_terrains.append(tg)
	_mutex.unlock()


## Görev 20e (worker threads): a collider grid of the world's colliders around the rect [x0, x1] x [z0, z1]: every
## plan block (32 m) of every region cell that comes within WINDOW_PAD of it, cached cell or generated here (then
## cached for the sim). Pure: the same rect gives the same grid whatever is resident or cached.
const WINDOW_PAD: float = 24.0


func window_grid(x0: float, z0: float, x1: float, z1: float, tg: Terrain) -> StaticGrid:
	var grid: StaticGrid = StaticGrid.new(Colliders.new())
	var lo: int = space.cell_min()
	var hi: int = space.cell_max()
	var reach: float = WINDOW_PAD + StaticGrid.BLOCK * 0.5
	for cz: int in range(maxi(lo, space.region_cell(z0 - WINDOW_PAD)), mini(hi, space.region_cell(z1 + WINDOW_PAD)) + 1):
		for cx: int in range(maxi(lo, space.region_cell(x0 - WINDOW_PAD)), mini(hi, space.region_cell(x1 + WINDOW_PAD)) + 1):
			var key: int = WorldSpace.cell_key(cx, cz)
			_mutex.lock()
			var c: Cell = _cells.get(key)
			_mutex.unlock()
			if c == null:
				c = _generate_planned(key, tg)
				_mutex.lock()
				if not _cells.has(key):
					_cells[key] = c
					made += 1
				_mutex.unlock()
			var p: Dictionary = c.plan
			var bx: PackedFloat64Array = p["bx"]
			var bz: PackedFloat64Array = p["bz"]
			var blocks: Array = p["blocks"]
			for b: int in blocks.size():
				if bx[b] + reach < x0 or bx[b] - reach > x1 or bz[b] + reach < z0 or bz[b] - reach > z1:
					continue
				var blk: Array = blocks[b]
				grid.add_set(blk[0], blk[1], blk[2], blk[3])
	return grid


## Free the finished tasks nobody waits for.
func _reap() -> void:
	_mutex.lock()
	var fin: Array[int] = []
	for k: int in _tasks:
		if not _waiting.has(k) and WorkerThreadPool.is_task_completed(int(_tasks[k])):
			fin.append(k)
	var ids: Array[int] = []
	for k: int in fin:
		ids.append(int(_tasks[k]))
		_tasks.erase(k)
	_mutex.unlock()
	for id: int in ids:
		WorkerThreadPool.wait_for_task_completion(id)
	var i: int = 0
	while i < _bury.size():
		if WorkerThreadPool.is_task_completed(_bury[i]):
			WorkerThreadPool.wait_for_task_completion(_bury[i])
			_bury.remove_at(i)
		else:
			i += 1


## Content of a region cell for `owner` (generated on first use, on a worker thread; the same object for every
## owner). Blocks until the cell exists (normally it was prefetched long before).
func acquire(key: int, owner: String) -> Cell:
	while true:
		_mutex.lock()
		var have: Cell = _cells.get(key)
		if have != null:
			_mutex.unlock()
			break
		if _waiting.has(key):
			_mutex.unlock()
			OS.delay_usec(200)
			continue
		if not _tasks.has(key):
			_tasks[key] = WorkerThreadPool.add_task(_task.bind(key), true, "region cell")
		var tid: int = _tasks[key]
		_waiting[key] = true
		_mutex.unlock()
		WorkerThreadPool.wait_for_task_completion(tid)
		_mutex.lock()
		_tasks.erase(key)
		_waiting.erase(key)
		_mutex.unlock()
	_mutex.lock()
	var c: Cell = _cells[key]
	if not _owners.has(key):
		_owners[key] = {}
	(_owners[key] as Dictionary)[owner] = true
	_mutex.unlock()
	return c


## `owner` no longer needs the cell; its content is freed when nobody holds it (regenerated identically later).
func release(key: int, owner: String) -> void:
	_mutex.lock()
	var o: Dictionary = _owners.get(key, {})
	o.erase(owner)
	if o.is_empty():
		_owners.erase(key)
		if _cells.has(key):
			_dead.append(_cells[key])
			_cells.erase(key)
			released += 1
	_mutex.unlock()


func cached_count() -> int:
	_mutex.lock()
	var n: int = _cells.size()
	_mutex.unlock()
	return n


## Node of lattice square (i, j): {} or {id, type, x, z, rot}. Pure (clearing checks of any cell use it). t: the
## calling thread's Terrain (default: the one given at create).
func node_at(i: int, j: int, t: Terrain = null) -> Dictionary:
	if node_rule.is_empty():
		return {}
	var a: float = node_rule["a"]
	if _u(i, j, 0, 7001) >= float(node_rule["p"]):
		return {}
	var x: float = NodePlacement.r2((float(i) + 0.25 + 0.5 * _u(i, j, 1, 7001)) * a)
	var z: float = NodePlacement.r2((float(j) + 0.25 + 0.5 * _u(i, j, 2, 7001)) * a)
	if absf(x) > walk_half - 4.0 or absf(z) > walk_half - 4.0:
		return {}
	var ctx: Dictionary = node_ctx
	if t != null and t != terrain:
		ctx = node_ctx.duplicate()
		ctx["terrain"] = t
	if NodePlacement.site_problem(x, z, node_rule["place"], ctx) != "" or _in_clearing(x, z):
		return {}
	var r: float = _u(i, j, 3, 7001)
	var type: String = ""
	for m: Array in node_rule["mix"]:
		type = m[0]
		if r < float(m[1]):
			break
	return {"id": "g%d_%d" % [i, j], "type": type, "x": x, "z": z, "rot": NodePlacement.r2(_u(i, j, 4, 7001) * PI * 2.0)}


func _in_clearing(x: float, z: float) -> bool:
	for e: Array in excludes:
		if x >= float(e[0]) and x <= float(e[2]) and z >= float(e[1]) and z <= float(e[3]):
			return true
	for c: Dictionary in clearings:
		if Layout._hyp(x - float(c["x"]), z - float(c["z"])) <= float(c["r"]):
			return true
	return false


func _in_excluded(x: float, z: float) -> bool:
	for e: Array in excludes:
		if x >= float(e[0]) and x <= float(e[2]) and z >= float(e[1]) and z <= float(e[3]):
			return true
	return false


func _near_node(x: float, z: float, t: Terrain = null, memo: Dictionary = {}) -> bool:
	if node_rule.is_empty():
		return false
	var a: float = node_rule["a"]
	var r: float = node_rule["clearing"]
	for i: int in range(floori((x - r) / a), floori((x + r) / a) + 1):
		for j: int in range(floori((z - r) / a), floori((z + r) / a) + 1):
			var mk: Vector2i = Vector2i(i, j)
			var n: Dictionary
			if memo.has(mk):
				n = memo[mk]
			else:
				n = node_at(i, j, t)
				memo[mk] = n
			if not n.is_empty() and Layout._hyp(x - float(n["x"]), z - float(n["z"])) <= r:
				return true
	return false


func _generate(key: int, tg: Terrain) -> Cell:
	var memo: Dictionary = {}  # node lattice squares already evaluated for this cell
	var c: Cell = Cell.new()
	c.key = key
	var x0: float = float(WorldSpace.key_x(key)) * space.region_size
	var z0: float = float(WorldSpace.key_z(key)) * space.region_size
	var x1: float = x0 + space.region_size
	var z1: float = z0 + space.region_size
	var lim: float = space.half_size - 1.0
	# Nodes first (lattice order: rows then columns), then decor per class in theme order.
	if not node_rule.is_empty():
		var a: float = node_rule["a"]
		for j: int in range(floori(z0 / a), floori(z1 / a) + 1):
			for i: int in range(floori(x0 / a), floori(x1 / a) + 1):
				var n: Dictionary = node_at(i, j, tg)
				if not n.is_empty() and float(n["x"]) >= x0 and float(n["x"]) < x1 and float(n["z"]) >= z0 and float(n["z"]) < z1:
					c.nodes.append(n)
	for ci: int in classes.size():
		var cl: Dictionary = classes[ci]
		var a: float = cl["a"]
		var sc: Array = cl["scale"]
		for j: int in range(floori(z0 / a), floori(z1 / a) + 1):
			for i: int in range(floori(x0 / a), floori(x1 / a) + 1):
				var x: float = (float(i) + _u(i, j, ci, 101)) * a
				var z: float = (float(j) + _u(i, j, ci, 102)) * a
				if x < x0 or x >= x1 or z < z0 or z >= z1 or absf(x) > lim or absf(z) > lim:
					continue
				if tg.near_water(x, z, 0.3) or tg.is_solid(x, z):
					continue
				if tg.road_d(x, z) <= tg.road_half_w() + float(cl["margin"]):
					continue
				if not bool(cl["in_clear"]) and (_in_clearing(x, z) or _near_node(x, z, tg, memo)):
					continue
				if bool(cl["in_clear"]) and _in_excluded(x, z):
					continue
				var it: Layout.Inst = Layout.Inst.new()
				it.model = cl["id"]
				it.x = x
				it.z = z
				it.y = tg.height_at(x, z)
				it.rot_y = _u(i, j, ci, 103) * PI * 2.0
				it.scale = lerpf(float(sc[0]), float(sc[1]), _u(i, j, ci, 104))
				it.tilt_x = lerpf(-0.05, 0.05, _u(i, j, ci, 105))
				it.tilt_z = lerpf(-0.05, 0.05, _u(i, j, ci, 106))
				it.bright = lerpf(0.86, 1.08, _u(i, j, ci, 107))
				it.warm = lerpf(-0.04, 0.08, _u(i, j, ci, 108))
				it.shadow = float(cl["shadow"]) * it.scale
				it.rank = _u(i, j, ci, 109)
				c.instances.append(it)
	var col: Colliders = Colliders.bake(c.instances, defs, PackedFloat64Array(), walk_half)
	c.circles = col.circles
	c.boxes = col.boxes
	for k: int in col.circles.size() / 3:
		c.cuids.append(UID_BASE | (key << 16) | k)
	for k: int in col.boxes.size() / 6:
		c.buids.append(UID_BASE | (key << 16) | k)
	return c
