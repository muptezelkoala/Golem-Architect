class_name StaticGrid
extends RefCounted
## Static collision for the simulation, port of src/sim/collision.ts StaticGrid (uniform grid over circles/boxes).

const CELL: float = 8.0
const MAX_BODY: float = 1.5

var circles: PackedFloat64Array
var boxes: PackedFloat64Array
var _cells: Dictionary = {}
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
	circles = c.circles
	boxes = c.boxes
	var i: int = 0
	while i < circles.size():
		var r: float = circles[i + 2]
		_insert((i / 3) * 2, circles[i] - r, circles[i + 1] - r, circles[i] + r, circles[i + 1] + r)
		i += 3
	i = 0
	while i < boxes.size():
		var ex: float = absf(boxes[i + 4]) * boxes[i + 2] + absf(boxes[i + 5]) * boxes[i + 3]
		var ez: float = absf(boxes[i + 5]) * boxes[i + 2] + absf(boxes[i + 4]) * boxes[i + 3]
		_insert((i / 6) * 2 + 1, boxes[i] - ex, boxes[i + 1] - ez, boxes[i] + ex, boxes[i + 1] + ez)
		i += 6


func count() -> int:
	return circles.size() / 3 + boxes.size() / 6


func _insert(id: int, x0: float, z0: float, x1: float, z1: float) -> void:
	for cx: int in range(floori((x0 - MAX_BODY) / CELL), floori((x1 + MAX_BODY) / CELL) + 1):
		for cz: int in range(floori((z0 - MAX_BODY) / CELL), floori((z1 + MAX_BODY) / CELL) + 1):
			var k: int = _key(cx, cz)
			if not _cells.has(k):
				_cells[k] = PackedInt32Array()
			var l: PackedInt32Array = _cells[k]
			l.append(id)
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
