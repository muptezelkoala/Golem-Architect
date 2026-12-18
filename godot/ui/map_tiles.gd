class_name MapTiles
extends RefCounted
## Görev 16 tiled world map: a quadtree of PX x PX terrain pictures (hill-shaded ground, water, roads: the colours of
## the old single map image). Level L tiles cover BASE_M * 2^L m (level 0 = 1 m per pixel); the top level covers the
## whole world in one tile. The map asks for the tiles of the visible rect at the level of its zoom (plus the top
## level as the always-ready backdrop); missing tiles are drawn row by row within a time budget per frame and the
## coarser cached ones show meanwhile. At most MAX_TILES pictures are kept (LRU): memory does not depend on the world
## size. Reads its own Terrain instance (main thread; the sim has its own).

const PX: int = 128
const BASE_M: float = 128.0
const MAX_TILES: int = 96
const LO: Color = Color("#262a22")
const HI: Color = Color("#4c4c40")
const WATER: Color = Color("#1d2c3a")
const ROAD: Color = Color("#6e624e")

var terrain: Terrain
var half: float = 150.0
var levels: int = 1
var _tex: Dictionary = {}
var _used: Dictionary = {}
var _clock: int = 0
var _queue: Array = []
## Tile being drawn: {key, img, hs, row}
var _job: Dictionary = {}
## Stats (tests): tiles made, evicted, peak kept.
var made: int = 0
var evicted: int = 0
var peak: int = 0


static func create(p_terrain: Terrain, p_half: float) -> MapTiles:
	var m: MapTiles = MapTiles.new()
	m.terrain = p_terrain
	m.half = p_half
	m.levels = maxi(1, int(ceil(log(maxf(p_half * 2.0, BASE_M) / BASE_M) / log(2.0))) + 1)
	return m


static func tile_m(level: int) -> float:
	return BASE_M * pow(2.0, float(level))


## Level whose texel is about one screen pixel at `zoom` (screen px per metre).
func level_for(zoom: float) -> int:
	return clampi(int(round(log(1.0 / maxf(zoom, 1e-6)) / log(2.0))), 0, levels - 1)


static func key(level: int, tx: int, tz: int) -> Vector3i:
	return Vector3i(level, tx, tz)


## Tiles of `level` touching the world rect (x0, z0, x1, z1), nearest to its centre first.
func visible(level: int, r: Rect2) -> Array[Vector3i]:
	var tm: float = tile_m(level)
	var n: int = int(ceil(half * 2.0 / tm))
	var out: Array[Vector3i] = []
	var c: Vector2 = r.get_center()
	var tx0: int = clampi(floori((r.position.x + half) / tm), 0, n - 1)
	var tx1: int = clampi(floori((r.end.x + half) / tm), 0, n - 1)
	var tz0: int = clampi(floori((r.position.y + half) / tm), 0, n - 1)
	var tz1: int = clampi(floori((r.end.y + half) / tm), 0, n - 1)
	var dist: Array = []
	for tz: int in range(tz0, tz1 + 1):
		for tx: int in range(tx0, tx1 + 1):
			var mid: Vector2 = Vector2(-half + (float(tx) + 0.5) * tm, -half + (float(tz) + 0.5) * tm)
			dist.append([mid.distance_squared_to(c), tx, tz])
	dist.sort()
	for d: Array in dist:
		out.append(key(level, int(d[1]), int(d[2])))
	return out


func texture(k: Vector3i) -> ImageTexture:
	var t: ImageTexture = _tex.get(k)
	if t != null:
		_clock += 1
		_used[k] = _clock
	return t


func origin(k: Vector3i) -> Vector2:
	var tm: float = tile_m(k.x)
	return Vector2(-half + float(k.y) * tm, -half + float(k.z) * tm)


## Want these tiles (in order); draw for at most budget_usec. True when a tile was finished (redraw).
func update(want: Array[Vector3i], budget_usec: int) -> bool:
	_queue = []
	for k: Vector3i in want:
		if not _tex.has(k):
			_queue.append(k)
	if not _job.is_empty() and not _queue.has(_job["key"]):
		_job = {}
	var t0: int = Time.get_ticks_usec()
	var done: bool = false
	while Time.get_ticks_usec() - t0 < budget_usec:
		if _job.is_empty():
			while not _queue.is_empty() and _tex.has(_queue[0]):
				_queue.pop_front()
			if _queue.is_empty():
				break
			_start(_queue.pop_front())
		if _step():
			done = true
	return done


func _start(k: Vector3i) -> void:
	var hs: PackedFloat32Array = PackedFloat32Array()
	hs.resize((PX + 2) * (PX + 2))
	_job = {"key": k, "img": Image.create_empty(PX, PX, false, Image.FORMAT_RGBA8), "hs": hs, "row": 0}


## One row of the current job (heights with a 1 px margin first, then colours); true when the tile is finished.
func _step() -> bool:
	var k: Vector3i = _job["key"]
	var o: Vector2 = origin(k)
	var st: float = tile_m(k.x) / float(PX)
	var hs: PackedFloat32Array = _job["hs"]
	var row: int = _job["row"]
	var w: int = PX + 2
	if row < w:
		var z: float = o.y + (float(row - 1) + 0.5) * st
		for i: int in w:
			var x: float = o.x + (float(i - 1) + 0.5) * st
			var h: float = terrain.height_at(clampf(x, -half, half), clampf(z, -half, half))
			hs[row * w + i] = h if not is_nan(h) else 0.0
	else:
		var j: int = row - w
		var img: Image = _job["img"]
		var z2: float = o.y + (float(j) + 0.5) * st
		for i: int in PX:
			var x2: float = o.x + (float(i) + 0.5) * st
			if absf(x2) > half or absf(z2) > half:
				img.set_pixel(i, j, Color(0, 0, 0, 0))
				continue
			var c: Color
			if terrain.is_water(x2, z2, 0.02):
				c = WATER
			else:
				var hc: float = hs[(j + 1) * w + i + 1]
				var hx: float = hs[(j + 1) * w + i + 2] - hs[(j + 1) * w + i]
				var hz: float = hs[(j + 2) * w + i + 1] - hs[j * w + i + 1]
				# same shading as the old map image at its texel size (the slope term scales with the step)
				var shade: float = clampf(0.5 - (hx + hz) * 0.6 / maxf(st * 2.0, 0.5), 0.15, 0.9)
				c = LO.lerp(HI, clampf(hc / 6.0 + 0.3, 0.0, 1.0)) * (0.7 + shade * 0.6)
				if terrain.road_d(x2, z2) < terrain.road_half_w() * 0.9:
					c = ROAD
			c.a = 1.0
			img.set_pixel(i, j, c)
	_job["row"] = row + 1
	if row + 1 < w + PX:
		return false
	var tex: ImageTexture = ImageTexture.create_from_image(_job["img"])
	_tex[k] = tex
	_clock += 1
	_used[k] = _clock
	made += 1
	_job = {}
	while _tex.size() > MAX_TILES:
		var old: Vector3i = k
		var oc: int = 0x7FFFFFFFFFFF
		for q: Vector3i in _tex:
			if int(_used[q]) < oc:
				oc = int(_used[q])
				old = q
		_tex.erase(old)
		_used.erase(old)
		evicted += 1
	peak = maxi(peak, _tex.size())
	return true


func cached_count() -> int:
	return _tex.size()


## Bytes of the kept pictures (RGBA8, no mipmaps).
func bytes() -> int:
	return _tex.size() * PX * PX * 4
