class_name GroundLayers
extends RefCounted
## Ground layer weights (Aşama 30.5+31: data-driven biomes, godot/data/biomes.json), render only. A biome lists up to
## 12 ground layers (CC0 library materials packed into assets/materials/biomes/<biome>_{alb,nrm}.webp arrays) and
## regions (road, settlement, waterside, forest, ridge, meadow, heath...) whose weights come from ecological fields
## measured per vertex: wetness, slope, height, hollows, road, village / camp nearness, tree density (from the real
## tree layout), cliffs and very low-frequency warped zones (noise only breaks region edges; no random patches).
## Each region mixes its own layers (with local terms: mud in hollows, gravel at road sides...). Output per vertex:
## weights in slot order, terrain.gdshader reads COLOR = 0-3, CUSTOM0 = 4-7, CUSTOM1 = 8-11.
## Shared by the chunk worker (world_view.gd), ground_clutter.gd, debug/map_audit.gd and the biome test area.
## Thread-safe after _init (reads only its own fields).

const MAX_LAYERS: int = 12
const FIELDS: Array[String] = ["wet", "slope", "height", "conc", "road", "roadEdge", "village", "camp", "forest", "cliff", "zone", "zone2", "edge", "built", "settle", "damp", "flow", "sed", "ero", "scree"]
const F_WET: int = 0
const F_SLOPE: int = 1
const F_HEIGHT: int = 2
const F_CONC: int = 3
const F_ROAD: int = 4
const F_ROAD_EDGE: int = 5
const F_VILLAGE: int = 6
const F_CAMP: int = 7
const F_FOREST: int = 8
const F_CLIFF: int = 9
const F_ZONE: int = 10
const F_ZONE2: int = 11
const F_EDGE: int = 12
const F_BUILT: int = 13
const F_SETTLE: int = 14
const F_DAMP: int = 15
## Aşama 32 erosion fields (tools/terrain bake; 0 outside the bake): water passage, net deposit (m), net
## erosion (m), thermal debris (m).
const F_FLOW: int = 16
const F_SED: int = 17
const F_ERO: int = 18
const F_SCREE: int = 19
## Tree density grid (cell size m, half extent of the map in cells).
const FOREST_CELL: float = 4.0

var biome_id: String = ""
var biome: Dictionary = {}
var layer_names: PackedStringArray = PackedStringArray()
var layer_tiles: PackedFloat32Array = PackedFloat32Array()
var region_names: PackedStringArray = PackedStringArray()
var _region_base: PackedFloat32Array = PackedFloat32Array()
var _region_terms: Array[PackedFloat32Array] = []
## Per region: flattened [layer, base, term_count, (field, a, b, w) * term_count] entries.
var _region_layers: Array[PackedFloat32Array] = []
var _rsharp: float = 2.0
var _lsharp: float = 1.6
var _vx: float = 0.0
var _vz: float = 0.0
var _vr: float = 1.0
var _camp_xz: PackedVector2Array = PackedVector2Array()
var _forest: PackedFloat32Array = PackedFloat32Array()
var _forest_n: int = 0
var _forest_half: float = 0.0
## Aşama 30.5+31 contact AO: occluders (x, z, radius) bucketed in 8 m cells (trees, rocks, structures, props).
const OCC_CELL: float = 8.0
var _occ: Dictionary = {}
## Structure nearness grid (ruins, houses, walls, fences, camp gear), same cells as the forest grid.
var _built: PackedFloat32Array = PackedFloat32Array()
## Field buffer template (FIELDS.size()).
var _f: PackedFloat32Array = PackedFloat32Array()
var _world: bool = false


static func biomes_json() -> Dictionary:
	return DataStore.load_json("biomes")


## gen may be null (biome test area: no village, camps or trees).
func _init(gen: WorldGen, p_biome: String = "") -> void:
	var all: Dictionary = biomes_json()
	biome_id = p_biome if p_biome != "" else str(all.get("default", "temperate"))
	biome = (all["biomes"] as Dictionary)[biome_id]
	for l: Dictionary in biome["layers"]:
		layer_names.append(str(l["mat"]))
		layer_tiles.append(float(l.get("tile", 2.5)))
	_rsharp = float(biome.get("regionSharp", 2.0))
	_lsharp = float(biome.get("layerSharp", 1.6))
	var regs: Dictionary = biome["regions"]
	for rn: String in regs:
		var r: Dictionary = regs[rn]
		region_names.append(rn)
		_region_base.append(float(r.get("base", 0.0)))
		_region_terms.append(_terms(r.get("terms", [])))
		var flat: PackedFloat32Array = PackedFloat32Array()
		var lay: Dictionary = r["layers"]
		for ln: String in lay:
			var li: int = layer_names.find(ln)
			assert(li >= 0, "biomes.json: region %s uses layer %s missing in biome %s" % [rn, ln, biome_id])
			var e: Variant = lay[ln]
			var base: float = float(e) if not e is Array else float((e as Array)[0])
			var tl: PackedFloat32Array = _terms((e as Array).slice(1) if e is Array else [])
			flat.append_array(PackedFloat32Array([float(li), base, float(tl.size() / 4)]))
			flat.append_array(tl)
		_region_layers.append(flat)
	_f.resize(FIELDS.size())
	if gen == null:
		return
	_world = true
	var wv: Dictionary = gen.world_def["village"]
	_vx = float(wv["x"])
	_vz = float(wv["z"])
	_vr = float(wv["r"])
	for c: Dictionary in gen.camps:
		_camp_xz.append(Vector2(float(c["x"]), float(c["z"])))
	_build_forest(gen)


static func _terms(src: Array) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	for t: Variant in src:
		var a: Array = t
		var fi: int = FIELDS.find(str(a[0]))
		assert(fi >= 0, "biomes.json: unknown field " + str(a[0]))
		out.append_array(PackedFloat32Array([float(fi), float(a[1]), float(a[2]), float(a[3])]))
	return out


## Tree density: trees per 4 m cell, box-blurred over 12 m, mapped to 0..1 (1 = closed canopy).
func _build_forest(gen: WorldGen) -> void:
	_forest_half = float(gen.world_def.get("halfSize", 150)) + 8.0
	_forest_n = int(ceil(_forest_half * 2.0 / FOREST_CELL))
	var cnt: PackedFloat32Array = PackedFloat32Array()
	cnt.resize(_forest_n * _forest_n)
	var bc: PackedFloat32Array = PackedFloat32Array()
	bc.resize(_forest_n * _forest_n)
	var built: Array[Layout.Inst] = []
	built.append_array(gen.village_looks.get("ruined", []))
	for i: Layout.Inst in gen.layout.instances:
		var cx: int = clampi(int((i.x + _forest_half) / FOREST_CELL), 0, _forest_n - 1)
		var cz: int = clampi(int((i.z + _forest_half) / FOREST_CELL), 0, _forest_n - 1)
		if i.model.find("tree") >= 0:
			cnt[cz * _forest_n + cx] += 1.0
		elif i.model.find("ruin") >= 0 or i.model.find("house") >= 0 or i.model.find("fence") >= 0 or i.model.find("wall") >= 0:
			built.append(i)
	for i: Layout.Inst in gen.layout.instances:
		var m: String = i.model
		var r: float = 0.0
		if m.find("tree") >= 0 and m.find("log") < 0:
			r = 0.45 * i.scale
		elif m.find("stone_large") >= 0 or m.find("rock") >= 0 or m.find("cliff") >= 0 or m.find("stump") >= 0 or m.find("log") >= 0:
			r = 0.7 * i.scale
		elif m.find("bush") >= 0:
			r = 0.5 * i.scale
		if r > 0.0:
			_add_occ(i.x, i.z, r)
	for i: Layout.Inst in built:
		_add_occ(i.x, i.z, 1.2 * i.scale)
	for i: Layout.Inst in built:
		if i.model.find("torch") >= 0 or i.model.find("banner") >= 0 or i.model.find("lamp") >= 0:
			continue
		var bx: int = clampi(int((i.x + _forest_half) / FOREST_CELL), 0, _forest_n - 1)
		var bz: int = clampi(int((i.z + _forest_half) / FOREST_CELL), 0, _forest_n - 1)
		bc[bz * _forest_n + bx] += 1.0
	if gen.props != null:
		built.append_array(gen.props.instances)
	_built.resize(_forest_n * _forest_n)
	for j: int in _forest_n:
		for i: int in _forest_n:
			var sb: float = 0.0
			for dj: int in range(-1, 2):
				for di: int in range(-1, 2):
					sb += bc[clampi(j + dj, 0, _forest_n - 1) * _forest_n + clampi(i + di, 0, _forest_n - 1)] * (1.0 if di == 0 and dj == 0 else 0.5)
			_built[j * _forest_n + i] = clampf(sb / 2.0, 0.0, 1.0)
	_forest.resize(_forest_n * _forest_n)
	for j: int in _forest_n:
		for i: int in _forest_n:
			var s: float = 0.0
			for dj: int in range(-1, 2):
				for di: int in range(-1, 2):
					var ii: int = clampi(i + di, 0, _forest_n - 1)
					var jj: int = clampi(j + dj, 0, _forest_n - 1)
					s += cnt[jj * _forest_n + ii]
			# 9 cells = 144 m²: ~4 trees = open wood, 9+ = closed forest
			_forest[j * _forest_n + i] = clampf(s / 9.0, 0.0, 1.0)


func _add_occ(x: float, z: float, r: float) -> void:
	var k: Vector2i = Vector2i(floori(x / OCC_CELL), floori(z / OCC_CELL))
	if not _occ.has(k):
		_occ[k] = PackedFloat32Array()
	var a: PackedFloat32Array = _occ[k]
	a.append_array(PackedFloat32Array([x, z, r]))
	_occ[k] = a


## Contact occlusion at a ground point (0 open .. 1 at the foot of a trunk / rock / wall): soft ring ~1.6 m wide.
func contact_at(x: float, z: float) -> float:
	var o: float = 0.0
	var cx: int = floori(x / OCC_CELL)
	var cz: int = floori(z / OCC_CELL)
	for dz: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var a: Variant = _occ.get(Vector2i(cx + dx, cz + dz))
			if a == null:
				continue
			var arr: PackedFloat32Array = a
			var q: int = 0
			while q < arr.size():
				var d: float = Vector2(x - arr[q], z - arr[q + 1]).length() - arr[q + 2]
				if d < 1.6:
					o = maxf(o, 1.0 - smoothstep(-0.2, 1.6, d))
				q += 3
	return o


## Village / camp nearness (0..1), as the "settle" field.
func settle_at(x: float, z: float) -> float:
	var v: float = 1.0 - smoothstep(0.55, 1.3, Vector2(x - _vx, z - _vz).length() / maxf(1.0, _vr)) if _world else 0.0
	return maxf(v, camp_at(x, z))


## Camp nearness (0..1). Aşama 32.1: no circle: the edge radius wobbles with a 6 m and a 2 m noise (about ±4.5 m)
## and fades over 15 m, so the trodden camp ground frays into the surroundings.
func camp_at(x: float, z: float) -> float:
	var v: float = 0.0
	if _camp_xz.is_empty():
		return v
	var wob: float = (ValueNoise.noise2(x / 6.0 + 3.1, z / 6.0 - 1.7, 101) - 0.5) * 7.0 + (ValueNoise.noise2(x / 2.2, z / 2.2, 103) - 0.5) * 2.4
	for c: Vector2 in _camp_xz:
		v = maxf(v, 1.0 - smoothstep(4.0, 19.0, Vector2(x - c.x, z - c.y).length() + wob))
	return v


func forest_at(x: float, z: float) -> float:
	return _grid_at(_forest, x, z)


func built_at(x: float, z: float) -> float:
	return _grid_at(_built, x, z)


func _grid_at(g: PackedFloat32Array, x: float, z: float) -> float:
	if _forest_n == 0:
		return 0.0
	var fx: float = clampf((x + _forest_half) / FOREST_CELL - 0.5, 0.0, float(_forest_n) - 1.001)
	var fz: float = clampf((z + _forest_half) / FOREST_CELL - 0.5, 0.0, float(_forest_n) - 1.001)
	var ix: int = int(fx)
	var iz: int = int(fz)
	var tx: float = fx - float(ix)
	var tz: float = fz - float(iz)
	var i1: int = mini(ix + 1, _forest_n - 1)
	var j1: int = mini(iz + 1, _forest_n - 1)
	return lerpf(lerpf(g[iz * _forest_n + ix], g[iz * _forest_n + i1], tx), lerpf(g[j1 * _forest_n + ix], g[j1 * _forest_n + i1], tx), tz)


func layer_count() -> int:
	return layer_names.size()


func index_of(mat: String) -> int:
	return layer_names.find(mat)


## Hollow / ridge measure at (x, z) from 4 height samples 4 m away (+ = hollow, - = ridge, ~ -1..1).
## Uses (and overwrites) the given Terrain's sample outputs: call before sampling the vertex itself.
static func concavity(t: Terrain, x: float, z: float) -> float:
	var s: float = 0.0
	for o: Vector2 in [Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]:
		t.sample(x + o.x, z + o.y)
		s += t.out_h
	t.sample(x, z)
	return clampf((s * 0.25 - t.out_h) * 1.2, -1.0, 1.0)


## Ecological fields at a terrain vertex (FIELDS order).
func fields(v: Vector3, nrm: Vector3, path: float, wet: float, road_d: float, cliff: float, conc: float) -> PackedFloat32Array:
	var x: float = v.x
	var z: float = v.z
	var f: PackedFloat32Array = _f.duplicate()
	f[F_WET] = wet
	f[F_SLOPE] = 1.0 - clampf(nrm.y, 0.0, 1.0)
	f[F_HEIGHT] = v.y
	# the map is gentle (4 m Laplacian p10..p90 = -0.045..0.05): scaled so -1 / 1 = clear ridge / hollow
	f[F_CONC] = clampf(conc * 12.0, -1.0, 1.0)
	f[F_ROAD] = path
	# road side band: just outside the worn surface (road_d in half-widths: 1 = edge)
	f[F_ROAD_EDGE] = smoothstep(0.7, 1.05, road_d) * (1.0 - smoothstep(1.2, 1.9, road_d))
	f[F_VILLAGE] = 1.0 - smoothstep(0.55, 1.3, Vector2(x - _vx, z - _vz).length() / maxf(1.0, _vr)) if _world else 0.0
	var camp: float = camp_at(x, z)
	f[F_CAMP] = camp
	f[F_FOREST] = forest_at(x, z)
	f[F_BUILT] = built_at(x, z)
	f[F_SETTLE] = maxf(f[F_VILLAGE], camp)
	# soil moisture: water nearness, low ground (lowlands -1 m .. uplands +1 m), hollows, canopy shade
	f[F_DAMP] = clampf(0.45 + wet * 0.8 + (0.1 - v.y) * 0.22 + f[F_CONC] * 0.25 + f[F_FOREST] * 0.15 + (f[F_ZONE2] - 0.4) * 0.3, 0.0, 1.0)
	f[F_CLIFF] = cliff
	# Large zones (meadow / heath) on a domain-warped very low-frequency field; edge breaker at 9 m.
	var wx: float = x + (ValueNoise.noise2(x * 0.021, z * 0.021, 71) - 0.5) * 36.0
	var wz: float = z + (ValueNoise.noise2(x * 0.021 + 17.0, z * 0.021 - 9.0, 73) - 0.5) * 36.0
	var zn: float = ValueNoise.noise2(wx / 140.0, wz / 140.0, 79) * 0.7 + ValueNoise.noise2(wx / 55.0, wz / 55.0, 83) * 0.3
	f[F_ZONE] = smoothstep(0.2, 0.8, zn)
	f[F_ZONE2] = ValueNoise.noise2(wx / 60.0 + 5.0, wz / 60.0 - 3.0, 89)
	f[F_EDGE] = ValueNoise.noise2(x / 9.0, z / 9.0, 97)
	return f


static func _sum_terms(f: PackedFloat32Array, t: PackedFloat32Array, from: int, count: int) -> float:
	var s: float = 0.0
	for q: int in count:
		var o: int = from + q * 4
		var a: float = t[o + 1]
		var b: float = t[o + 2]
		var x: float = f[int(t[o])]
		s += t[o + 3] * (smoothstep(a, b, x) if a < b else 1.0 - smoothstep(b, a, x))
	return s


## Region weights (sum 1) for the given fields.
func region_weights(f: PackedFloat32Array) -> PackedFloat32Array:
	var rw: PackedFloat32Array = PackedFloat32Array()
	rw.resize(region_names.size())
	var sum: float = 0.0
	for r: int in region_names.size():
		var t: PackedFloat32Array = _region_terms[r]
		var w: float = maxf(0.0, _region_base[r] + _sum_terms(f, t, 0, t.size() / 4))
		w = pow(w, _rsharp)
		rw[r] = w
		sum += w
	for r: int in rw.size():
		rw[r] /= maxf(sum, 0.0001)
	return rw


func weights_from_fields(f: PackedFloat32Array) -> PackedFloat32Array:
	var rw: PackedFloat32Array = region_weights(f)
	var w: PackedFloat32Array = PackedFloat32Array()
	w.resize(layer_names.size())
	for r: int in rw.size():
		if rw[r] < 0.002:
			continue
		var fl: PackedFloat32Array = _region_layers[r]
		var o: int = 0
		while o < fl.size():
			var li: int = int(fl[o])
			var tc: int = int(fl[o + 2])
			w[li] += rw[r] * maxf(0.0, fl[o + 1] + _sum_terms(f, fl, o + 3, tc))
			o += 3 + tc * 4
	var sum: float = 0.0
	for k: int in w.size():
		w[k] = pow(w[k], _lsharp)
		sum += w[k]
	for k: int in w.size():
		w[k] /= maxf(sum, 0.0001)
	return w


## Ground layer weights (sum 1, biome slot order) at a terrain vertex.
func weights(v: Vector3, nrm: Vector3, path: float, wet: float, road_d: float, cliff: float, conc: float = 0.0) -> PackedFloat32Array:
	return weights_from_fields(fields(v, nrm, path, wet, road_d, cliff, conc))
