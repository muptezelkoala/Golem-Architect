class_name Pathfind
extends RefCounted
## Deterministic A* over the walkable world (Aşama 25, map "Go"). Cell grid of CELL u over the walk area; a cell is
## walkable when its centre is dry (and so are four points around it, so rivers are only crossed on bridges) and
## clear of every collider (trees, houses, rocks) by CLEAR. 8 neighbours, no corner cutting, ties broken by cell
## index (same inputs -> same path). The raw path is straightened by line-of-sight checks. A goal that cannot be
## reached (blocked cell, other side of the river, sealed in) goes to the nearest reachable point.

const CELL: float = 1.0
const CLEAR: float = 0.55
const LOS_CLEAR: float = 0.45
const MAX_EXPAND: int = 120000
const SPIRAL: int = 30
## Weighted A* (faster, slightly longer raw paths; the straightening pass removes most of the difference).
const HEUR_W: float = 1.3
## Large worlds (Görev 12): the grid covers only a window around start and goal, never the whole map. Worlds whose
## walk span fits FULL_SPAN keep the old full grid (same paths, same determinism as before).
const FULL_SPAN: float = 512.0
const WINDOW_MARGIN: float = 64.0
const WINDOW_MAX: float = 768.0

var _w: SimWorld
var _n: int = 0
var _half: float = 0.0
## Grid min corner (world x, z): _n x _n cells of CELL u from there.
var _ox: float = 0.0
var _oz: float = 0.0
var _ok: PackedByteArray = PackedByteArray()
var _heap_f: PackedFloat32Array = PackedFloat32Array()
var _heap_i: PackedInt32Array = PackedInt32Array()


## Result: {points: PackedVector2Array (world x, z, start excluded), reached: bool, goal: Vector2 (where it ends)}.
static func find(w: SimWorld, from: Vector2, to: Vector2) -> Dictionary:
	var pf: Pathfind = Pathfind.new()
	return pf._run(w, from, to)


func _run(w: SimWorld, from: Vector2, to: Vector2) -> Dictionary:
	_w = w
	_half = w.walk_half - 1.0
	_window(from, to)
	_ok.resize(_n * _n)
	_ok.fill(0) # 0 unknown, 1 walkable, 2 blocked
	var s: int = _cell_of(from)
	var g: int = _cell_of(to)
	var start_ok: bool = true
	if not _walkable(s):
		# Standing on an unwalkable cell (house edge, shore): start from the nearest walkable one.
		s = _nearest_walkable(s, SPIRAL)
		start_ok = s >= 0
	if s < 0:
		return {"points": PackedVector2Array(), "reached": false, "goal": from}
	var exact: bool = _walkable(g)
	if not exact:
		g = _nearest_walkable(g, SPIRAL)
		if g < 0:
			return {"points": PackedVector2Array(), "reached": false, "goal": from}
	var cells: PackedInt32Array = _astar(s, g)
	var reached: bool = cells.size() > 0 and cells[cells.size() - 1] == g and exact
	if cells.is_empty():
		return {"points": PackedVector2Array(), "reached": false, "goal": from}
	var pts: PackedVector2Array = PackedVector2Array()
	for c: int in cells:
		pts.append(_center(c))
	# The real goal point replaces the last cell centre when it is itself walkable and in sight.
	if exact and cells[cells.size() - 1] == g:
		pts[pts.size() - 1] = to
	var smooth: PackedVector2Array = _smooth(from, pts)
	var end: Vector2 = smooth[smooth.size() - 1] if smooth.size() > 0 else from
	return {"points": smooth, "reached": reached, "goal": end}


## Grid window: the whole walk area when it is small, else a square around from/to (margin, capped, kept inside the
## walk area), snapped to CELL so the same inputs give the same grid.
func _window(from: Vector2, to: Vector2) -> void:
	var span: float = _half * 2.0
	if span <= FULL_SPAN:
		_ox = -_half
		_oz = -_half
		_n = int(ceil(span / CELL))
		return
	var want: float = maxf(absf(to.x - from.x), absf(to.y - from.y)) + WINDOW_MARGIN * 2.0
	var side: float = ceilf(minf(minf(want, WINDOW_MAX), span) / CELL) * CELL
	var cx: float = (from.x + to.x) * 0.5
	var cz: float = (from.y + to.y) * 0.5
	_ox = clampf(floorf((cx - side * 0.5) / CELL) * CELL, -_half, _half - side)
	_oz = clampf(floorf((cz - side * 0.5) / CELL) * CELL, -_half, _half - side)
	_n = int(side / CELL)


func _cell_of(p: Vector2) -> int:
	var cx: int = clampi(int(floor((p.x - _ox) / CELL)), 0, _n - 1)
	var cz: int = clampi(int(floor((p.y - _oz) / CELL)), 0, _n - 1)
	return cz * _n + cx


func _center(c: int) -> Vector2:
	return Vector2(_ox + (float(c % _n) + 0.5) * CELL, _oz + (float(c / _n) + 0.5) * CELL)


func _dry_at(x: float, z: float) -> bool:
	return not _w.terrain.is_solid(x, z)


func _walkable(c: int) -> bool:
	if _ok[c] != 0:
		return _ok[c] == 1
	var p: Vector2 = _center(c)
	var good: bool = _dry_at(p.x, p.y) and _dry_at(p.x + 0.5, p.y) and _dry_at(p.x - 0.5, p.y) and _dry_at(p.x, p.y + 0.5) and _dry_at(p.x, p.y - 0.5)
	if good and _w.statics != null and _w.statics.hits(p.x, p.y, CLEAR):
		good = false
	_ok[c] = 1 if good else 2
	return good


## Nearest walkable cell to c within `rings` cells (ring by ring, row-major inside a ring: deterministic), or -1.
func _nearest_walkable(c: int, rings: int) -> int:
	var cx: int = c % _n
	var cz: int = c / _n
	if _walkable(c):
		return c
	for r: int in range(1, rings + 1):
		var best: int = -1
		var bd: float = INF
		for dz: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var x: int = cx + dx
				var z: int = cz + dz
				if x < 0 or z < 0 or x >= _n or z >= _n:
					continue
				var d: float = float(dx * dx + dz * dz)
				if d < bd and _walkable(z * _n + x):
					bd = d
					best = z * _n + x
		if best >= 0:
			return best
	return -1


func _heur(c: int, g: int) -> float:
	var dx: float = absf(float(c % _n - g % _n))
	var dz: float = absf(float(c / _n - g / _n))
	return ((dx + dz) + (1.41421356 - 2.0) * minf(dx, dz)) * HEUR_W


func _push(f: float, i: int) -> void:
	_heap_f.append(f)
	_heap_i.append(i)
	var k: int = _heap_f.size() - 1
	while k > 0:
		var p: int = (k - 1) / 2
		if _heap_f[p] < _heap_f[k] or (_heap_f[p] == _heap_f[k] and _heap_i[p] <= _heap_i[k]):
			break
		var tf: float = _heap_f[p]
		var ti: int = _heap_i[p]
		_heap_f[p] = _heap_f[k]
		_heap_i[p] = _heap_i[k]
		_heap_f[k] = tf
		_heap_i[k] = ti
		k = p


func _pop() -> int:
	var top: int = _heap_i[0]
	var last: int = _heap_f.size() - 1
	_heap_f[0] = _heap_f[last]
	_heap_i[0] = _heap_i[last]
	_heap_f.resize(last)
	_heap_i.resize(last)
	var k: int = 0
	while true:
		var l: int = k * 2 + 1
		var r: int = l + 1
		var m: int = k
		if l < last and (_heap_f[l] < _heap_f[m] or (_heap_f[l] == _heap_f[m] and _heap_i[l] < _heap_i[m])):
			m = l
		if r < last and (_heap_f[r] < _heap_f[m] or (_heap_f[r] == _heap_f[m] and _heap_i[r] < _heap_i[m])):
			m = r
		if m == k:
			break
		var tf: float = _heap_f[m]
		var ti: int = _heap_i[m]
		_heap_f[m] = _heap_f[k]
		_heap_i[m] = _heap_i[k]
		_heap_f[k] = tf
		_heap_i[k] = ti
		k = m
	return top


## Cells from s to g (or to the closest explored cell when g cannot be reached).
func _astar(s: int, g: int) -> PackedInt32Array:
	var cost: PackedFloat32Array = PackedFloat32Array()
	cost.resize(_n * _n)
	cost.fill(INF)
	var parent: PackedInt32Array = PackedInt32Array()
	parent.resize(_n * _n)
	parent.fill(-1)
	var closed: PackedByteArray = PackedByteArray()
	closed.resize(_n * _n)
	_heap_f.clear()
	_heap_i.clear()
	cost[s] = 0.0
	_push(_heur(s, g), s)
	var best: int = s
	var best_h: float = _heur(s, g)
	var expanded: int = 0
	var found: bool = false
	while _heap_f.size() > 0 and expanded < MAX_EXPAND:
		var c: int = _pop()
		if closed[c] == 1:
			continue
		closed[c] = 1
		expanded += 1
		if c == g:
			found = true
			break
		var h: float = _heur(c, g)
		if h < best_h:
			best_h = h
			best = c
		var cx: int = c % _n
		var cz: int = c / _n
		for dz: int in range(-1, 2):
			for dx: int in range(-1, 2):
				if dx == 0 and dz == 0:
					continue
				var x: int = cx + dx
				var z: int = cz + dz
				if x < 0 or z < 0 or x >= _n or z >= _n:
					continue
				var nb: int = z * _n + x
				if closed[nb] == 1 or not _walkable(nb):
					continue
				if dx != 0 and dz != 0 and (not _walkable(cz * _n + x) or not _walkable(z * _n + cx)):
					continue
				var nc: float = cost[c] + (1.41421356 if dx != 0 and dz != 0 else 1.0)
				if nc < cost[nb]:
					cost[nb] = nc
					parent[nb] = c
					_push(nc + _heur(nb, g), nb)
	var end: int = g if found else best
	var out: PackedInt32Array = PackedInt32Array()
	var k: int = end
	while k >= 0:
		out.append(k)
		k = parent[k]
	out.reverse()
	return out


## Straight line (centre-to-centre samples every 0.35 u) is dry and clear of colliders.
func _los(a: Vector2, b: Vector2) -> bool:
	var d: float = a.distance_to(b)
	var steps: int = maxi(1, int(ceil(d / 0.35)))
	for i: int in range(1, steps + 1):
		var p: Vector2 = a.lerp(b, float(i) / float(steps))
		if not _dry_at(p.x, p.y) or not _dry_at(p.x + 0.4, p.y) or not _dry_at(p.x - 0.4, p.y) or not _dry_at(p.x, p.y + 0.4) or not _dry_at(p.x, p.y - 0.4):
			return false
		if _w.statics != null and _w.statics.hits(p.x, p.y, LOS_CLEAR):
			return false
	return true


## Greedy string pulling: from each kept point jump to the farthest of the next LOOK points that is in sight.
func _smooth(from: Vector2, pts: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var cur: Vector2 = from
	var i: int = 0
	const LOOK: int = 40
	while i < pts.size():
		var far: int = mini(pts.size() - 1, i + LOOK)
		var pick: int = i
		for j: int in range(far, i, -1):
			if _los(cur, pts[j]):
				pick = j
				break
		out.append(pts[pick])
		cur = pts[pick]
		i = pick + 1
	return out
