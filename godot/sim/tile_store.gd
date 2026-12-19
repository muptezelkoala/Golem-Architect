class_name TileStore
extends RefCounted
## Görev 13: shared, thread-safe cache of per-region-cell terrain tiles (height, splat planes, cliff bits). The sim,
## the render chunk worker and the main thread read through it; one Mutex guards the table. A tile is produced by
## the store's loader (a TilePack file read or a computation) the first time it is asked for, on the asking thread,
## so a value never depends on when (or whether) a prefetch ran: loading only costs time. Tile data are immutable
## packed arrays: a holder keeps a valid copy after eviction.
## Eviction: owners declare their resident cell keys (set_resident; the sim from RegionResidency); a tile no owner
## keeps resident stays only as one of the `extra` most recently used ones (A* windows, render margins).

static var _reg_mutex: Mutex = Mutex.new()
static var _stores: Dictionary = {}

var name: String = ""
var extra: int = 8
## Callable(key: int, ctx: Object) -> Variant (PackedFloat32Array / PackedByteArray; empty = failed).
var loader: Callable
var _mutex: Mutex = Mutex.new()
var _tiles: Dictionary = {}
var _bytes: Dictionary = {}
var _owners: Dictionary = {}
var _clock: int = 0
var _used: Dictionary = {}
## Stats (tests, logs): tiles produced, evicted, peak resident bytes.
var loads: int = 0
var unloads: int = 0
var peak_bytes: int = 0


## The store registered under `p_name` (created with `p_loader` on first use; later calls return the same store).
static func named(p_name: String, p_loader: Callable) -> TileStore:
	_reg_mutex.lock()
	var s: TileStore = _stores.get(p_name)
	if s == null:
		s = TileStore.new()
		s.name = p_name
		s.loader = p_loader
		_stores[p_name] = s
	_reg_mutex.unlock()
	return s


static func all() -> Array:
	_reg_mutex.lock()
	var out: Array = _stores.values()
	_reg_mutex.unlock()
	return out


## Same resident set for every store (the sim's region cells).
static func set_resident_all(owner: String, keys: PackedInt64Array) -> void:
	for s: TileStore in all():
		s.set_resident(owner, keys)


## Drop every store (tests; a new world definition).
static func reset_all() -> void:
	_reg_mutex.lock()
	_stores.clear()
	_reg_mutex.unlock()


## Tile `key`, loading it now when absent (ctx: passed to the loader, e.g. the calling Terrain).
func get_tile(key: int, ctx: Object = null) -> Variant:
	_mutex.lock()
	_clock += 1
	var t: Variant = _tiles.get(key)
	if t == null:
		# Görev 20e: read outside the lock (a worker warming the next ring must not stall the sim's lookups);
		# two threads loading the same tile get the same values, the first one stored is kept.
		_mutex.unlock()
		var got: Variant = loader.call(key, ctx)
		_mutex.lock()
		_clock += 1
		t = _tiles.get(key)
		if t == null:
			t = got
			_tiles[key] = t
			var b: int = _size_of(t)
			_bytes[key] = b
			loads += 1
			peak_bytes = maxi(peak_bytes, _total())
			_used[key] = _clock
			_trim()
	_used[key] = _clock
	_mutex.unlock()
	return t


func set_resident(owner: String, keys: PackedInt64Array) -> void:
	_mutex.lock()
	var d: Dictionary = {}
	for k: int in keys:
		d[k] = true
	_owners[owner] = d
	_trim()
	_mutex.unlock()


func resident_bytes() -> int:
	_mutex.lock()
	var b: int = _total()
	_mutex.unlock()
	return b


func tile_count() -> int:
	_mutex.lock()
	var n: int = _tiles.size()
	_mutex.unlock()
	return n


func has_tile(key: int) -> bool:
	_mutex.lock()
	var h: bool = _tiles.has(key)
	_mutex.unlock()
	return h


func _kept(key: int) -> bool:
	for o: Dictionary in _owners.values():
		if o.has(key):
			return true
	return false


## Evict tiles no owner keeps, beyond the `extra` most recently used (caller holds the mutex).
func _trim() -> void:
	var loose: Array = []
	for k: int in _tiles.keys():
		if not _kept(k):
			loose.append(k)
	if loose.size() <= extra:
		return
	loose.sort_custom(func(a: int, b: int) -> bool: return int(_used.get(a, 0)) < int(_used.get(b, 0)))
	for i: int in loose.size() - extra:
		var k: int = loose[i]
		_tiles.erase(k)
		_bytes.erase(k)
		_used.erase(k)
		unloads += 1


func _total() -> int:
	var b: int = 0
	for v: int in _bytes.values():
		b += v
	return b


static func _size_of(t: Variant) -> int:
	if t is PackedFloat32Array:
		return (t as PackedFloat32Array).size() * 4
	if t is PackedByteArray:
		return (t as PackedByteArray).size()
	return 0
