class_name Terrain
extends RefCounted
## Pure terrain model, port of src/world/terrain.ts (same numbers: polylines in float32 like the TS Float32Array).
## One source of truth for ground height: sim (entity y), layout (decor y) and render (meshes, water, bridge).
## Aşama 27 relief (Godot only): cliffs = raised rock masses along straight spines (ridges, the north-east highland)
## with a steep noisy edge, cut by the river (canyon walls); river falls = a level drop at a point (waterfall).
## The raised rock is not walkable: is_cliff() reads a 0.5 u bitmap baked at init over the cliff bounds only.

const SPACING: float = 1.5
const CELL: float = 16.0
const REACH: float = 14.0
const BANK_BLEND: float = 9.0


## Sampled centre line of a road or river.
class Polyline:
	extends RefCounted
	var id: String = ""
	var half_w: float = 0.0
	var xs: PackedFloat32Array = PackedFloat32Array()
	var zs: PackedFloat32Array = PackedFloat32Array()
	var s: PackedFloat32Array = PackedFloat32Array()
	var length: float = 0.0
	var def: Dictionary = {}


class Bridge:
	extends RefCounted
	var x: float = 0.0
	var z: float = 0.0
	var dx: float = 0.0
	var dz: float = 0.0
	var half_len: float = 0.0
	var half_wid: float = 0.0
	var deck_y: float = 0.0
	var road_id: String = ""


## Result of a segment-index query.
class Nearest:
	extends RefCounted
	var poly: int = -1
	var d: float = INF
	var s: float = 0.0
	## Aşama 32: which side of the line (+1 left of the direction of travel, -1 right); render only (road UV).
	var side: float = 1.0


## Spatial index over the segments of several polylines.
class SegmentIndex:
	extends RefCounted
	var lines: Array[Polyline] = []
	var cells: Dictionary = {}
	var seg_poly: PackedInt32Array = PackedInt32Array()
	var seg_i: PackedInt32Array = PackedInt32Array()

	func _init(p_lines: Array[Polyline]) -> void:
		lines = p_lines
		for poly: int in lines.size():
			var pl: Polyline = lines[poly]
			for i: int in pl.xs.size() - 1:
				var id: int = seg_poly.size()
				seg_poly.append(poly)
				seg_i.append(i)
				var x0: float = minf(pl.xs[i], pl.xs[i + 1]) - REACH
				var x1: float = maxf(pl.xs[i], pl.xs[i + 1]) + REACH
				var z0: float = minf(pl.zs[i], pl.zs[i + 1]) - REACH
				var z1: float = maxf(pl.zs[i], pl.zs[i + 1]) + REACH
				for cx: int in range(floori(x0 / CELL), floori(x1 / CELL) + 1):
					for cz: int in range(floori(z0 / CELL), floori(z1 / CELL) + 1):
						var k: int = cx * 4096 + cz
						if not cells.has(k):
							cells[k] = PackedInt32Array()
						var l: PackedInt32Array = cells[k]
						l.append(id)
						cells[k] = l

	func nearest(x: float, z: float, out: Nearest) -> Nearest:
		out.poly = -1
		out.d = INF
		out.s = 0.0
		var key: int = floori(x / CELL) * 4096 + floori(z / CELL)
		if not cells.has(key):
			return out
		var list: PackedInt32Array = cells[key]
		var best: float = INF
		for id: int in list:
			var poly: int = seg_poly[id]
			var i: int = seg_i[id]
			var pl: Polyline = lines[poly]
			var ax: float = pl.xs[i]
			var az: float = pl.zs[i]
			var bx: float = pl.xs[i + 1] - ax
			var bz: float = pl.zs[i + 1] - az
			var l2: float = bx * bx + bz * bz
			var t: float = ((x - ax) * bx + (z - az) * bz) / l2 if l2 > 0.0 else 0.0
			t = 0.0 if t < 0.0 else (1.0 if t > 1.0 else t)
			var px: float = ax + bx * t - x
			var pz: float = az + bz * t - z
			var d2: float = px * px + pz * pz
			if d2 < best:
				best = d2
				out.poly = poly
				out.s = pl.s[i] + (pl.s[i + 1] - pl.s[i]) * t
				out.side = 1.0 if bx * (z - az) - bz * (x - ax) >= 0.0 else -1.0
		out.d = sqrt(best)
		return out


var def: Dictionary = {}
var roads: Array[Polyline] = []
var rivers: Array[Polyline] = []
var bridges: Array[Bridge] = []
var _road_idx: SegmentIndex
var _river_idx: SegmentIndex
var _nr: Nearest = Nearest.new()
var _nv: Nearest = Nearest.new()
var _hills_amp: PackedFloat64Array = PackedFloat64Array()
var _hills_k: PackedFloat64Array = PackedFloat64Array()
var _seed: int = 0
## Hot-path copies of flats / ponds (Dictionary access is slow in GDScript): x, z, r / x, z, radius, seed, level.
var _flats: PackedFloat64Array = PackedFloat64Array()
var _ponds: PackedFloat64Array = PackedFloat64Array()
var _pond_t: PackedFloat64Array = PackedFloat64Array()
## Sample output (overwritten by sample()).
var out_h: float = 0.0
var out_path: float = 0.0
## Distance to the nearest road centreline in road half-widths (render only: wheel ruts / middle strip in the
## terrain shader, Aşama 23.8; 9 = no road). Not used by the sim.
var out_road_d: float = 9.0
## Aşama 32 road-aligned coordinates of the nearest road (render only): distance along it and signed offset (m).
var out_road_s: float = 0.0
var out_road_lat: float = 99.0
var out_wet: float = 0.0


## Cliff spines: per cliff [x0, z0, x1, z1, ...] (straight segments) and params / bounds.
var cliffs: Array[Dictionary] = []
## Not-walkable bitmap (cliff mass + fall zones), CLIFF_RES u cells over [-half, half]^2.
const CLIFF_RES: float = 0.5
## Cliff factor above which the ground is rock (not walkable).
const CLIFF_SOLID: float = 0.32
## Görev 20e: loose (non-resident) tiles the sim's height / cliff stores keep (TileStore.extra).
const LOOSE_TILES: int = 24
## Görev 13: the bitmap is cut into region tiles (_cs x _cs cells, one byte each), computed on first use by the
## asking instance (same cells, same cliff_f as the old whole bitmap) and shared through a TileStore.
var _cliff_half: float = 150.0
var _cliff_n: int = 0
var _cliff_any: bool = false
## Görev 17: baked cliff bit tiles (null = computed on first read).
var _cpack: TilePack
var _cs: int = 256
var _co: int = 0
var _cstore: TileStore
var _ct_key: int = -1
var _ct: PackedByteArray = PackedByteArray()
var _ct_i0: int = 0
var _ct_j0: int = 0
## Görev 20e: row stride of the current cliff tile (baked tiles keep their extra column: _cs + 1, computed: _cs).
var _ct_w: int = 256
## Region size of the tile lattice (world.json regionSize, carried by the height tiles when present).
var region_size: float = 128.0
## River falls: [river index, s, drop, x, z] per fall.
var falls: Array[PackedFloat64Array] = []
## Aşama 32: baked height grid (tools/terrain: relief + erosion, layout kept), float32 rows of z, columns of x.
## Bilinear in a fixed order (same result on x86_64 CI and the arm64 device); outside the grid the analytic
## height. Loaded once per path (read only, shared by the sim, render and worker Terrain instances).
static var _hm_cache: Dictionary = {}
var _hm: PackedFloat32Array = PackedFloat32Array()
var _hm_n: int = 0
var _hm_cell: float = 1.0
var _hm_org: float = 0.0
var _hm_lim: float = 0.0
## Görev 13: region tiles of the same grid (def heightTiles): only the tiles in use are in memory (TilePack store);
## the last tile is kept per instance (each thread has its own Terrain), so a lookup takes no lock.
var _hp: TilePack
var _ht_key: int = -1
var _ht: PackedFloat32Array = PackedFloat32Array()
var _ht_i0: int = 0
var _ht_j0: int = 0
var _ht_side: int = 0


func _init(p_def: Dictionary) -> void:
	def = p_def
	_seed = int(def.get("seed", 0))
	for c: Dictionary in def.get("cliffs", []):
		var pts: PackedFloat64Array = PackedFloat64Array()
		var x0: float = INF
		var z0: float = INF
		var x1: float = -INF
		var z1: float = -INF
		for p: Array in c["points"]:
			pts.append_array([float(p[0]), float(p[1])])
			x0 = minf(x0, float(p[0]))
			z0 = minf(z0, float(p[1]))
			x1 = maxf(x1, float(p[0]))
			z1 = maxf(z1, float(p[1]))
		var reach: float = float(c["halfWidth"]) + float(c["edge"]) + float(c.get("wobble", 2.0)) + 1.0
		cliffs.append({"pts": pts, "hw": float(c["halfWidth"]), "edge": float(c["edge"]), "h": float(c["height"]), "wob": float(c.get("wobble", 2.0)), "seed": int(c.get("seed", 1)), "bounds": PackedFloat64Array([x0 - reach, z0 - reach, x1 + reach, z1 + reach])})
	for f: Dictionary in def.get("flats", []):
		_flats.append_array([float(f["x"]), float(f["z"]), float(f["r"])])
	for p: Dictionary in def.get("ponds", []):
		_ponds.append_array([float(p["x"]), float(p["z"]), float(p["radius"]), float(p.get("seed", 1)), pond_level(p)])
	_pond_t.resize(_ponds.size() / 5)
	for h: Dictionary in def.get("hills", []):
		_hills_amp.append(float(h["amp"]))
		_hills_k.append(1.0 / float(h["wavelength"]))
	for r: Dictionary in def.get("roads", []):
		roads.append(_make_polyline(r))
	for r: Dictionary in def.get("rivers", []):
		rivers.append(_make_polyline(r))
	_road_idx = SegmentIndex.new(roads)
	_river_idx = SegmentIndex.new(rivers)
	for b: Dictionary in def.get("bridges", []):
		_find_bridge(str(b["road"]), str(b["river"]))
	for ri: int in rivers.size():
		for f: Dictionary in rivers[ri].def.get("falls", []):
			var p: Array = f["at"]
			var nv: Nearest = _river_idx.nearest(float(p[0]), float(p[1]), Nearest.new())
			falls.append(PackedFloat64Array([ri, nv.s, float(f["drop"]), float(p[0]), float(p[1]), float(f.get("radius", 4.0))]))
	var tp: String = str(def.get("heightTiles", ""))
	if tp != "":
		_hp = TilePack.open(tp)
	if _hp != null:
		_hm_n = _hp.n
		_hm_cell = _hp.cell
		_hm_org = _hp.org
		_hm_lim = float(_hm_n - 1)
		_ht_side = _hp.side()
		region_size = _hp.region
	else:
		region_size = float(def.get("regionSize", 128.0))
		var hp: String = str(def.get("heightmap", ""))
		if hp != "":
			_load_heightmap(hp)
	_bake_cliffs(float(def.get("bitmapHalf", 150.0)))


func _load_heightmap(path: String) -> void:
	if not _hm_cache.has(path):
		var b: PackedByteArray = FileAccess.get_file_as_bytes(path)
		assert(b.size() > 12, "terrain heightmap missing: " + path)
		if b.size() <= 12:
			return
		_hm_cache[path] = [b.decode_s32(0), b.decode_float(4), b.decode_float(8), b.slice(12).to_float32_array()]
	var e: Array = _hm_cache[path]
	_hm_n = e[0]
	_hm_cell = e[1]
	_hm_org = e[2]
	_hm = e[3]
	_hm_lim = float(_hm_n - 1)


## Baked height at (x, z), or NAN outside the grid / without one.
func _hm_at(x: float, z: float) -> float:
	if _hm_n == 0:
		return NAN
	var fx: float = (x - _hm_org) / _hm_cell
	var fz: float = (z - _hm_org) / _hm_cell
	if fx < 0.0 or fz < 0.0 or fx >= _hm_lim or fz >= _hm_lim:
		return NAN
	var ix: int = int(fx)
	var iz: int = int(fz)
	var tx: float = fx - float(ix)
	var tz: float = fz - float(iz)
	var a: float
	var b: float
	var c: float
	var d: float
	if _hp != null:
		# Görev 13: the tile holding (ix, iz) also holds ix + 1, iz + 1 (shared edge row / column): same samples.
		if not _hm_tile(ix, iz):
			return NAN
		var kt: int = (iz - _ht_j0) * _ht_side + (ix - _ht_i0)
		a = _ht[kt]
		b = _ht[kt + 1]
		c = _ht[kt + _ht_side]
		d = _ht[kt + _ht_side + 1]
	else:
		var k: int = iz * _hm_n + ix
		a = _hm[k]
		b = _hm[k + 1]
		c = _hm[k + _hm_n]
		d = _hm[k + _hm_n + 1]
	var ab: float = a + (b - a) * tx
	var cd: float = c + (d - c) * tx
	return ab + (cd - ab) * tz


## Görev 13: make the tile of grid index (ix, iz) current; false when it could not be read (ground unknown).
func _hm_tile(ix: int, iz: int) -> bool:
	var key: int = _hp.key_of_index(ix, iz)
	if key != _ht_key:
		_ht = _hp.tile(key)
		_ht_key = key
		_ht_i0 = _hp.first(WorldSpace.key_x(key))
		_ht_j0 = _hp.first(WorldSpace.key_z(key))
	return not _ht.is_empty()


## Görev 13: false where the baked ground should exist but its tile could not be read (missing / corrupt file):
## that ground is not walkable (is_solid), never taken as flat or as the analytic fallback.
func ground_known(x: float, z: float) -> bool:
	if _hp == null:
		return true
	var fx: float = (x - _hm_org) / _hm_cell
	var fz: float = (z - _hm_org) / _hm_cell
	if fx < 0.0 or fz < 0.0 or fx >= _hm_lim or fz >= _hm_lim:
		return true
	return _hm_tile(int(fx), int(fz))


func has_heightmap() -> bool:
	return _hm_n > 0


## Cliff factor at (x, z): 0 = open ground, 1 = on the rock mass (max over cliffs), with the river cutting through
## (canyon). margin > 0 grows the rock (placement checks).
func cliff_f(x: float, z: float, margin: float = 0.0) -> float:
	var best: float = 0.0
	for c: Dictionary in cliffs:
		var bb: PackedFloat64Array = c["bounds"]
		if x < bb[0] - margin or z < bb[1] - margin or x > bb[2] + margin or z > bb[3] + margin:
			continue
		var pts: PackedFloat64Array = c["pts"]
		var d2: float = INF
		var i: int = 0
		while i + 3 < pts.size():
			var ax: float = pts[i]
			var az: float = pts[i + 1]
			var bx: float = pts[i + 2] - ax
			var bz: float = pts[i + 3] - az
			var l2: float = bx * bx + bz * bz
			var t: float = clampf(((x - ax) * bx + (z - az) * bz) / l2, 0.0, 1.0) if l2 > 0.0 else 0.0
			var px: float = ax + bx * t - x
			var pz: float = az + bz * t - z
			d2 = minf(d2, px * px + pz * pz)
			i += 2
		var sd: int = int(c["seed"])
		var wob: float = float(c["wob"])
		# Noisy edge: two octaves (bays and spurs), so the outline is never a clean offset of the spine.
		var n: float = ValueNoise.noise2(x * 0.09, z * 0.09, sd) * 0.7 + ValueNoise.noise2(x * 0.31, z * 0.31, sd + 7) * 0.3
		var d: float = sqrt(d2) + (n - 0.5) * 2.0 * wob - margin
		var hw: float = float(c["hw"])
		var f: float = 1.0 - ValueNoise.smoothstep_js(hw, hw + float(c["edge"]), d)
		best = maxf(best, f)
	if best > 0.0 and not rivers.is_empty():
		var nv: Nearest = _river_idx.nearest(x, z, _nc)
		if nv.poly >= 0:
			var w: float = rivers[nv.poly].half_w
			best *= ValueNoise.smoothstep_js(w * 1.25 + margin * 0.0, w * 1.25 + 3.5, nv.d)
	return best


var _nc: Nearest = Nearest.new()


## Set up the not-walkable bitmap (cliff mass over the cliff bounds + fall zones; everything else walkable).
## Görev 13: nothing is baked here; a region tile is computed the first time it is read (_cliff_tile).
func _bake_cliffs(half: float) -> void:
	_cliff_half = half
	_cliff_n = int(ceilf(half * 2.0 / CLIFF_RES))
	_cliff_any = not (cliffs.is_empty() and falls.is_empty())
	if not _cliff_any:
		return
	# Tile lattice on world 0 (bitmap index of x = 0 is half / RES); one tile for a bitmap off that lattice.
	var co: float = half / CLIFF_RES
	var cs: float = region_size / CLIFF_RES
	if absf(co - roundf(co)) < 1e-6 and absf(cs - roundf(cs)) < 1e-6:
		_co = int(roundf(co))
		_cs = int(roundf(cs))
	else:
		_co = 0
		_cs = _cliff_n
	var sig: int = hash([def.get("cliffs", []), def.get("rivers", []), half, _cs, _co])
	var cp: String = str(def.get("cliffTiles", ""))
	if cp != "":
		var pk: TilePack = TilePack.open(cp)
		if pk != null and pk.kind == TilePack.KIND_U8 and pk.s == _cs and pk.o == _co and absf(pk.cell - CLIFF_RES) < 1e-6:
			_cpack = pk
			sig = hash([sig, cp])
	_cstore = TileStore.named("cliff:%d" % sig, Terrain._cliff_load)
	# Görev 20e: search windows reach past the resident cells (the next segment): keep more loose tiles (a height
	# tile ~260 KB, a cliff tile ~66 KB) so a window straddling cells does not reload them over and over
	_cstore.extra = maxi(_cstore.extra, LOOSE_TILES)
	if _cpack != null:
		_cpack.store.extra = maxi(_cpack.store.extra, LOOSE_TILES)
	if _hp != null:
		_hp.store.extra = maxi(_hp.store.extra, LOOSE_TILES)


static func _cliff_load(key: int, ctx: Object) -> Variant:
	var t: Terrain = ctx
	if t._cpack != null:
		# Görev 17: baked bits (tools/terrain/tile.gd -> world.json terrain cliffTiles): no cliff_f at run time
		# Görev 20e: kept as baked (rows of _cs + 1, read with that stride): the per-byte repack of a 256 x 256 tile
		# cost tens of ms per tile on a phone, paid by the sim whenever a search window reached a new cell
		var raw: PackedByteArray = t._cpack.tile(key)
		if raw.size() == (t._cs + 1) * (t._cs + 1):
			return raw
	return t._cliff_tile(key)


## Görev 17: write the cliff bit tiles of this terrain (the same cells _cliff_tile computes) as a KIND_U8 TilePack
## (tile side S + 1, the extra row / column 0). "" = ok.
func write_cliff_pack(out_path: String) -> String:
	if not _cliff_any or _cs == _cliff_n and _co == 0:
		return "no cliff tiles (no cliffs or bitmap off the region lattice)"
	var s1: int = _cs + 1
	var fn: Callable = func(cx: int, cz: int) -> PackedByteArray:
		var t: PackedByteArray = _cliff_tile(WorldSpace.cell_key(cx, cz))
		var out: PackedByteArray = PackedByteArray()
		out.resize(s1 * s1)
		for j: int in _cs:
			for i: int in _cs:
				out[j * s1 + i] = t[j * _cs + i]
		return out
	return TilePack.write(out_path, TilePack.KIND_U8, 1, _cliff_n + 1, CLIFF_RES, -_cliff_half, region_size, null, fn)


func _ccell(i: int) -> int:
	var r: int = i - _co
	return (r - posmod(r, _cs)) / _cs


## One region tile of the bitmap: the same cells and test as the old whole-world bake, limited to the tile.
func _cliff_tile(key: int) -> PackedByteArray:
	var half: float = _cliff_half
	var ti0: int = WorldSpace.key_x(key) * _cs + _co
	var tj0: int = WorldSpace.key_z(key) * _cs + _co
	var t: PackedByteArray = PackedByteArray()
	t.resize(_cs * _cs)
	t.fill(0)
	var lo_i: int = maxi(ti0, 0)
	var hi_i: int = mini(ti0 + _cs - 1, _cliff_n - 1)
	var lo_j: int = maxi(tj0, 0)
	var hi_j: int = mini(tj0 + _cs - 1, _cliff_n - 1)
	for c: Dictionary in cliffs:
		var bb: PackedFloat64Array = c["bounds"]
		var i0: int = maxi(clampi(int(floorf((bb[0] + half) / CLIFF_RES)), 0, _cliff_n - 1), lo_i)
		var i1: int = mini(clampi(int(ceilf((bb[2] + half) / CLIFF_RES)), 0, _cliff_n - 1), hi_i)
		var j0: int = maxi(clampi(int(floorf((bb[1] + half) / CLIFF_RES)), 0, _cliff_n - 1), lo_j)
		var j1: int = mini(clampi(int(ceilf((bb[3] + half) / CLIFF_RES)), 0, _cliff_n - 1), hi_j)
		for j: int in range(j0, j1 + 1):
			var z: float = -half + (float(j) + 0.5) * CLIFF_RES
			for i: int in range(i0, i1 + 1):
				var k: int = (j - tj0) * _cs + (i - ti0)
				if t[k] == 1:
					continue
				if cliff_f(-half + (float(i) + 0.5) * CLIFF_RES, z) > CLIFF_SOLID:
					t[k] = 1
	for f: PackedFloat64Array in falls:
		var r: float = f[5]
		for j: int in range(int((f[4] - r + half) / CLIFF_RES), int((f[4] + r + half) / CLIFF_RES) + 1):
			for i: int in range(int((f[3] - r + half) / CLIFF_RES), int((f[3] + r + half) / CLIFF_RES) + 1):
				if i < lo_i or j < lo_j or i > hi_i or j > hi_j:
					continue
				var dx: float = -half + (float(i) + 0.5) * CLIFF_RES - f[3]
				var dz: float = -half + (float(j) + 0.5) * CLIFF_RES - f[4]
				if dx * dx + dz * dz < r * r:
					t[(j - tj0) * _cs + (i - ti0)] = 1
	return t


## Rock / fall zone (not walkable).
func is_cliff(x: float, z: float) -> bool:
	if not _cliff_any:
		return false
	var i: int = int(floorf((x + _cliff_half) / CLIFF_RES))
	var j: int = int(floorf((z + _cliff_half) / CLIFF_RES))
	if i < 0 or j < 0 or i >= _cliff_n or j >= _cliff_n:
		return false
	var key: int = WorldSpace.cell_key(_ccell(i), _ccell(j))
	if key != _ct_key:
		_ct = _cstore.get_tile(key, self)
		_ct_key = key
		_ct_i0 = WorldSpace.key_x(key) * _cs + _co
		_ct_j0 = WorldSpace.key_z(key) * _cs + _co
		_ct_w = _cs + 1 if _ct.size() == (_cs + 1) * (_cs + 1) else _cs
	return _ct[(j - _ct_j0) * _ct_w + (i - _ct_i0)] == 1


## Water, rock, or baked ground whose tile could not be read: the sim's not-walkable test (movement, A*, spawns).
func is_solid(x: float, z: float) -> bool:
	return is_cliff(x, z) or is_water(x, z) or not ground_known(x, z)


static func pond_radius(p: Dictionary, a: float) -> float:
	var s: float = float(p.get("seed", 1))
	return float(p["radius"]) * (1.0 + 0.14 * sin(3.0 * a + s) + 0.08 * sin(5.0 * a + s * 2.3) + 0.05 * sin(7.0 * a + s * 0.7))


static func pond_level(p: Dictionary) -> float:
	return float(p.get("level", -0.2))


static func _catmull(points: Array) -> Array[PackedFloat64Array]:
	var xs: PackedFloat64Array = PackedFloat64Array()
	var zs: PackedFloat64Array = PackedFloat64Array()
	var n_pts: int = points.size()
	for i: int in n_pts - 1:
		var p0: Array = points[clampi(i - 1, 0, n_pts - 1)]
		var p1: Array = points[clampi(i, 0, n_pts - 1)]
		var p2: Array = points[clampi(i + 1, 0, n_pts - 1)]
		var p3: Array = points[clampi(i + 2, 0, n_pts - 1)]
		var ddx: float = float(p2[0]) - float(p1[0])
		var ddz: float = float(p2[1]) - float(p1[1])
		var chord: float = sqrt(ddx * ddx + ddz * ddz)
		var n: int = maxi(2, ceili(chord / SPACING))
		for k: int in n:
			var t: float = float(k) / float(n)
			var t2: float = t * t
			var t3: float = t2 * t
			xs.append(_cr(float(p0[0]), float(p1[0]), float(p2[0]), float(p3[0]), t, t2, t3))
			zs.append(_cr(float(p0[1]), float(p1[1]), float(p2[1]), float(p3[1]), t, t2, t3))
	var last: Array = points[n_pts - 1]
	xs.append(float(last[0]))
	zs.append(float(last[1]))
	return [xs, zs]


static func _cr(a: float, b: float, c: float, d: float, t: float, t2: float, t3: float) -> float:
	return 0.5 * (2.0 * b + (-a + c) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t2 + (-a + 3.0 * b - 3.0 * c + d) * t3)


static func _make_polyline(d: Dictionary) -> Polyline:
	var c: Array[PackedFloat64Array] = _catmull(d["points"])
	var xs: PackedFloat64Array = c[0]
	var zs: PackedFloat64Array = c[1]
	var pl: Polyline = Polyline.new()
	pl.s.resize(xs.size())
	pl.s[0] = 0.0
	for i: int in range(1, xs.size()):
		var dx: float = xs[i] - xs[i - 1]
		var dz: float = zs[i] - zs[i - 1]
		pl.s[i] = pl.s[i - 1] + sqrt(dx * dx + dz * dz)
	pl.id = str(d["id"])
	pl.half_w = float(d["width"]) / 2.0
	pl.xs = PackedFloat32Array(Array(xs))
	pl.zs = PackedFloat32Array(Array(zs))
	pl.length = pl.s[pl.s.size() - 1]
	pl.def = d
	return pl


## pond_radius() on the packed copy.
func _pond_r(i: int, a: float) -> float:
	var s: float = _ponds[i * 5 + 3]
	return _ponds[i * 5 + 2] * (1.0 + 0.14 * sin(3.0 * a + s) + 0.08 * sin(5.0 * a + s * 2.3) + 0.05 * sin(7.0 * a + s * 0.7))


func river_level(river: Polyline, s: float) -> float:
	var ls: float = float(river.def["levelStart"])
	var le: float = float(river.def["levelEnd"])
	var lv: float = ls + (le - ls) * (s / river.length)
	# Falls (Aşama 27): upstream of a fall the water stands higher by its drop (steep step over ~2 u).
	for f: PackedFloat64Array in falls:
		if rivers[int(f[0])] == river:
			lv += f[2] * (1.0 - ValueNoise.smoothstep_js(f[1] - 1.0, f[1] + 1.0, s))
	return lv


func _find_bridge(road_id: String, river_id: String) -> void:
	var road: Polyline = null
	var river: Polyline = null
	for r: Polyline in roads:
		if r.id == road_id:
			road = r
			break
	for r: Polyline in rivers:
		if r.id == river_id:
			river = r
			break
	if road == null or river == null:
		return
	# Görev 17: chunk bounding boxes first (long frontier polylines made the all-pairs test ~0.6 s); the first
	# crossing in (road segment, river segment) order is the same one as before
	var rb: PackedFloat64Array = _chunk_boxes(road)
	var vb: PackedFloat64Array = _chunk_boxes(river)
	for ci: int in rb.size() / 4:
		var bi: int = -1
		var bj: int = -1
		var bt: float = 0.0
		var bu: float = 0.0
		for cj: int in vb.size() / 4:
			if rb[ci * 4] > vb[cj * 4 + 2] or vb[cj * 4] > rb[ci * 4 + 2] or rb[ci * 4 + 1] > vb[cj * 4 + 3] or vb[cj * 4 + 1] > rb[ci * 4 + 3]:
				continue
			for i: int in range(ci * CHUNK_SEG, mini((ci + 1) * CHUNK_SEG, road.xs.size() - 1)):
				if bi >= 0 and i > bi:
					break
				for j: int in range(cj * CHUNK_SEG, mini((cj + 1) * CHUNK_SEG, river.xs.size() - 1)):
					var ax: float = road.xs[i]
					var az: float = road.zs[i]
					var bx: float = road.xs[i + 1] - ax
					var bz: float = road.zs[i + 1] - az
					var cx: float = river.xs[j]
					var cz: float = river.zs[j]
					var dx: float = river.xs[j + 1] - cx
					var dz: float = river.zs[j + 1] - cz
					var den: float = bx * dz - bz * dx
					if absf(den) < 1e-9:
						continue
					var t: float = ((cx - ax) * dz - (cz - az) * dx) / den
					var u: float = ((cx - ax) * bz - (cz - az) * bx) / den
					if t < 0.0 or t >= 1.0 or u < 0.0 or u >= 1.0:
						continue
					if bi < 0 or i < bi or (i == bi and j < bj):
						bi = i
						bj = j
						bt = t
						bu = u
		if bi >= 0:
			var ax2: float = road.xs[bi]
			var az2: float = road.zs[bi]
			var bx2: float = road.xs[bi + 1] - ax2
			var bz2: float = road.zs[bi + 1] - az2
			var l: float = sqrt(bx2 * bx2 + bz2 * bz2)
			var sv: float = river.s[bj] + (river.s[bj + 1] - river.s[bj]) * bu
			var b: Bridge = Bridge.new()
			b.x = ax2 + bx2 * bt
			b.z = az2 + bz2 * bt
			b.dx = bx2 / l
			b.dz = bz2 / l
			b.half_len = river.half_w * 1.25 + 1.8
			b.half_wid = road.half_w + 0.15
			b.deck_y = river_level(river, sv) + 0.34
			b.road_id = road_id
			bridges.append(b)
			return


const CHUNK_SEG: int = 32


## Bounding boxes (x0, z0, x1, z1) of runs of CHUNK_SEG segments of a polyline.
static func _chunk_boxes(p: Polyline) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	var nseg: int = p.xs.size() - 1
	var c: int = 0
	while c * CHUNK_SEG < nseg:
		var x0: float = INF
		var z0: float = INF
		var x1: float = -INF
		var z1: float = -INF
		for k: int in range(c * CHUNK_SEG, mini((c + 1) * CHUNK_SEG, nseg) + 1):
			x0 = minf(x0, p.xs[k])
			x1 = maxf(x1, p.xs[k])
			z0 = minf(z0, p.zs[k])
			z1 = maxf(z1, p.zs[k])
		out.append_array([x0, z0, x1, z1])
		c += 1
	return out


func _hill(x: float, z: float) -> float:
	var h: float = 0.0
	for i: int in _hills_amp.size():
		var k: float = _hills_k[i]
		h += _hills_amp[i] * (ValueNoise.noise2(x * k + float(i) * 17.3, z * k - float(i) * 9.1, _seed + i) * 2.0 - 1.0)
	return h


## Height + surface type at a point: writes out_h, out_path, out_wet.
func sample(x: float, z: float) -> void:
	var hm: float = _hm_at(x, z)
	_analytic = is_nan(hm)
	_sample(x, z)
	if not _analytic:
		out_h = hm


## Analytic layout height wanted (pre-32 model; the water test and the bake read it).
var _analytic: bool = true


func _sample(x: float, z: float) -> void:
	var calm: float = 1.0
	var fi: int = 0
	while fi < _flats.size():
		var fx: float = x - _flats[fi]
		var fz: float = z - _flats[fi + 1]
		var d: float = sqrt(fx * fx + fz * fz)
		var fr: float = _flats[fi + 2]
		calm *= 1.0 - 0.9 * (1.0 - ValueNoise.smoothstep_js(fr * 0.35, fr * 1.6, d))
		fi += 3
	var n_ponds: int = _pond_t.size()
	for pi: int in n_ponds:
		var dx: float = x - _ponds[pi * 5]
		var dz: float = z - _ponds[pi * 5 + 1]
		var d: float = sqrt(dx * dx + dz * dz)
		var t: float = d / _pond_r(pi, atan2(dz, dx))
		_pond_t[pi] = t
		calm *= 1.0 - 0.97 * (1.0 - ValueNoise.smoothstep_js(1.2, 2.7, t))
	var nr: Nearest = _road_idx.nearest(x, z, _nr)
	var road: Polyline = roads[nr.poly] if nr.poly >= 0 else null
	if road != null:
		calm *= 1.0 - 0.5 * (1.0 - ValueNoise.smoothstep_js(road.half_w, road.half_w + 5.0, nr.d))
	var h: float = _hill(x, z) * calm if _analytic else 0.0
	# Cliffs (Aşama 27): rock mass height with a rough broken top, scaled by the cliff factor.
	if not cliffs.is_empty() and _analytic:
		for c: Dictionary in cliffs:
			var bb: PackedFloat64Array = c["bounds"]
			if x < bb[0] or z < bb[1] or x > bb[2] or z > bb[3]:
				continue
			var f: float = cliff_f(x, z)
			if f > 0.0:
				var rough: float = ValueNoise.noise2(x * 0.45, z * 0.45, int(c["seed"]) + 3)
				h += float(c["h"]) * f * (0.88 + 0.24 * rough)
			break
	var path: float = 0.0
	var wet: float = 0.0

	var nv: Nearest = _river_idx.nearest(x, z, _nv)
	var river_d: float = INF
	var river_half: float = 0.0
	if nv.poly >= 0:
		var river: Polyline = rivers[nv.poly]
		var w: float = river.half_w
		river_d = nv.d
		river_half = w
		var wl: float = river_level(river, nv.s)
		var rb: float = 1.0 - ValueNoise.smoothstep_js(w * 1.2, w * 1.2 + BANK_BLEND, nv.d)
		h += (wl + 0.18 - h) * rb
		h -= 0.62 * (1.0 - ValueNoise.smoothstep_js(w * 0.5, w * 1.25, nv.d))
		wet = 1.0 - ValueNoise.smoothstep_js(w * 1.0, w * 2.0, nv.d)

	for i: int in n_ponds:
		var t: float = _pond_t[i]
		h -= 0.95 * (1.0 - ValueNoise.smoothstep_js(0.5, 1.12, t))
		wet = maxf(wet, 1.0 - ValueNoise.smoothstep_js(0.95, 1.5, t))

	out_road_d = 9.0
	out_road_s = 0.0
	out_road_lat = 99.0
	if road != null:
		out_road_d = minf(9.0, nr.d / maxf(0.01, road.half_w))
		out_road_s = nr.s
		out_road_lat = nr.d * nr.side
		path = 1.0 - ValueNoise.smoothstep_js(road.half_w * 0.72, road.half_w * 1.2, nr.d)
		if river_d < INF:
			path *= ValueNoise.smoothstep_js(river_half * 1.3, river_half * 1.9, river_d)

	for b: Bridge in bridges:
		var rx: float = x - b.x
		var rz: float = z - b.z
		var u: float = absf(rx * b.dx + rz * b.dz)
		var v: float = absf(-rx * b.dz + rz * b.dx)
		if u > b.half_len + 1.6 or v > b.half_wid + 0.5:
			continue
		var k: float = (1.0 - ValueNoise.smoothstep_js(b.half_len, b.half_len + 1.6, u)) * (1.0 - ValueNoise.smoothstep_js(b.half_wid, b.half_wid + 0.5, v))
		if k > 0.0:
			h += (b.deck_y - h) * k

	out_h = h
	out_path = path
	out_wet = wet


func height_at(x: float, z: float) -> float:
	var hm: float = _hm_at(x, z)
	if not is_nan(hm):
		return hm
	_analytic = true
	_sample(x, z)
	return out_h


## Pre-32 analytic height (layout reference: water depth test, bake input).
## Görev 20e (stats): analytic samples taken (GOLEM_SIM_SLOW).
var analytic_calls: int = 0


func analytic_height_at(x: float, z: float) -> float:
	analytic_calls += 1
	_analytic = true
	_sample(x, z)
	return out_h


## Corner heights on the 1 u grid (the ground mesh resolution), each sampled once (port: render-only y).
var _hgrid: Dictionary = {}
var _hcorner: Dictionary = {}


## Bilinear height from the cached 1 u grid: cheap, close to the drawn ground; for entity y only (render).
## One dictionary entry per cell holds its 4 corners (each corner sampled exactly with height_at).
func height_grid(x: float, z: float) -> float:
	var fx: float = floorf(x)
	var fz: float = floorf(z)
	var ix: int = int(fx)
	var iz: int = int(fz)
	var key: int = (ix + 32768) * 65536 + (iz + 32768)
	var c: Variant = _hgrid.get(key)
	if c == null:
		c = PackedFloat64Array([_corner(ix, iz), _corner(ix + 1, iz), _corner(ix, iz + 1), _corner(ix + 1, iz + 1)])
		_hgrid[key] = c
	var h: PackedFloat64Array = c
	var tx: float = x - fx
	var tz: float = z - fz
	return lerpf(lerpf(h[0], h[1], tx), lerpf(h[2], h[3], tx), tz)


## Exact height at a grid corner, sampled once (shared by the 4 cells around it).
func _corner(ix: int, iz: int) -> float:
	var key: int = (ix + 32768) * 65536 + (iz + 32768)
	var h: Variant = _hcorner.get(key)
	if h == null:
		h = height_at(float(ix), float(iz))
		_hcorner[key] = h
	return h


## Render only: how far the ground mesh is sunk under a bridge deck.
func deck_dip(x: float, z: float) -> float:
	var dip: float = 0.0
	for b: Bridge in bridges:
		var rx: float = x - b.x
		var rz: float = z - b.z
		var u: float = absf(rx * b.dx + rz * b.dz)
		var v: float = absf(-rx * b.dz + rz * b.dx)
		if u > b.half_len + 1.6 or v > b.half_wid + 0.5:
			continue
		var k: float = (1.0 - ValueNoise.smoothstep_js(b.half_len - 0.4, b.half_len + 1.0, u)) * (1.0 - ValueNoise.smoothstep_js(b.half_wid - 0.2, b.half_wid + 0.5, v))
		dip = maxf(dip, k)
	return dip * 0.55


## Distance to the nearest road centre line, INF when none in reach; road_half_w() is that road's half width.
var _rd_half: float = 0.0


func road_d(x: float, z: float) -> float:
	var nr: Nearest = _road_idx.nearest(x, z, _nr)
	if nr.poly < 0:
		_rd_half = 0.0
		return INF
	_rd_half = roads[nr.poly].half_w
	return nr.d


## Half width of the road found by the last road_d() call.
func road_half_w() -> float:
	return _rd_half


## Water surface height at a point, or -INF on dry land.
func water_surface_at(x: float, z: float) -> float:
	for pi: int in _pond_t.size():
		var dx: float = x - _ponds[pi * 5]
		var dz: float = z - _ponds[pi * 5 + 1]
		if sqrt(dx * dx + dz * dz) < _pond_r(pi, atan2(dz, dx)) * 1.02:
			return _ponds[pi * 5 + 4]
	var nv: Nearest = _river_idx.nearest(x, z, _nv)
	if nv.poly >= 0 and nv.d < rivers[nv.poly].half_w * 1.0:
		return river_level(rivers[nv.poly], nv.s) - 0.04
	return -INF


## True where the water is deeper than `depth` (river and pond are not walkable).
func is_water(x: float, z: float, depth: float = 0.05) -> bool:
	var w: float = water_surface_at(x, z)
	if w == -INF:
		return false
	# Aşama 32: against the analytic layout height (the bake keeps it at the water), so the walkable mask is exact.
	return w - analytic_height_at(x, z) > depth


## Near open water (keeps scatter off it).
func near_water(x: float, z: float, margin: float) -> bool:
	for pi: int in _pond_t.size():
		var dx: float = x - _ponds[pi * 5]
		var dz: float = z - _ponds[pi * 5 + 1]
		if sqrt(dx * dx + dz * dz) < _pond_r(pi, atan2(dz, dx)) * 1.12 + margin:
			return true
	var nv: Nearest = _river_idx.nearest(x, z, _nv)
	return nv.poly >= 0 and nv.d < rivers[nv.poly].half_w * 1.15 + margin


## Görev 20e: keep the sim's height and cliff tiles of `keys` cached under `owner` (the ring warmed ahead).
func keep_tiles(owner: String, keys: PackedInt64Array) -> void:
	if _hp != null:
		_hp.store.set_resident(owner, keys)
	if _cstore != null:
		_cstore.set_resident(owner, keys)


## Görev 13: read the height and cliff tiles of these region cells now (the sim when cells become resident), so the
## first lookups there do not pay for the read. Same values either way.
func warm(keys: PackedInt64Array) -> void:
	for k: int in keys:
		var x: float = (float(WorldSpace.key_x(k)) + 0.5) * region_size
		var z: float = (float(WorldSpace.key_z(k)) + 0.5) * region_size
		_hm_at(x, z)
		is_cliff(x, z)
