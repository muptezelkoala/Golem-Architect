class_name NavGraph
extends RefCounted
## Görev 16 hierarchical navigation for big worlds (HPA*-style). Each region cell (WorldSpace grid) gets a summary on
## demand: a NODE m node grid (walkable = centre dry), 4-neighbour edges whose midpoint is dry too (sample lattice
## NODE / 2: a river, cliff or wall at least NODE / 2 wide always cuts the edges across it, while a bridge deck keeps
## them), and its portals: on each border the runs of passable node pairs, cut into spans of at most PORTAL_SPAN
## nodes, one portal (border midpoint) per span. A portal belongs to both cells and is computed from the same pure
## predicate by either, so its id (cell key of the west / south cell, direction, index) is the same from both sides.
## Costs between the portals of a cell come from a Dijkstra on its node grid (lazy, per portal). The route search
## is A* over portals (start / goal joined through Dijkstras in their own cells); the sim then walks it in local
## windowed A* segments (TravelSys). Only the summaries touched are built, kept as an LRU of MAX_SUMMARIES (a few
## KB each): the world is never loaded whole. Fixed colliders (RegionGen.statics: settlements, props, gates) count
## as blocking; small generated decor (trees, rocks) is left to the local search. Pure and deterministic: no RNG,
## ties broken by id; one instance per thread (it holds its own Terrain instance).

const NODE: float = 4.0
const PORTAL_SPAN: int = 8
const MAX_SUMMARIES: int = 1500
const MAX_EXPAND: int = 60000
const HEUR_W: float = 1.5
## Görev 16: per-cell checks that can be skipped (no river / pond / cliff / fall near the cell, ground tile readable):
## the sample test is then exact and cheap.
const NEAR: float = 12.0
const STATIC_PAD: float = 0.6
const BRIDGE_PAD: float = 2.2

class Summary:
	extends RefCounted
	var key: int = 0
	var x0: float = 0.0
	var z0: float = 0.0
	## node ok (1) / blocked (0), n * n
	var walk: PackedByteArray = PackedByteArray()
	## edge to the east / north neighbour inside the cell is passable
	var e_ok: PackedByteArray = PackedByteArray()
	var n_ok: PackedByteArray = PackedByteArray()
	## portal id -> [x, z, inner node index]
	var portals: Dictionary = {}
	var order: PackedInt64Array = PackedInt64Array()
	## portal id -> {other id: cost}
	var costs: Dictionary = {}


var terrain: Terrain
var space: WorldSpace
var statics: Dictionary = {}
var walk_half: float = 0.0
var n: int = 32
var _sum: Dictionary = {}
var _used: Dictionary = {}
var _clock: int = 0
## Stats (tests): summaries built, evicted, peak kept, portals expanded by the last route.
var built: int = 0
var evicted: int = 0
var peak: int = 0
var expanded: int = 0
var _chk_water: bool = true
var _chk_cliff: bool = true
var _known: bool = true


## p_terrain: an instance owned by the calling thread; p_statics: RegionGen.statics (or {}).
static func create(p_terrain: Terrain, p_space: WorldSpace, p_statics: Dictionary, p_walk_half: float) -> NavGraph:
	var g: NavGraph = NavGraph.new()
	g.terrain = p_terrain
	g.space = p_space
	g.statics = p_statics
	g.walk_half = p_walk_half
	g.n = int(round(p_space.region_size / NODE))
	return g


func summary_count() -> int:
	return _sum.size()


## Dry, inside the walk area and clear of the cell's fixed colliders (= Terrain.is_solid with the checks _prepare
## found unnecessary for the cell being built left out).
func _dry(x: float, z: float) -> bool:
	var lim: float = walk_half - 1.0
	if absf(x) > lim or absf(z) > lim or not _known:
		return false
	# Görev 17: a bridge deck is passable for the coarse grid in a band wide enough that a 4-neighbour node path
	# always exists along it whatever its angle (a 3.6 m diagonal deck fits no 4 m lattice); the local search takes
	# the real deck
	for b: Terrain.Bridge in terrain.bridges:
		var rx: float = x - b.x
		var rz: float = z - b.z
		if absf(rx * b.dx + rz * b.dz) <= b.half_len + BRIDGE_PAD and absf(-rx * b.dz + rz * b.dx) <= b.half_wid + BRIDGE_PAD:
			return true
	if _chk_cliff and terrain.is_cliff(x, z):
		return false
	if _chk_water and terrain.is_water(x, z):
		return false
	var b: Array = statics.get(space.region_key_at(x, z), [])
	if b.is_empty():
		return true
	var cs: PackedFloat64Array = b[0]
	for i: int in cs.size() / 3:
		var dx: float = x - cs[i * 3]
		var dz: float = z - cs[i * 3 + 1]
		var r: float = cs[i * 3 + 2] + STATIC_PAD
		if dx * dx + dz * dz < r * r:
			return false
	var bs: PackedFloat64Array = b[2]
	for i: int in bs.size() / 6:
		var j: int = i * 6
		var bx: float = x - bs[j]
		var bz: float = z - bs[j + 1]
		var lx: float = bx * bs[j + 4] + bz * bs[j + 5]
		var lz: float = -bx * bs[j + 5] + bz * bs[j + 4]
		if absf(lx) < bs[j + 2] + STATIC_PAD and absf(lz) < bs[j + 3] + STATIC_PAD:
			return false
	return true


func get_summary(key: int) -> Summary:
	_clock += 1
	_used[key] = _clock
	var s: Summary = _sum.get(key)
	if s != null:
		return s
	s = _build(key)
	_sum[key] = s
	built += 1
	if _sum.size() > MAX_SUMMARIES:
		var old: int = -1
		var oc: int = 0x7FFFFFFFFFFF
		for k: int in _sum:
			if int(_used[k]) < oc and k != key:
				oc = int(_used[k])
				old = k
		_sum.erase(old)
		_used.erase(old)
		evicted += 1
	peak = maxi(peak, _sum.size())
	return s


## Which terrain tests the cell (+ NEAR m) needs: rivers / ponds (water), cliffs / falls (rock); ground tiles
## readable (an unreadable tile is not walkable, like Terrain.is_solid).
func _prepare(x0: float, z0: float) -> void:
	var x1: float = x0 + space.region_size + NODE * 2.0
	var z1: float = z0 + space.region_size + NODE * 2.0
	_chk_water = false
	for r: Terrain.Polyline in terrain.rivers:
		var m: float = r.half_w + NEAR
		for i: int in r.xs.size():
			if r.xs[i] > x0 - m and r.xs[i] < x1 + m and r.zs[i] > z0 - m and r.zs[i] < z1 + m:
				_chk_water = true
				break
		if not _chk_water and r.xs.size() > 1:
			# a long straight segment may cross the cell without a point in it
			for i: int in r.xs.size() - 1:
				var ax: float = minf(r.xs[i], r.xs[i + 1]) - m
				var bx: float = maxf(r.xs[i], r.xs[i + 1]) + m
				var az: float = minf(r.zs[i], r.zs[i + 1]) - m
				var bz: float = maxf(r.zs[i], r.zs[i + 1]) + m
				if ax < x1 and bx > x0 and az < z1 and bz > z0:
					_chk_water = true
					break
		if _chk_water:
			break
	for pd: Dictionary in terrain.def.get("ponds", []):
		var pr: float = float(pd["radius"]) * 1.4 + NEAR
		if float(pd["x"]) + pr > x0 and float(pd["x"]) - pr < x1 and float(pd["z"]) + pr > z0 and float(pd["z"]) - pr < z1:
			_chk_water = true
	_chk_cliff = false
	for f: PackedFloat64Array in terrain.falls:
		if f[3] + f[5] + NEAR > x0 and f[3] - f[5] - NEAR < x1 and f[4] + f[5] + NEAR > z0 and f[4] - f[5] - NEAR < z1:
			_chk_cliff = true
	for c: Dictionary in terrain.cliffs:
		var bb: PackedFloat64Array = c["bounds"]
		if bb[0] - NEAR < x1 and bb[2] + NEAR > x0 and bb[1] - NEAR < z1 and bb[3] + NEAR > z0:
			_chk_cliff = true
	_known = terrain.ground_known((x0 + x1) * 0.5, (z0 + z1) * 0.5)


func _build(key: int) -> Summary:
	var s: Summary = Summary.new()
	s.key = key
	s.x0 = float(WorldSpace.key_x(key)) * space.region_size
	s.z0 = float(WorldSpace.key_z(key)) * space.region_size
	_prepare(s.x0 - NODE, s.z0 - NODE)
	var h: float = NODE * 0.5
	s.walk.resize(n * n)
	s.e_ok.resize(n * n)
	s.n_ok.resize(n * n)
	for j: int in n:
		for i: int in n:
			s.walk[j * n + i] = 1 if _dry(s.x0 + h + NODE * float(i), s.z0 + h + NODE * float(j)) else 0
	for j: int in n:
		for i: int in n:
			var k: int = j * n + i
			if s.walk[k] == 0:
				continue
			var cx: float = s.x0 + h + NODE * float(i)
			var cz: float = s.z0 + h + NODE * float(j)
			if i < n - 1 and s.walk[k + 1] == 1 and _dry(cx + h, cz):
				s.e_ok[k] = 1
			if j < n - 1 and s.walk[k + n] == 1 and _dry(cx, cz + h):
				s.n_ok[k] = 1
	var cx0: int = WorldSpace.key_x(key)
	var cz0: int = WorldSpace.key_z(key)
	# east (own), west (= east of the west cell), north (own), south (= north of the south cell)
	_border(s, key, 0, n - 1, true)
	_border(s, WorldSpace.cell_key(cx0 - 1, cz0), 0, 0, false)
	_border(s, key, 1, n - 1, true)
	_border(s, WorldSpace.cell_key(cx0, cz0 - 1), 1, 0, false)
	var ids: Array = s.portals.keys()
	ids.sort()
	s.order = PackedInt64Array(ids)
	return s


## Portals of the border `dir` (0 east, 1 north) of cell `akey`, as seen from summary s (s is akey's cell when own,
## else its east / north neighbour). inner: s's node column / row on that border.
func _border(s: Summary, akey: int, dir: int, inner: int, own: bool) -> void:
	var ax: float = float(WorldSpace.key_x(akey)) * space.region_size
	var az: float = float(WorldSpace.key_z(akey)) * space.region_size
	var h: float = NODE * 0.5
	var line: float = (ax if dir == 0 else az) + space.region_size
	var ok_t: PackedByteArray = PackedByteArray()
	ok_t.resize(n)
	for t: int in n:
		var along: float = (az if dir == 0 else ax) + h + NODE * float(t)
		var inner_k: int = (t * n + inner) if dir == 0 else (inner * n + t)
		if s.walk[inner_k] == 0:
			continue
		var other_ok: bool
		if dir == 0:
			other_ok = _dry(line + h, along) if own else _dry(line - h, along)
			ok_t[t] = 1 if other_ok and _dry(line, along) else 0
		else:
			other_ok = _dry(along, line + h) if own else _dry(along, line - h)
			ok_t[t] = 1 if other_ok and _dry(along, line) else 0
	var t0: int = 0
	while t0 < n:
		if ok_t[t0] == 0:
			t0 += 1
			continue
		var t1: int = t0
		while t1 + 1 < n and ok_t[t1 + 1] == 1:
			t1 += 1
		var c: int = t0
		while c <= t1:
			var e: int = mini(c + PORTAL_SPAN - 1, t1)
			var mid: int = (c + e) / 2
			var along2: float = (az if dir == 0 else ax) + h + NODE * float(mid)
			var id: int = akey * 128 + dir * 64 + mid
			var inner_k2: int = (mid * n + inner) if dir == 0 else (inner * n + mid)
			s.portals[id] = [line if dir == 0 else along2, along2 if dir == 0 else line, inner_k2]
			c = e + 1
		t0 = t1 + 1


## The two cells of a portal.
static func portal_cells(id: int) -> PackedInt64Array:
	var akey: int = id / 128
	var dir: int = (id % 128) / 64
	var b: int = WorldSpace.cell_key(WorldSpace.key_x(akey) + (1 if dir == 0 else 0), WorldSpace.key_z(akey) + (1 if dir == 1 else 0))
	return PackedInt64Array([akey, b])


## Node-grid Dijkstra in s from node `src` (4-neighbour, NODE per step): distances (INF = unreachable).
func _dijkstra(s: Summary, src: int) -> PackedFloat32Array:
	var dist: PackedFloat32Array = PackedFloat32Array()
	dist.resize(n * n)
	dist.fill(INF)
	if src < 0 or s.walk[src] == 0:
		return dist
	dist[src] = 0.0
	# bucketed by whole steps (uniform cost): a BFS
	var q: PackedInt32Array = PackedInt32Array([src])
	var head: int = 0
	while head < q.size():
		var k: int = q[head]
		head += 1
		var d: float = dist[k] + NODE
		var i: int = k % n
		if i < n - 1 and s.e_ok[k] == 1 and dist[k + 1] == INF:
			dist[k + 1] = d
			q.append(k + 1)
		if i > 0 and s.e_ok[k - 1] == 1 and dist[k - 1] == INF:
			dist[k - 1] = d
			q.append(k - 1)
		if k + n < n * n and s.n_ok[k] == 1 and dist[k + n] == INF:
			dist[k + n] = d
			q.append(k + n)
		if k - n >= 0 and s.n_ok[k - n] == 1 and dist[k - n] == INF:
			dist[k - n] = d
			q.append(k - n)
	return dist


## Costs from portal p (inner node in s) to the other portals of s.
func _costs(s: Summary, p: int) -> Dictionary:
	if s.costs.has(p):
		return s.costs[p]
	var dist: PackedFloat32Array = _dijkstra(s, int((s.portals[p] as Array)[2]))
	var out: Dictionary = {}
	for q: int in s.order:
		if q == p:
			continue
		var d: float = dist[int((s.portals[q] as Array)[2])]
		if d < INF:
			out[q] = d + NODE
	s.costs[p] = out
	return out


func node_at(s: Summary, x: float, z: float) -> int:
	var i: int = clampi(floori((x - s.x0) / NODE), 0, n - 1)
	var j: int = clampi(floori((z - s.z0) / NODE), 0, n - 1)
	return j * n + i


func node_pos(s: Summary, k: int) -> Vector2:
	return Vector2(s.x0 + NODE * (float(k % n) + 0.5), s.z0 + NODE * (float(k / n) + 0.5))


## Nearest walkable node of s to node k (rings, row-major inside a ring), -1 when the cell has none.
func _nearest_ok(s: Summary, k: int) -> int:
	if s.walk[k] == 1:
		return k
	var ci: int = k % n
	var cj: int = k / n
	for r: int in range(1, n):
		for j: int in range(cj - r, cj + r + 1):
			for i: int in range(ci - r, ci + r + 1):
				if maxi(absi(i - ci), absi(j - cj)) != r or i < 0 or j < 0 or i >= n or j >= n:
					continue
				if s.walk[j * n + i] == 1:
					return j * n + i
	return -1


## Route from `from` to `to`: {points: PackedVector2Array (portal crossings then the end point), reached: bool,
## goal: Vector2}. Unreachable / sealed goals end at the explored portal nearest to the goal (reached false).
func route(from: Vector2, to: Vector2) -> Dictionary:
	expanded = 0
	var fk: int = space.region_key_at(from.x, from.y)
	var gk: int = space.region_key_at(to.x, to.y)
	var fs: Summary = get_summary(fk)
	var gs: Summary = get_summary(gk)
	var sn: int = _nearest_ok(fs, node_at(fs, from.x, from.y))
	var gn0: int = node_at(gs, to.x, to.y)
	var gn: int = _nearest_ok(gs, gn0)
	var none: Dictionary = {"points": PackedVector2Array(), "reached": false, "goal": from}
	if sn < 0:
		return none
	var exact: bool = gn == gn0
	var end: Vector2 = to if exact else (node_pos(gs, gn) if gn >= 0 else to)
	var ds: PackedFloat32Array = _dijkstra(fs, sn)
	var dg: PackedFloat32Array = _dijkstra(gs, gn) if gn >= 0 else PackedFloat32Array()
	if fk == gk and gn >= 0 and ds[gn] < INF:
		return {"points": PackedVector2Array([end]), "reached": exact, "goal": end}
	# A* over portals; GOAL = virtual id -1
	var g_cost: Dictionary = {}
	var parent: Dictionary = {}
	var closed: Dictionary = {}
	var heap_f: PackedFloat64Array = PackedFloat64Array()
	var heap_i: PackedInt64Array = PackedInt64Array()
	var pos: Dictionary = {}
	for p: int in fs.order:
		var d: float = ds[int((fs.portals[p] as Array)[2])]
		if d < INF:
			pos[p] = Vector2(float(fs.portals[p][0]), float(fs.portals[p][1]))
			g_cost[p] = d + NODE * 0.5
			parent[p] = -2
			_push(heap_f, heap_i, g_cost[p] + (pos[p] as Vector2).distance_to(end) * HEUR_W, p)
	var best_p: int = -2
	var best_h: float = INF
	var found: bool = false
	while not heap_i.is_empty():
		var top: Array = _pop(heap_f, heap_i)
		var p: int = top[1]
		if p == -1:
			found = true
			break
		if closed.has(p):
			continue
		closed[p] = true
		expanded += 1
		if expanded > MAX_EXPAND:
			break
		var gp: float = g_cost[p]
		var hp: float = (pos[p] as Vector2).distance_to(end)
		if hp < best_h:
			best_h = hp
			best_p = p
		for c: int in portal_cells(p):
			var s: Summary = get_summary(c)
			if not s.portals.has(p):
				continue
			if c == gk and dg.size() > 0:
				var dgo: float = dg[int((s.portals[p] as Array)[2])]
				if dgo < INF:
					var gg: float = gp + NODE * 0.5 + dgo
					if gg < float(g_cost.get(-1, INF)):
						g_cost[-1] = gg
						parent[-1] = p
						_push(heap_f, heap_i, gg, -1)
			var cs: Dictionary = _costs(s, p)
			for q: int in cs:
				if closed.has(q):
					continue
				var ng: float = gp + float(cs[q])
				if ng < float(g_cost.get(q, INF)):
					g_cost[q] = ng
					parent[q] = p
					if not pos.has(q):
						pos[q] = Vector2(float(s.portals[q][0]), float(s.portals[q][1]))
					_push(heap_f, heap_i, ng + (pos[q] as Vector2).distance_to(end) * HEUR_W, q)
	var chain: Array[int] = []
	var at: int = -1 if found else best_p
	if not found and at == -2:
		return none
	if found:
		at = parent[-1]
	while at != -2:
		chain.append(at)
		at = parent[at]
	chain.reverse()
	var pts: PackedVector2Array = PackedVector2Array()
	for p: int in chain:
		pts.append(pos[p])
	if found:
		pts.append(end)
	var last: Vector2 = pts[pts.size() - 1] if pts.size() > 0 else from
	return {"points": pts, "reached": found and exact, "goal": last}


static func _push(hf: PackedFloat64Array, hi: PackedInt64Array, f: float, i: int) -> void:
	hf.append(f)
	hi.append(i)
	var c: int = hf.size() - 1
	while c > 0:
		var p: int = (c - 1) / 2
		if hf[p] < hf[c] or (hf[p] == hf[c] and hi[p] <= hi[c]):
			break
		var tf: float = hf[p]
		hf[p] = hf[c]
		hf[c] = tf
		var ti: int = hi[p]
		hi[p] = hi[c]
		hi[c] = ti
		c = p


static func _pop(hf: PackedFloat64Array, hi: PackedInt64Array) -> Array:
	var out: Array = [hf[0], hi[0]]
	var last: int = hf.size() - 1
	hf[0] = hf[last]
	hi[0] = hi[last]
	hf.resize(last)
	hi.resize(last)
	var c: int = 0
	while true:
		var l: int = c * 2 + 1
		if l >= last:
			break
		var m: int = l
		var r: int = l + 1
		if r < last and (hf[r] < hf[l] or (hf[r] == hf[l] and hi[r] < hi[l])):
			m = r
		if hf[c] < hf[m] or (hf[c] == hf[m] and hi[c] <= hi[m]):
			break
		var tf: float = hf[m]
		hf[m] = hf[c]
		hf[c] = tf
		var ti: int = hi[m]
		hi[m] = hi[c]
		hi[c] = ti
		c = m
	return out
