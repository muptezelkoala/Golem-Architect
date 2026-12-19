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
## Görev 20e: region sets are cut into blocks of BLOCK m (by shape centre) for sliced add / remove.
const BLOCK: float = 32.0


## Görev 20e: a region set being added / removed in slices. Block state: 0 waiting to be added, 1 in the grid,
## 2 waiting to be removed, 3 gone (or never added).
class Pending:
	extends RefCounted
	var tag: int = 0
	var plan: Dictionary = {}
	var state: PackedByteArray = PackedByteArray()
	var ids: Array[PackedInt32Array] = []
	var left: int = 0
	var x0: int = 0
	var z0: int = 0
	var x1: int = 0
	var z1: int = 0

var circles: PackedFloat64Array
var boxes: PackedFloat64Array
var _cells: Dictionary = {}
## Görev 14: stable uid per circle / box slot, free slots (removed shapes), live count.
var _cuid: PackedInt64Array = PackedInt64Array()
var _buid: PackedInt64Array = PackedInt64Array()
var _cfree: PackedInt32Array = PackedInt32Array()
var _bfree: PackedInt32Array = PackedInt32Array()
var _live: int = 0
## Görev 20e: region sets by tag, and the ones with blocks still waiting (in queue order).
var _sets: Dictionary = {}
var _active: Array[Pending] = []
## Görev 20e (stats): blocks a query brought in / out on demand.
var touched: int = 0
var queries: int = 0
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
	var n: int = _live
	for s: Pending in _active:  # Görev 20e: as if every queued set were applied
		for b: int in s.state.size():
			if s.state[b] == 0:
				n += (s.plan["n"] as PackedInt32Array)[b]
			elif s.state[b] == 2:
				n -= (s.plan["n"] as PackedInt32Array)[b]
	return n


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
	var cx: int = floori(x / CELL)
	var cz: int = floori(z / CELL)
	queries += 1
	if not _active.is_empty():
		_touch(cx, cz)
	return _cells.get(_key(cx, cz), PackedInt32Array())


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


## Görev 20e: split a set (circles x, z, r; boxes x, z, hw, hd, c, s; stable uids) into BLOCK m blocks by shape
## centre, with the grid cells each block's shapes touch. Pure (worker threads build it ahead of the sim tick).
## {blocks: [[circles, cuids, boxes, buids], ..] (block key order), bx / bz: block centres, n: shapes per block,
## touch: grid cell key -> PackedInt32Array of blocks, rect: touched grid cell bounds [x0, z0, x1, z1]}.
static func plan(cs: PackedFloat64Array, cuids: PackedInt64Array, bs: PackedFloat64Array, buids: PackedInt64Array) -> Dictionary:
	var ci: Dictionary = {}
	var bi_: Dictionary = {}
	for k: int in cuids.size():
		var bk: int = _key(floori(cs[k * 3] / BLOCK), floori(cs[k * 3 + 1] / BLOCK))
		var l: PackedInt32Array = ci.get(bk, PackedInt32Array())
		l.append(k)
		ci[bk] = l
	for k: int in buids.size():
		var bk: int = _key(floori(bs[k * 6] / BLOCK), floori(bs[k * 6 + 1] / BLOCK))
		var l: PackedInt32Array = bi_.get(bk, PackedInt32Array())
		l.append(k)
		bi_[bk] = l
	var by: Dictionary = {}
	for bk: int in ci.keys() + bi_.keys():
		if by.has(bk):
			continue
		var c0: PackedFloat64Array = PackedFloat64Array()
		var u0: PackedInt64Array = PackedInt64Array()
		var b0: PackedFloat64Array = PackedFloat64Array()
		var v0: PackedInt64Array = PackedInt64Array()
		for k: int in ci.get(bk, PackedInt32Array()):
			c0.append_array(cs.slice(k * 3, k * 3 + 3))
			u0.append(cuids[k])
		for k: int in bi_.get(bk, PackedInt32Array()):
			b0.append_array(bs.slice(k * 6, k * 6 + 6))
			v0.append(buids[k])
		by[bk] = [c0, u0, b0, v0]
	var keys: Array = by.keys()
	keys.sort()
	var blocks: Array = []
	var bx: PackedFloat64Array = PackedFloat64Array()
	var bz: PackedFloat64Array = PackedFloat64Array()
	var n: PackedInt32Array = PackedInt32Array()
	var touch: Dictionary = {}
	var rect: PackedInt32Array = PackedInt32Array([0x7FFFFFFF, 0x7FFFFFFF, -0x7FFFFFFF, -0x7FFFFFFF])
	for bi: int in keys.size():
		var b: Array = by[keys[bi]]
		blocks.append(b)
		bx.append((float(int(keys[bi]) / 4096 - 1024) + 0.5) * BLOCK)
		bz.append((float(int(keys[bi]) % 4096 - 1024) + 0.5) * BLOCK)
		var c: PackedFloat64Array = b[0]
		var x: PackedFloat64Array = b[2]
		n.append((b[1] as PackedInt64Array).size() + (b[3] as PackedInt64Array).size())
		for k: int in (b[1] as PackedInt64Array).size():
			var r: float = c[k * 3 + 2]
			_plan_touch(touch, rect, bi, c[k * 3] - r, c[k * 3 + 1] - r, c[k * 3] + r, c[k * 3 + 1] + r)
		for k: int in (b[3] as PackedInt64Array).size():
			var i: int = k * 6
			var ex: float = absf(x[i + 4]) * x[i + 2] + absf(x[i + 5]) * x[i + 3]
			var ez: float = absf(x[i + 5]) * x[i + 2] + absf(x[i + 4]) * x[i + 3]
			_plan_touch(touch, rect, bi, x[i] - ex, x[i + 1] - ez, x[i] + ex, x[i + 1] + ez)
	return {"blocks": blocks, "bx": bx, "bz": bz, "n": n, "touch": touch, "rect": rect}


## The grid cells _cells_of would touch for these bounds.
static func _plan_touch(touch: Dictionary, rect: PackedInt32Array, bi: int, x0: float, z0: float, x1: float, z1: float) -> void:
	var cx0: int = floori((x0 - MAX_BODY) / CELL)
	var cx1: int = floori((x1 + MAX_BODY) / CELL)
	var cz0: int = floori((z0 - MAX_BODY) / CELL)
	var cz1: int = floori((z1 + MAX_BODY) / CELL)
	rect[0] = mini(rect[0], cx0)
	rect[1] = mini(rect[1], cz0)
	rect[2] = maxi(rect[2], cx1)
	rect[3] = maxi(rect[3], cz1)
	for cx: int in range(cx0, cx1 + 1):
		for cz: int in range(cz0, cz1 + 1):
			var k: int = _key(cx, cz)
			var l: PackedInt32Array = touch.get(k, PackedInt32Array())
			if l.is_empty() or l[l.size() - 1] != bi:
				l.append(bi)
				touch[k] = l


## Görev 20e: add a region set (a plan) under `tag` in slices. Every query (hits / contact / push) first brings the
## grid cell it reads up to date, so results are exactly those of an immediate add_set whatever the slicing (cell
## lists are ordered by uid, never by insertion). The rest goes in by work().
func queue_set(tag: int, p: Dictionary) -> void:
	if _sets.has(tag):
		_finish(_sets[tag])  # still being removed: complete that first (same uids)
		_sets.erase(tag)
	var s: Pending = Pending.new()
	s.tag = tag
	s.plan = p
	var nb: int = (p["blocks"] as Array).size()
	s.state.resize(nb)
	s.state.fill(0)
	s.ids.resize(nb)
	s.left = nb
	var r: PackedInt32Array = p["rect"]
	s.x0 = r[0]
	s.z0 = r[1]
	s.x1 = r[2]
	s.z1 = r[3]
	_sets[tag] = s
	if nb > 0:
		_active.append(s)


## Görev 20e: remove the set queued under `tag` in slices (blocks not added yet are just dropped).
func drop_set(tag: int) -> void:
	var s: Pending = _sets.get(tag)
	if s == null:
		return
	s.left = 0
	for b: int in s.state.size():
		if s.state[b] == 0:
			s.state[b] = 3
		elif s.state[b] == 1:
			s.state[b] = 2
			s.left += 1
	if s.left == 0:
		_active.erase(s)
		_sets.erase(tag)
	elif not _active.has(s):
		_active.append(s)


## Görev 20e: about `budget` shapes of waiting blocks (whole blocks; removals first, then the blocks nearest to
## (fx, fz)). Deterministic: by count, never by time. Returns the shapes done.
func work(budget: int, fx: float, fz: float) -> int:
	var done: int = 0
	while done < budget and not _active.is_empty():
		var best: Pending = null
		var best_b: int = -1
		var best_d: float = INF
		for s: Pending in _active:
			var bx: PackedFloat64Array = s.plan["bx"]
			var bz: PackedFloat64Array = s.plan["bz"]
			for b: int in s.state.size():
				var st: int = s.state[b]
				if st == 0 or st == 2:
					var d: float = -1.0 if st == 2 else (bx[b] - fx) * (bx[b] - fx) + (bz[b] - fz) * (bz[b] - fz)
					if d < best_d:
						best_d = d
						best = s
						best_b = b
		if best == null:
			break
		done += (best.plan["n"] as PackedInt32Array)[best_b]
		_step(best, best_b)
	return done


## Görev 20e: everything waiting, now.
func flush() -> void:
	while not _active.is_empty():
		_finish(_active[0])


## Görev 20e: sets with blocks still waiting.
func pending() -> int:
	return _active.size()


func _finish(s: Pending) -> void:
	for b: int in s.state.size():
		if s.state[b] == 0 or s.state[b] == 2:
			_step(s, b)


## Bring grid cell (cx, cz) up to date: the waiting blocks whose shapes touch it go in / out now.
func _touch(cx: int, cz: int) -> void:
	var k: int = -1
	var i: int = 0
	while i < _active.size():
		var s: Pending = _active[i]
		if cx >= s.x0 and cx <= s.x1 and cz >= s.z0 and cz <= s.z1:
			if k < 0:
				k = _key(cx, cz)
			var l: PackedInt32Array = (s.plan["touch"] as Dictionary).get(k, PackedInt32Array())
			for b: int in l:
				if s.state[b] == 0 or s.state[b] == 2:
					touched += 1
					_step(s, b)
			if i >= _active.size() or _active[i] != s:
				continue  # s is done and left the list
		i += 1


## Add (state 0) or remove (state 2) one block.
func _step(s: Pending, b: int) -> void:
	if s.state[b] == 0:
		var blk: Array = (s.plan["blocks"] as Array)[b]
		s.ids[b] = add_set(blk[0], blk[1], blk[2], blk[3])
		s.state[b] = 1
	else:
		remove_set(s.ids[b])
		s.ids[b] = PackedInt32Array()
		s.state[b] = 3
	s.left -= 1
	if s.left == 0:
		_active.erase(s)
		if not s.state.has(1):
			_sets.erase(s.tag)
