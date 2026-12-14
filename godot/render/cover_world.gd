class_name CoverWorld
extends RefCounted
## Aşama 32.3b-2: the production map's ground cover (render only). Feeds CoverScatter (the placement validated on N-4
## in 32.3a / 32.3b-1) with a per-chunk Field built from the real map data, all through data/art/cover.json "world":
##   - ground classes Z1-Z6 from the biome layer weights (TerrainBake splat), mapped per layer name ("zones"): 32.5
##     moves the map onto Z1-Z6 materials by changing this mapping only;
##   - moisture = baked moisture (bake plane 3 R), slope from the chunk relief, path distance from the road network
##     (normalised by the road half width, so every road has the same core / edge), settlement = village / camp
##     nearness (GroundLayers.settle_at);
##   - rock / tree distance from the decor layout (rocks, stumps, logs and ruins count as "rock": wild plants gather at
##     their feet), on a coarse bucket grid (no scan of the whole map);
##   - a block channel (Field.water: no tuft where > 0.5): water, bridge decks, every collider footprint (houses,
##     walls, trees, rocks, props), camp centres (fire + tents), NPC / well / spawn / resource node interaction rings.
## Chunk based and deterministic: CoverScatter places on a world lattice owned by the chunk that holds the cluster
## centre, so a chunk built again (LOD change, return) gives the same cover and chunk seams have no density step.
## Thread-safe after _init (the chunk worker passes its own Terrain).

## Cover config (validated) and the parsed atlas cells / stones.
var cfg: Dictionary = {}
var cells: Dictionary = {}
var stones: Dictionary = {}
var macro: FastNoiseLite
var _gen: WorldGen
var _layers: GroundLayers
var _bake: TerrainBake
## biome layer index -> Z1..Z6 weights (flat nl x 6)
var _zmap: PackedFloat32Array = PackedFloat32Array()
var _nl: int = 0
var _step: float = 1.0
var _margin: float = 3.0
var _path_half: float = 1.4
var _area: Rect2 = Rect2()
var _has_area: bool = false
var _collider_r: float = 0.25
## bucket grids (BUCKET m): Vector2i -> PackedFloat32Array [x, z, r, ...]
const BUCKET: float = 8.0
var _block: Dictionary = {}
var _rock: Dictionary = {}
var _tree: Dictionary = {}
var _near_cap: float = 6.0


## gen / layers / bake as WorldView holds them; cfg = CoverScatter.load_config(); meta = atlas / stones metadata.
func _init(gen: WorldGen, layers: GroundLayers, bake: TerrainBake, p_cfg: Dictionary, atlas_meta: Dictionary, stones_meta: Dictionary) -> void:
	_gen = gen
	_layers = layers
	_bake = bake
	cfg = p_cfg
	cells = CoverScatter.atlas_cells(atlas_meta)
	stones = CoverScatter.stone_set(stones_meta)
	macro = CoverScatter.make_macro(cfg)
	var w: Dictionary = cfg.get("world", {})
	var fl: Dictionary = w.get("field", {})
	_step = float(fl.get("step", 1.0))
	_margin = float(fl.get("margin", 3.0))
	_path_half = float(fl.get("path_half", 1.4))
	var ar: Variant = w.get("area")
	if ar is Array and (ar as Array).size() == 4:
		_area = Rect2(float(ar[0]), float(ar[1]), float(ar[2]) - float(ar[0]), float(ar[3]) - float(ar[1]))
		_has_area = true
	_nl = layers.layer_count()
	_zmap.resize(_nl * 6)
	var zones: Dictionary = w.get("zones", {})
	for li: int in _nl:
		var zm: Dictionary = zones.get(layers.layer_names[li], {})
		for zi: int in 6:
			_zmap[li * 6 + zi] = float(zm.get(CoverScatter.Z[zi], 0.0))
	var ex: Dictionary = w.get("exclude", {})
	_collider_r = float(ex.get("collider_r", 0.25))
	_near_cap = float(w.get("near_cap", 6.0))
	if gen == null:
		return
	var pr: Dictionary = ex.get("props", {})
	if gen.props != null:
		for i: Layout.Inst in gen.props.instances:
			for key: String in pr:
				if i.model.find(key) >= 0:
					_add(_block, i.x, i.z, float(pr[key]) * i.scale)
					break
	for c: Dictionary in gen.camps:
		_add(_block, float(c["x"]), float(c["z"]), float(ex.get("camp_r", 3.5)))
	for n: Dictionary in gen.npcs:
		_add(_block, float(n["x"]), float(n["z"]), float(ex.get("npc_r", 1.5)))
	if not gen.well.is_empty():
		_add(_block, float(gen.well["x"]), float(gen.well["z"]), float(gen.well["radius"]) + float(ex.get("well_pad", 1.0)))
	if not gen.spawn.is_empty():
		_add(_block, float(gen.spawn["x"]), float(gen.spawn["z"]), float(ex.get("spawn_r", 2.5)))
	for nd: Dictionary in gen.nodes:
		if nd.has("x") and nd.has("z"):
			_add(_block, float(nd["x"]), float(nd["z"]), float(ex.get("node_r", 1.2)))
	var near: Array[Layout.Inst] = []
	near.append_array(gen.layout.instances)
	if gen.props != null:
		near.append_array(gen.props.instances)
	for i: Layout.Inst in near:
		var m: String = i.model
		if m.find("tree") >= 0 and m.find("log") < 0:
			_add(_tree, i.x, i.z, 0.45 * i.scale)
		elif m.find("stone_large") >= 0 or m.find("rock") >= 0 or m.find("cliff") >= 0 or m.find("stump") >= 0 or m.find("log") >= 0 or m.find("ruin") >= 0 or m.find("boulder") >= 0:
			_add(_rock, i.x, i.z, 0.7 * i.scale)


static func _add(g: Dictionary, x: float, z: float, r: float) -> void:
	var k: Vector2i = Vector2i(floori(x / BUCKET), floori(z / BUCKET))
	if not g.has(k):
		g[k] = PackedFloat32Array()
	var a: PackedFloat32Array = g[k]
	a.append_array(PackedFloat32Array([x, z, r]))
	g[k] = a


## Distance from (x, z) to the nearest circle edge in g (capped at cap; 0 inside).
static func _dist(g: Dictionary, x: float, z: float, cap: float) -> float:
	var d: float = cap
	var rb: int = ceili(cap / BUCKET)
	var cx: int = floori(x / BUCKET)
	var cz: int = floori(z / BUCKET)
	for dz: int in range(-rb, rb + 1):
		for dx: int in range(-rb, rb + 1):
			var a: Variant = g.get(Vector2i(cx + dx, cz + dz))
			if a == null:
				continue
			var arr: PackedFloat32Array = a
			var q: int = 0
			while q < arr.size():
				d = minf(d, maxf(0.0, Vector2(x - arr[q], z - arr[q + 1]).length() - arr[q + 2]))
				q += 3
	return d


## True when chunk k (size chunk m) can hold cover (the optional pilot area of the config).
func chunk_in_area(k: Vector2i, chunk: float) -> bool:
	return not _has_area or _area.intersects(Rect2(float(k.x) * chunk, float(k.y) * chunk, chunk, chunk))


## Ground data of chunk k plus the margin (clusters reach out of their chunk), sampled every _step m.
func field(k: Vector2i, chunk: float, terrain: Terrain) -> CoverScatter.Field:
	var f: CoverScatter.Field = CoverScatter.Field.new()
	f.ox = float(k.x) * chunk - _margin
	f.oz = float(k.y) * chunk - _margin
	f.step = _step
	f.n = int(ceil((chunk + 2.0 * _margin) / _step)) + 1
	f.path_half = _path_half
	var nn: int = f.n * f.n
	for i: int in 6:
		var a: PackedFloat32Array = PackedFloat32Array()
		a.resize(nn)
		f.zw.append(a)
	f.height.resize(nn)
	f.moist.resize(nn)
	f.slope.resize(nn)
	f.path_d.resize(nn)
	f.settle.resize(nn)
	f.rock_d.resize(nn)
	f.tree_d.resize(nn)
	f.water.resize(nn)
	for j: int in f.n:
		for i: int in f.n:
			var x: float = f.ox + float(i) * _step
			var z: float = f.oz + float(j) * _step
			var q: int = j * f.n + i
			terrain.sample(x, z)
			var h: float = terrain.out_h - terrain.deck_dip(x, z)
			f.height[q] = h
			f.path_d[q] = minf(terrain.out_road_d, 9.0) * _path_half
			var wsum: float = 0.0
			var zl: PackedFloat32Array = PackedFloat32Array([0, 0, 0, 0, 0, 0])
			if _bake != null:
				var lw: PackedFloat32Array = _bake.weights(x, z, _nl)
				for li: int in _nl:
					if lw[li] <= 0.0:
						continue
					for zi: int in 6:
						zl[zi] += lw[li] * _zmap[li * 6 + zi]
				for li2: int in _nl:
					wsum += lw[li2]
				f.moist[q] = _bake.rgba(3, x, z).r
			else:
				f.moist[q] = 0.5
			for zi2: int in 6:
				f.zw[zi2][q] = zl[zi2] / maxf(wsum, 0.001)
			f.settle[q] = _layers.settle_at(x, z) if _layers != null else 0.0
			f.rock_d[q] = _dist(_rock, x, z, _near_cap)
			f.tree_d[q] = _dist(_tree, x, z, _near_cap)
			var blocked: bool = terrain.deck_dip(x, z) > 0.001 or terrain.is_water(x, z, 0.0) or _dist(_block, x, z, 0.5) <= 0.0
			if not blocked and _gen != null and _gen.grid != null:
				blocked = _gen.grid.hits(x, z, _collider_r)
			f.water[q] = 1.0 if blocked else 0.0
	for j2: int in f.n:
		for i2: int in f.n:
			var q2: int = j2 * f.n + i2
			var hl: float = f.height[q2 - 1] if i2 > 0 else f.height[q2]
			var hr: float = f.height[q2 + 1] if i2 < f.n - 1 else f.height[q2]
			var hd: float = f.height[q2 - f.n] if j2 > 0 else f.height[q2]
			var hu: float = f.height[q2 + f.n] if j2 < f.n - 1 else f.height[q2]
			f.slope[q2] = 1.0 - Vector3(hl - hr, 2.0 * _step, hd - hu).normalized().y
	return f


## Cover meshes of chunk k for a quality key of cover.json: {"cards": arrays|[], "stones": arrays|[], tufts, ...}.
func build(k: Vector2i, chunk: float, terrain: Terrain, quality: String, profile: String = "V2", extra: Dictionary = {}) -> Dictionary:
	if not chunk_in_area(k, chunk) or not (cfg["quality"] as Dictionary).has(quality):
		return {"cards": [], "stones": [], "tufts": 0, "cards_n": 0, "stones_n": 0}
	var f: CoverScatter.Field = field(k, chunk, terrain)
	var rect: Rect2 = Rect2(float(k.x) * chunk, float(k.y) * chunk, chunk, chunk)
	if _has_area:
		rect = rect.intersection(_area)
	var opts: Dictionary = {"profile": profile, "quality": quality, "macro": macro}
	opts.merge(extra)
	return CoverScatter.build(f, cfg, cells, stones, rect, opts)
