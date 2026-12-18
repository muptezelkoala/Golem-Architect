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
## Stats (tests): cells generated, released.
var made: int = 0
var released: int = 0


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


## Content of a region cell for `owner` (generated on first use; the same object for every owner).
func acquire(key: int, owner: String) -> Cell:
	_mutex.lock()
	var c: Cell = _cells.get(key)
	_mutex.unlock()
	if c == null:
		var fresh: Cell = _generate(key)
		_mutex.lock()
		c = _cells.get(key)
		if c == null:
			c = fresh
			_cells[key] = c
			made += 1
		_mutex.unlock()
	_mutex.lock()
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
		if _cells.erase(key):
			released += 1
	_mutex.unlock()


func cached_count() -> int:
	_mutex.lock()
	var n: int = _cells.size()
	_mutex.unlock()
	return n


## Node of lattice square (i, j): {} or {id, type, x, z, rot}. Pure (clearing checks of any cell use it).
func node_at(i: int, j: int) -> Dictionary:
	if node_rule.is_empty():
		return {}
	var a: float = node_rule["a"]
	if _u(i, j, 0, 7001) >= float(node_rule["p"]):
		return {}
	var x: float = NodePlacement.r2((float(i) + 0.25 + 0.5 * _u(i, j, 1, 7001)) * a)
	var z: float = NodePlacement.r2((float(j) + 0.25 + 0.5 * _u(i, j, 2, 7001)) * a)
	if absf(x) > walk_half - 4.0 or absf(z) > walk_half - 4.0:
		return {}
	if NodePlacement.site_problem(x, z, node_rule["place"], node_ctx) != "" or _in_clearing(x, z):
		return {}
	var r: float = _u(i, j, 3, 7001)
	var type: String = ""
	for m: Array in node_rule["mix"]:
		type = m[0]
		if r < float(m[1]):
			break
	return {"id": "g%d_%d" % [i, j], "type": type, "x": x, "z": z, "rot": NodePlacement.r2(_u(i, j, 4, 7001) * PI * 2.0)}


func _in_clearing(x: float, z: float) -> bool:
	for c: Dictionary in clearings:
		if Layout._hyp(x - float(c["x"]), z - float(c["z"])) <= float(c["r"]):
			return true
	return false


func _near_node(x: float, z: float) -> bool:
	if node_rule.is_empty():
		return false
	var a: float = node_rule["a"]
	var r: float = node_rule["clearing"]
	for i: int in range(floori((x - r) / a), floori((x + r) / a) + 1):
		for j: int in range(floori((z - r) / a), floori((z + r) / a) + 1):
			var n: Dictionary = node_at(i, j)
			if not n.is_empty() and Layout._hyp(x - float(n["x"]), z - float(n["z"])) <= r:
				return true
	return false


func _generate(key: int) -> Cell:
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
				var n: Dictionary = node_at(i, j)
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
				if terrain.near_water(x, z, 0.3) or terrain.is_solid(x, z):
					continue
				if terrain.road_d(x, z) <= terrain.road_half_w() + float(cl["margin"]):
					continue
				if not bool(cl["in_clear"]) and (_in_clearing(x, z) or _near_node(x, z)):
					continue
				var it: Layout.Inst = Layout.Inst.new()
				it.model = cl["id"]
				it.x = x
				it.z = z
				it.y = terrain.height_at(x, z)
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
