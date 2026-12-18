class_name TilePack
extends RefCounted
## Görev 13: a baked terrain grid (height.bin / splat.bin layout: n x n samples, cell m, origin org) cut into region
## tiles (tools/terrain/tile.gd). One file: header, index, then one zstd blob per region cell. A tile holds the
## (S + 1)^2 samples from the cell's first grid line to the next cell's first line (one shared row / column), so a
## bilinear lookup always finds its four samples in one tile and reads exactly the numbers of the whole grid.
## Samples of a tile outside the source grid are 0 (never read: lookups bound-check against the whole grid).
## Header (little endian): "GTP1", int32 version 1, kind (0 float32 x1, 1 RGBA8 x planes), planes, n, float cell,
## float org, float region, int32 S, o (grid index of world 0), c0, c1 (cell range, both axes); index per cell
## (z-major from c0): int64 offset, int32 packed size, int32 raw size; blobs.
## Görev 17: blobs past PART_MAX bytes go to part files PATH.1, PATH.2 ... (a git host's file size limit); the
## index offset is then part << PART_SHIFT | offset in that part (part 0 = this file, old packs unchanged).

const MAGIC: String = "GTP1"
const KIND_F32: int = 0
const KIND_RGBA8: int = 1
## Görev 17: one byte per sample (cliff bits: Terrain.write_cliff_pack; only the first S x S of a tile are used).
const KIND_U8: int = 2
const HEADER: int = 4 + 4 * 11
const PART_SHIFT: int = 40
const PART_MAX: int = 60 * 1024 * 1024

var path: String = ""
var kind: int = KIND_F32
var planes: int = 1
var n: int = 0
var cell: float = 0.5
var org: float = 0.0
var region: float = 128.0
var s: int = 256
var o: int = 0
var c0: int = 0
var c1: int = -1
var _index: PackedInt64Array = PackedInt64Array()
var _sizes: PackedInt32Array = PackedInt32Array()
var _raw: PackedInt32Array = PackedInt32Array()
var store: TileStore

static var _open_mutex: Mutex = Mutex.new()
static var _packs: Dictionary = {}


## The pack at `res_path` (header and index read once; tiles on demand through its TileStore), null if missing.
static func open(res_path: String) -> TilePack:
	_open_mutex.lock()
	var p: TilePack = _packs.get(res_path)
	if p == null and FileAccess.file_exists(res_path):
		p = TilePack.new()
		if p._read_header(res_path):
			_packs[res_path] = p
			p.store = TileStore.named("pack:" + res_path, p._load_tile)
		else:
			p = null
	_open_mutex.unlock()
	return p


static func forget_all() -> void:
	_open_mutex.lock()
	_packs.clear()
	_open_mutex.unlock()


func _read_header(res_path: String) -> bool:
	var f: FileAccess = FileAccess.open(res_path, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != MAGIC or f.get_32() != 1:
		push_error("tile pack: bad file " + res_path)
		return false
	path = res_path
	kind = f.get_32()
	planes = f.get_32()
	n = f.get_32()
	cell = f.get_float()
	org = f.get_float()
	region = f.get_float()
	s = f.get_32()
	o = _s32(f.get_32())  # Görev 17: negative for grids east / north of the origin (regional blocks)
	c0 = _s32(f.get_32())
	c1 = _s32(f.get_32())
	var count: int = (c1 - c0 + 1) * (c1 - c0 + 1)
	for i: int in count:
		_index.append(f.get_64())
		_sizes.append(f.get_32())
		_raw.append(f.get_32())
	f.close()
	return true


static func _s32(v: int) -> int:
	return v - 0x100000000 if v >= 0x80000000 else v


## Bytes of one tile sample (all planes).
func sample_bytes() -> int:
	if kind == KIND_U8:
		return 1
	return 4 if kind == KIND_F32 else 4 * planes


## Tile side in samples.
func side() -> int:
	return s + 1


## Region cell of a grid index (floor division; works below 0).
func cell_of(i: int) -> int:
	var r: int = i - o
	return (r - posmod(r, s)) / s


func key_of_index(ix: int, iz: int) -> int:
	return WorldSpace.cell_key(cell_of(ix), cell_of(iz))


## First grid index of cell c.
func first(c: int) -> int:
	return c * s + o


## Tile data for a cell key: PackedFloat32Array (height) or PackedByteArray (planes back to back); empty when the
## cell has no tile or the file is unreadable (the caller then treats the ground as unknown, not as flat).
func tile(key: int) -> Variant:
	return store.get_tile(key)


func _load_tile(key: int, _ctx: Object) -> Variant:
	var cx: int = WorldSpace.key_x(key)
	var cz: int = WorldSpace.key_z(key)
	var empty: Variant = PackedFloat32Array() if kind == KIND_F32 else PackedByteArray()
	if cx < c0 or cx > c1 or cz < c0 or cz > c1:
		return empty
	var i: int = (cz - c0) * (c1 - c0 + 1) + (cx - c0)
	var part: int = _index[i] >> PART_SHIFT
	var fp: String = path if part == 0 else "%s.%d" % [path, part]
	var f: FileAccess = FileAccess.open(fp, FileAccess.READ)
	if f == null:
		push_error("tile pack: cannot open " + fp)
		return empty
	f.seek(_index[i] & ((1 << PART_SHIFT) - 1))
	var packed: PackedByteArray = f.get_buffer(_sizes[i])
	f.close()
	var raw: PackedByteArray = packed.decompress(_raw[i], FileAccess.COMPRESSION_ZSTD)
	if raw.size() != _raw[i] or raw.size() != side() * side() * sample_bytes():
		push_error("tile pack: corrupt tile %d,%d in %s" % [cx, cz, path])
		return empty
	return raw.to_float32_array() if kind == KIND_F32 else raw


## Write a pack from a whole grid. data: PackedFloat32Array (n*n) for KIND_F32, or Array of p PackedByteArray planes
## (n*n*4 each) for KIND_RGBA8. The grid origin must sit on the 0.5-cell lattice of world 0 (o integer).
## tile_fn (optional, tests): Callable(cx, cz) -> PackedByteArray raw tile instead of cutting `data` (synthetic worlds).
static func write(out_path: String, p_kind: int, p_planes: int, p_n: int, p_cell: float, p_org: float, p_region: float, data: Variant, tile_fn: Callable = Callable()) -> String:
	var fo: float = -p_org / p_cell
	var ss: float = p_region / p_cell
	if absf(fo - roundf(fo)) > 1e-6 or absf(ss - roundf(ss)) > 1e-6:
		return "grid not aligned to the region lattice"
	var po: int = int(roundf(fo))
	var ps: int = int(roundf(ss))
	var pc0: int = floori((p_org) / p_region)
	var pc1: int = floori((p_org + float(p_n - 1) * p_cell - 0.0001) / p_region)
	var side_n: int = ps + 1
	var bps: int = 4 if p_kind == KIND_F32 else 4 * p_planes
	var count: int = (pc1 - pc0 + 1) * (pc1 - pc0 + 1)
	var blobs: Array[PackedByteArray] = []
	var raws: PackedInt32Array = PackedInt32Array()
	var dedup: Dictionary = {}
	for cz: int in range(pc0, pc1 + 1):
		for cx: int in range(pc0, pc1 + 1):
			var raw: PackedByteArray
			if tile_fn.is_valid():
				raw = tile_fn.call(cx, cz)
			else:
				raw = _cut(p_kind, p_planes, p_n, data, cx * ps + po, cz * ps + po, side_n)
			raws.append(raw.size())
			var h: int = hash(raw)
			if tile_fn.is_valid() and dedup.has(h):
				blobs.append(dedup[h])
				continue
			var z: PackedByteArray = raw.compress(FileAccess.COMPRESSION_ZSTD)
			dedup[h] = z
			blobs.append(z)
	var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		return "cannot write " + out_path
	f.store_buffer(MAGIC.to_ascii_buffer())
	for v: int in [1, p_kind, p_planes, p_n]:
		f.store_32(v)
	f.store_float(p_cell)
	f.store_float(p_org)
	f.store_float(p_region)
	for v: int in [ps, po, pc0 & 0xFFFFFFFF, pc1 & 0xFFFFFFFF]:
		f.store_32(v)
	var off: int = HEADER + count * 16
	var part: int = 0
	# Identical blobs (synthetic tests) share one copy in the file.
	var at: Dictionary = {}
	var parts: Array = [[]]
	for i: int in count:
		var b: PackedByteArray = blobs[i]
		var hk: int = hash(b)
		if not at.has(hk):
			if off + b.size() > PART_MAX and (parts[part] as Array).size() > 0:
				part += 1
				parts.append([])
				off = 0
			at[hk] = (part << PART_SHIFT) | off
			(parts[part] as Array).append(b)
			off += b.size()
		f.store_64(at[hk])
		f.store_32(b.size())
		f.store_32(raws[i])
	for b: PackedByteArray in parts[0]:
		f.store_buffer(b)
	f.close()
	for pi: int in range(1, parts.size()):
		var pf: FileAccess = FileAccess.open("%s.%d" % [out_path, pi], FileAccess.WRITE)
		if pf == null:
			return "cannot write %s.%d" % [out_path, pi]
		for b: PackedByteArray in parts[pi]:
			pf.store_buffer(b)
		pf.close()
	# a smaller rewrite must not leave a stale part behind
	var stale: int = parts.size()
	while FileAccess.file_exists("%s.%d" % [out_path, stale]):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("%s.%d" % [out_path, stale]))
		stale += 1
	return ""


static func _cut(p_kind: int, p_planes: int, p_n: int, data: Variant, i0: int, j0: int, side_n: int) -> PackedByteArray:
	if p_kind == KIND_F32:
		var src: PackedFloat32Array = data
		var t: PackedFloat32Array = PackedFloat32Array()
		t.resize(side_n * side_n)
		t.fill(0.0)
		for j: int in side_n:
			var gj: int = j0 + j
			if gj < 0 or gj >= p_n:
				continue
			for i: int in side_n:
				var gi: int = i0 + i
				if gi >= 0 and gi < p_n:
					t[j * side_n + i] = src[gj * p_n + gi]
		return t.to_byte_array()
	var out: PackedByteArray = PackedByteArray()
	for p: int in p_planes:
		var pl: PackedByteArray = (data as Array)[p]
		var t2: PackedByteArray = PackedByteArray()
		t2.resize(side_n * side_n * 4)
		t2.fill(0)
		for j: int in side_n:
			var gj: int = j0 + j
			if gj < 0 or gj >= p_n:
				continue
			var a: int = maxi(0, -i0)
			var b: int = mini(side_n, p_n - i0)
			if b <= a:
				continue
			var src_off: int = (gj * p_n + i0 + a) * 4
			var row: PackedByteArray = pl.slice(src_off, src_off + (b - a) * 4)
			for q: int in row.size():
				t2[(j * side_n + a) * 4 + q] = row[q]
		out.append_array(t2)
	return out
