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

## Görev 20e: what the search reads (the sim's terrain and grid, or a worker's own Terrain and window grid).
var _terrain: Terrain
var _grid: StaticGrid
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
	var pf: Pathfind = job(w, from, to)
	pf.step(0x7FFFFFFF)
	return pf.result


## Görev 20e: a long-route segment searched whole on a worker thread. Pure in its inputs: the world's colliders
## of every region cell the window covers (RegionGen content + fixed colliders, resident or not: never the sim's
## streamed grid) and a Terrain instance of its own, so the result does not depend on when the thread runs. The
## caller takes it at a fixed sim tick (TravelSys: job.due), waiting for the thread only if it is late.
static func start_async(gen: RegionGen, walk_half: float, from: Vector2, to: Vector2, due_tick: int) -> Pathfind:
	var pf: Pathfind = Pathfind.new()
	pf.due = due_tick
	pf.task = WorkerThreadPool.add_task(Pathfind._async.bind(pf, gen, walk_half, from, to), false, "nav segment")
	return pf


static func _async(pf: Pathfind, gen: RegionGen, walk_half: float, from: Vector2, to: Vector2) -> void:
	var t0: int = Time.get_ticks_usec()
	var tg: Terrain = gen.take_terrain()
	pf._half = walk_half - 1.0
	pf._window(from, to)
	var grid: StaticGrid = gen.window_grid(pf._ox, pf._oz, pf._ox + float(pf._n) * CELL, pf._oz + float(pf._n) * CELL, tg)
	pf._begin_on(tg, grid, walk_half, from, to)
	pf.step(0x7FFFFFFF)
	pf._terrain = null
	pf._grid = null
	gen.give_terrain(tg)
	pf.async_us = Time.get_ticks_usec() - t0


## Görev 17: the same search as a job worked off in slices (step(budget) per sim tick). A work unit is one terrain /
## collider probe set: a cell walkability test not cached yet, or one sight sample of the smoothing (the costly
## part; A* bookkeeping is cheap). The slices do exactly the work find() does, in the same order: same result
## whatever the budget (deterministic), only spread over ticks.
static func job(w: SimWorld, from: Vector2, to: Vector2) -> Pathfind:
	var pf: Pathfind = Pathfind.new()
	pf._begin(w, from, to)
	return pf


var result: Dictionary = {}
var done: bool = false
## Görev 20e: a worker-thread search (TravelSys long segments): WorkerThreadPool task id (-1: none) and the sim
## tick its result is taken at (never read before: `done` is written by the worker).
var task: int = -1
var due: int = -1
## Görev 20e (stats): the worker search's wall time (grid build + search), usec.
var async_us: int = 0
var units: int = 0
var _from: Vector2
var _to: Vector2
var _s: int = -1
var _g: int = -1
var _exact: bool = false
var _phase: int = 0
var _cost: PackedFloat32Array
var _parent: PackedInt32Array
var _closed: PackedByteArray
var _best: int = 0
var _best_h: float = 0.0
var _expanded: int = 0
var _found: bool = false
var _cells: PackedInt32Array
var _pts: PackedVector2Array
var _out: PackedVector2Array
var _cur: Vector2
var _si: int = 0
var _sj: int = 0
var _spick: int = 0
var _work: int = 0


## One whole search on this instance (find(); tests read the grid window after it).
func _run(w: SimWorld, from: Vector2, to: Vector2) -> Dictionary:
	_begin(w, from, to)
	step(0x7FFFFFFF)
	return result


func _finish(res: Dictionary) -> void:
	result = res
	done = true


func _begin(w: SimWorld, from: Vector2, to: Vector2) -> void:
	_begin_on(w.terrain, w.statics, w.walk_half, from, to)


func _begin_on(t: Terrain, grid: StaticGrid, walk_half: float, from: Vector2, to: Vector2) -> void:
	_terrain = t
	_grid = grid
	_from = from
	_to = to
	_half = walk_half - 1.0
	_window(from, to)
	_ok.resize(_n * _n)
	_ok.fill(0) # 0 unknown, 1 walkable, 2 blocked
	var s: int = _cell_of(from)
	var g: int = _cell_of(to)
	if not _walkable(s):
		# Standing on an unwalkable cell (house edge, shore): start from the nearest walkable one.
		s = _nearest_walkable(s, SPIRAL)
	if s < 0:
		_finish({"points": PackedVector2Array(), "reached": false, "goal": from})
		return
	_exact = _walkable(g)
	if not _exact:
		g = _nearest_walkable(g, SPIRAL)
		if g < 0:
			_finish({"points": PackedVector2Array(), "reached": false, "goal": from})
			return
	_s = s
	_g = g
	_astar_begin(s, g)


## Work off about `budget` units (an expansion or sight test in progress finishes); true when complete.
func step(budget: int) -> bool:
	var w0: int = _work
	while not done and _work - w0 < budget:
		if _phase == 0:
			_astar_step(w0 + budget)
			if _phase == 0:
				continue
			_cells = _astar_path()
			if _cells.is_empty():
				_finish({"points": PackedVector2Array(), "reached": false, "goal": _from})
				break
			_pts = PackedVector2Array()
			for c: int in _cells:
				_pts.append(_center(c))
			# The real goal point replaces the last cell centre when it is itself walkable and in sight.
			if _exact and _cells[_cells.size() - 1] == _g:
				_pts[_pts.size() - 1] = _to
			_out = PackedVector2Array()
			_cur = _from
			_si = 0
			_smooth_row()
		else:
			_smooth_step(w0 + budget)
	units += _work - w0
	return done


func _astar_begin(s: int, g: int) -> void:
	_cost = PackedFloat32Array()
	_cost.resize(_n * _n)
	_cost.fill(INF)
	_parent = PackedInt32Array()
	_parent.resize(_n * _n)
	_parent.fill(-1)
	_closed = PackedByteArray()
	_closed.resize(_n * _n)
	_heap_f.clear()
	_heap_i.clear()
	_cost[s] = 0.0
	_push(_heur(s, g), s)
	_best = s
	_best_h = _heur(s, g)
	_expanded = 0
	_found = false
	_phase = 0


## Expansions (the loop of the old _astar) until the work counter reaches `until`; _phase 1 when finished.
func _astar_step(until: int) -> void:
	var g: int = _g
	while _work < until:
		if not (_heap_f.size() > 0 and _expanded < MAX_EXPAND):
			_phase = 1
			return
		var c: int = _pop()
		if _closed[c] == 1:
			continue
		_closed[c] = 1
		_expanded += 1
		if c == g:
			_found = true
			_phase = 1
			return
		var h: float = _heur(c, g)
		if h < _best_h:
			_best_h = h
			_best = c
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
				if _closed[nb] == 1 or not _walkable(nb):
					continue
				if dx != 0 and dz != 0 and (not _walkable(cz * _n + x) or not _walkable(z * _n + cx)):
					continue
				var nc: float = _cost[c] + (1.41421356 if dx != 0 and dz != 0 else 1.0)
				if nc < _cost[nb]:
					_cost[nb] = nc
					_parent[nb] = c
					_push(nc + _heur(nb, g), nb)


func _astar_path() -> PackedInt32Array:
	var end: int = _g if _found else _best
	var out: PackedInt32Array = PackedInt32Array()
	var k: int = end
	while k >= 0:
		out.append(k)
		k = _parent[k]
	out.reverse()
	return out


## Smoothing state: point _si, trying candidates _sj = far .. _si + 1 (the old _smooth loop, resumable per sight test).
func _smooth_row() -> void:
	if _si >= _pts.size():
		var end: Vector2 = _out[_out.size() - 1] if _out.size() > 0 else _from
		var reached: bool = _cells.size() > 0 and _cells[_cells.size() - 1] == _g and _exact
		_finish({"points": _out, "reached": reached, "goal": end})
		return
	_sj = mini(_pts.size() - 1, _si + 40)
	_spick = _si


func _smooth_step(until: int) -> void:
	while _work < until and not done:
		if _sj > _si:
			var ok: bool = _los(_cur, _pts[_sj])
			if ok:
				_spick = _sj
				_sj = _si  # stop trying
			else:
				_sj -= 1
			continue
		_out.append(_pts[_spick])
		_cur = _pts[_spick]
		_si = _spick + 1
		_smooth_row()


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
	return not _terrain.is_solid(x, z)


func _walkable(c: int) -> bool:
	if _ok[c] != 0:
		return _ok[c] == 1
	_work += 1
	var p: Vector2 = _center(c)
	var good: bool = _dry_at(p.x, p.y) and _dry_at(p.x + 0.5, p.y) and _dry_at(p.x - 0.5, p.y) and _dry_at(p.x, p.y + 0.5) and _dry_at(p.x, p.y - 0.5)
	if good and _grid != null and _grid.hits(p.x, p.y, CLEAR):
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


## Straight line (centre-to-centre samples every 0.35 u) is dry and clear of colliders.
func _los(a: Vector2, b: Vector2) -> bool:
	var d: float = a.distance_to(b)
	var steps: int = maxi(1, int(ceil(d / 0.35)))
	for i: int in range(1, steps + 1):
		_work += 1
		var p: Vector2 = a.lerp(b, float(i) / float(steps))
		if not _dry_at(p.x, p.y) or not _dry_at(p.x + 0.4, p.y) or not _dry_at(p.x - 0.4, p.y) or not _dry_at(p.x, p.y + 0.4) or not _dry_at(p.x, p.y - 0.4):
			return false
		if _grid != null and _grid.hits(p.x, p.y, LOS_CLEAR):
			return false
	return true
