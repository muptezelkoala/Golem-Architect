class_name StaticGrid
extends RefCounted
## Static collision for the simulation, port of src/sim/collision.ts StaticGrid (uniform grid over circles/boxes).
## Görev 14: shapes can be added / removed per region (add_set / remove_set). Every grid cell list stays sorted by
## (kind, uid): circles before boxes, then the shape's stable uid (whole-world colliders: their index; region
## content: RegionGen uid from the world seed's cell key + local index). So the lists, and with them push / contact
## results, are the same whatever order regions were loaded or unloaded in; a whole-world grid gives exactly the old
## lists (circles in index order, then boxes in index order).

const CELL: float = 8.0
const MAX_BODY: float = 1.5

var circles: PackedFloat64Array
var boxes: PackedFloat64Array
var _cells: Dictionary = {}
## Görev 14: stable uid per circle / box slot, free slots (removed shapes), live count.
var _cuid: PackedInt64Array = PackedInt64Array()
var _buid: PackedInt64Array = PackedInt64Array()
var _cfree: PackedInt32Array = PackedInt32Array()
var _bfree: PackedInt32Array = PackedInt32Array()
var _live: int = 0
var px: float = 0.0
var pz: float = 0.0
var _nx: float = 0.0
var _nz: float = 0.0
## contact() output.
var cnx: float = 0.0
var cnz: float = 0.0
var ccx: float = 0.0
var ccz: float = 0.0
var c_circle: bool = false
var side: float = 1.0
var edge: float = 0.0


static func _key(cx: int, cz: int) -> int:
	return (cx + 1024) * 4096 + (cz + 1024)


func _init(c: Colliders) -> void:
	circles = PackedFloat64Array()
	boxes = PackedFloat64Array()
	var cu: PackedInt64Array = PackedInt64Array()
	var bu: PackedInt64Array = PackedInt64Array()
	for i: int in c.circles.size() / 3:
		cu.append(i)
	for i: int in c.boxes.size() / 6:
		bu.append(i)
	add_set(c.circles, cu, c.boxes, bu)


func count() -> int:
	return _live


## Görev 14: add shapes (circles x, z, r; boxes x, z, hw, hd, c, s) with their stable uids. Returns the handle for
## remove_set: PackedInt32Array of grid ids.
func add_set(cs: PackedFloat64Array, cuids: PackedInt64Array, bs: PackedFloat64Array, buids: PackedInt64Array) -> PackedInt32Array:
	var ids: PackedInt32Array = PackedInt32Array()
	for k: int in cuids.size():
		var slot: int
		if not _cfree.is_empty():
			slot = _cfree[_cfree.size() - 1]
			_cfree.remove_at(_cfree.size() - 1)
		else:
			slot = _cuid.size()
			_cuid.append(0)
			circles.resize(circles.size() + 3)
		var i: int = slot * 3
		for q: int in 3:
			circles[i + q] = cs[k * 3 + q]
		_cuid[slot] = cuids[k]
		ids.append(slot * 2)
		_bounds(slot * 2, true)
	for k: int in buids.size():
		var slot: int
		if not _bfree.is_empty():
			slot = _bfree[_bfree.size() - 1]
			_bfree.remove_at(_bfree.size() - 1)
		else:
			slot = _buid.size()
			_buid.append(0)
			boxes.resize(boxes.size() + 6)
		var i: int = slot * 6
		for q: int in 6:
			boxes[i + q] = bs[k * 6 + q]
		_buid[slot] = buids[k]
		ids.append(slot * 2 + 1)
		_bounds(slot * 2 + 1, true)
	_live += ids.size()
	return ids


## Görev 14: remove the shapes of an add_set handle (their slots are reused by later adds).
func remove_set(ids: PackedInt32Array) -> void:
	for id: int in ids:
		_bounds(id, false)
		if (id & 1) == 0:
			_cfree.append(id >> 1)
		else:
			_bfree.append(id >> 1)
	_live -= ids.size()
	# lowest slots first next time (deterministic, compact)
	_cfree.sort()
	_cfree.reverse()
	_bfree.sort()
	_bfree.reverse()


## Insert (add) or erase a shape id in the grid cells its bounds touch.
func _bounds(id: int, add: bool) -> void:
	if (id & 1) == 0:
		var i: int = (id >> 1) * 3
		var r: float = circles[i + 2]
		_cells_of(id, circles[i] - r, circles[i + 1] - r, circles[i] + r, circles[i + 1] + r, add)
	else:
		var i: int = (id >> 1) * 6
		var ex: float = absf(boxes[i + 4]) * boxes[i + 2] + absf(boxes[i + 5]) * boxes[i + 3]
		var ez: float = absf(boxes[i + 5]) * boxes[i + 2] + absf(boxes[i + 4]) * boxes[i + 3]
		_cells_of(id, boxes[i] - ex, boxes[i + 1] - ez, boxes[i] + ex, boxes[i + 1] + ez, add)


## Sort order of a grid id: circles before boxes, then uid.
func _before(a: int, b: int) -> bool:
	if (a & 1) != (b & 1):
		return (a & 1) == 0
	var ua: int = _cuid[a >> 1] if (a & 1) == 0 else _buid[a >> 1]
	var ub: int = _cuid[b >> 1] if (b & 1) == 0 else _buid[b >> 1]
	return ua < ub


func _cells_of(id: int, x0: float, z0: float, x1: float, z1: float, add: bool) -> void:
	for cx: int in range(floori((x0 - MAX_BODY) / CELL), floori((x1 + MAX_BODY) / CELL) + 1):
		for cz: int in range(floori((z0 - MAX_BODY) / CELL), floori((z1 + MAX_BODY) / CELL) + 1):
			var k: int = _key(cx, cz)
			var l: PackedInt32Array = _cells.get(k, PackedInt32Array())
			if add:
				var at: int = l.size()
				while at > 0 and _before(id, l[at - 1]):
					at -= 1
				l.insert(at, id)
				_cells[k] = l
			else:
				l.remove_at(l.find(id))
				if l.is_empty():
					_cells.erase(k)
				else:
					_cells[k] = l


func _list(x: float, z: float) -> PackedInt32Array:
	return _cells.get(_key(floori(x / CELL), floori(z / CELL)), PackedInt32Array())


## Body of radius r at (x, z) overlaps something.
func hits(x: float, z: float, r: float) -> bool:
	for id: int in _list(x, z):
		if _depth(id, x, z, r) > 0.0:
			return true
	return false


func _depth(id: int, x: float, z: float, r: float) -> float:
	if (id & 1) == 0:
		var i: int = (id >> 1) * 3
		var dx: float = x - circles[i]
		var dz: float = z - circles[i + 1]
		var m: float = r + circles[i + 2]
		var d2: float = dx * dx + dz * dz
		if d2 >= m * m:
			return 0.0
		var d: float = sqrt(d2)
		if d > 1e-6:
			_nx = dx / d
			_nz = dz / d
		else:
			_nx = 1.0
			_nz = 0.0
		return m - d
	var j: int = (id >> 1) * 6
	var cs: float = boxes[j + 4]
	var sn: float = boxes[j + 5]
	var bx: float = x - boxes[j]
	var bz: float = z - boxes[j + 1]
	var lx: float = bx * cs + bz * sn
	var lz: float = -bx * sn + bz * cs
	var hw: float = boxes[j + 2]
	var hd: float = boxes[j + 3]
	var qx: float = clampf(lx, -hw, hw)
	var qz: float = clampf(lz, -hd, hd)
	var ex: float = lx - qx
	var ez: float = lz - qz
	var e2: float = ex * ex + ez * ez
	if e2 >= r * r:
		return 0.0
	var ux: float
	var uz: float
	var depth: float
	if e2 > 1e-10:
		var dd: float = sqrt(e2)
		ux = ex / dd
		uz = ez / dd
		depth = r - dd
	else:
		var ox: float = hw - absf(lx)
		var oz: float = hd - absf(lz)
		if ox < oz:
			ux = -1.0 if lx < 0.0 else 1.0
			uz = 0.0
			depth = ox + r
		else:
			ux = 0.0
			uz = -1.0 if lz < 0.0 else 1.0
			depth = oz + r
	_nx = ux * cs - uz * sn
	_nz = ux * sn + uz * cs
	return depth


## Deepest contact at (x, z): normal (cnx, cnz), shape centre, circle or box, side and edge (slide assist).
func contact(x: float, z: float, r: float) -> bool:
	var best: float = 0.0
	var best_id: int = -1
	for id: int in _list(x, z):
		var d: float = _depth(id, x, z, r)
		if d > best:
			best = d
			best_id = id
			cnx = _nx
			cnz = _nz
	if best_id < 0:
		return false
	c_circle = (best_id & 1) == 0
	var i: int = (best_id >> 1) * (3 if c_circle else 6)
	var src: PackedFloat64Array = circles if c_circle else boxes
	ccx = src[i]
	ccz = src[i + 1]
	var along: float = -cnz * (x - ccx) + cnx * (z - ccz)
	side = -1.0 if along < -1e-3 else 1.0
	if c_circle:
		edge = src[i + 2]
	else:
		var cs: float = src[i + 4]
		var sn: float = src[i + 5]
		var dx: float = x - ccx
		var dz: float = z - ccz
		var lx: float = dx * cs + dz * sn
		var lz: float = -dx * sn + dz * cs
		var ux: float = cnx * cs + cnz * sn
		var uz: float = -cnx * sn + cnz * cs
		edge = maxf(0.0, src[i + 3] - absf(lz)) if absf(ux) >= absf(uz) else maxf(0.0, src[i + 2] - absf(lx))
	return true


## Push a body out of every overlap (3 passes); result in (px, pz). True when it moved.
func push(x: float, z: float, r: float) -> bool:
	px = x
	pz = z
	var list: PackedInt32Array = _list(x, z)
	if list.is_empty():
		return false
	var moved: bool = false
	for pass_i: int in 3:
		var any: bool = false
		for id: int in list:
			var d: float = _depth(id, px, pz, r)
			if d > 0.0:
				px += _nx * d
				pz += _nz * d
				any = true
				moved = true
		if not any:
			break
	return moved
