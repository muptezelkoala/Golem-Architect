class_name TravelSys
extends RefCounted
## Walk to a map point (Aşama 25): the Travel command asks Pathfind for a route (deterministic, in the sim) and the
## golem follows it by setting its walking direction each tick (normal movement and collision). Ends: arrival,
## joystick / any other command, an enemy that noticed the golem, being stuck, death.

const ARRIVE: float = 0.45
const WAYPOINT: float = 0.6
const STUCK_CHECK: int = 20
## An enemy this close that is chasing or attacking stops the walk.
const ALERT_RANGE: float = 32.0
## Görev 16 big worlds (walk span > Pathfind.FULL_SPAN): goals farther than LONG go through NavGraph (coarse route of
## portal crossings); the golem walks it in local Pathfind segments of at most SEGMENT m, planned when the previous
## one ends (only the cells it passes are ever searched). A segment that ends short or gets stuck is replanned once
## (MAX_REPLANS) before the walk stops as blocked. Small worlds keep the one-search path (same as before).
const LONG: float = 192.0
const SEGMENT: float = 160.0
const MAX_REPLANS: int = 2
## Long routes: a segment's end that is a portal crossing (not the goal) counts as reached this close (a tree or
## rock by the crossing point must not hold the walk), and WP_TICKS without coming 1 m closer to the current
## waypoint (circling a collider) replan the segment.
const ARRIVE_PORTAL: float = 2.0
## Görev 20e: worlds with regional content search long-route segments on a worker thread (Pathfind.start_async)
## and take the result exactly WAIT_TICKS (golem standing, waiting for its segment) or AHEAD_TICKS (next segment,
## planned while the current one is walked) after starting it; the sim waits for the thread only if it is late.
## Same result every run (fixed tick, pure search). The sliced in-sim job (budgets below) stays for other worlds.
const WAIT_TICKS: int = 30
const AHEAD_TICKS: int = 300
const WP_TICKS: int = 240
## Görev 17: work units (fresh walkability tests + sight samples: ~25 µs each on PC in the open, ~150 µs by water)
## a segment job may use per sim tick: tick_budget while the golem waits for its segment, ahead_budget while it
## walks and the next segment is planned meanwhile (a walked segment gives it ~1000 ticks). Tests vary them.
static var tick_budget: int = 150
static var ahead_budget: int = 40
## Görev 20e (stats): job units worked off by system() (GOLEM_SIM_SLOW).
static var units_done: int = 0
## Görev 20e (stats): worker searches taken, sim time spent waiting for late ones (usec), their worst wall time.
static var async_taken: int = 0
static var async_wait_us: int = 0
static var async_max_us: int = 0


static func active(e: SimEntity) -> bool:
	return e.path.size() > 0 or e.route.size() > 0


static func big_world(w: SimWorld) -> bool:
	return (w.walk_half - 1.0) * 2.0 > Pathfind.FULL_SPAN


## The sim's NavGraph (own instance: the sim thread's terrain; RegionGen fixed colliders when the world has them).
static func nav_of(w: SimWorld) -> NavGraph:
	if w.nav == null:
		w.nav = NavGraph.create(w.terrain, w.space, w.regions.statics if w.regions != null else {}, w.walk_half)
	return w.nav


## The command may carry the route the map already computed ("points": flat x, z numbers; the sim then does no
## search inside a tick); without it the sim searches itself (same code, same result).
static func start(w: SimWorld, e: SimEntity, gx: float, gz: float, given: Array = [], route_given: Array = []) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	var reached: bool = true
	e.route = PackedFloat64Array()
	e.route_i = 0
	e.path_replans = 0
	if big_world(w) and w.space != null and (route_given.size() >= 2 or Vector2(gx - e.x, gz - e.z).length() > LONG):
		_start_long(w, e, gx, gz, route_given)
		return
	if given.size() >= 2 and given.size() % 2 == 0:
		for i: int in given.size() / 2:
			pts.append(Vector2(float(given[i * 2]), float(given[i * 2 + 1])))
	else:
		var res: Dictionary = Pathfind.find(w, Vector2(e.x, e.z), Vector2(gx, gz))
		pts = res["points"]
		reached = bool(res["reached"])
	if pts.is_empty():
		w.events.append({"type": "travel", "id": e.id, "what": "stop", "reason": "none"})
		return
	e.path = PackedFloat64Array()
	for p: Vector2 in pts:
		e.path.append(p.x)
		e.path.append(p.y)
	e.path_i = 0
	e.path_stuck = 0
	e.path_px = e.x
	e.path_pz = e.z
	e.path_goal_x = pts[pts.size() - 1].x
	e.path_goal_z = pts[pts.size() - 1].y
	e.dir_x = 0.0
	e.dir_z = 0.0
	e.move_active = false
	w.events.append({"type": "travel", "id": e.id, "what": "start", "x": e.path_goal_x, "z": e.path_goal_z, "reached": reached})


## Görev 16: a long walk: the coarse route (given by the map, else NavGraph here), then its first local segment.
static func _start_long(w: SimWorld, e: SimEntity, gx: float, gz: float, route_given: Array) -> void:
	var reached: bool = true
	var r: PackedFloat64Array = PackedFloat64Array()
	if route_given.size() >= 2 and route_given.size() % 2 == 0:
		for v: Variant in route_given:
			r.append(float(v))
	else:
		var res: Dictionary = nav_of(w).route(Vector2(e.x, e.z), Vector2(gx, gz))
		reached = bool(res["reached"])
		for p: Vector2 in res["points"]:
			r.append(p.x)
			r.append(p.y)
	if r.is_empty():
		w.events.append({"type": "travel", "id": e.id, "what": "stop", "reason": "none"})
		return
	e.route = r
	e.route_i = 0
	e.path = PackedFloat64Array()
	e.path_goal_x = r[r.size() - 2]
	e.path_goal_z = r[r.size() - 1]
	e.dir_x = 0.0
	e.dir_z = 0.0
	e.move_active = false
	_plan(w, e, Vector2(e.x, e.z), 0, false)
	w.events.append({"type": "travel", "id": e.id, "what": "start", "x": e.path_goal_x, "z": e.path_goal_z, "reached": reached, "long": true})


## Görev 17: the segment from `from` (golem position, or the end of the segment being walked when `ahead`) to the
## farthest coarse point within SEGMENT of it (at least route point k), as a sliced Pathfind job (tick_budget units
## per tick in system()): no search spike in one tick. The next segment is planned while the current one is walked.
static func _plan(w: SimWorld, e: SimEntity, from: Vector2, k: int, ahead: bool) -> void:
	var m: int = e.route.size() / 2
	if k >= m:
		_drop(w, e)
		return
	while k + 1 < m and SimMath.hypot(e.route[(k + 1) * 2] - from.x, e.route[(k + 1) * 2 + 1] - from.y) <= SEGMENT:
		k += 1
	_drop(w, e)
	var job: Pathfind
	if w.regions != null:
		job = Pathfind.start_async(w.regions, w.walk_half, from, Vector2(e.route[k * 2], e.route[k * 2 + 1]), w.tick + (AHEAD_TICKS if ahead else WAIT_TICKS))
	else:
		job = Pathfind.job(w, from, Vector2(e.route[k * 2], e.route[k * 2 + 1]))
		if not ahead:
			job.step(tick_budget)  # Görev 20e: an ahead job starts next tick (system() already worked a slice this tick)
	e.nav_job = job
	e.nav_k = k
	e.nav_ahead = ahead


## Take a finished job's path as the segment being walked (and plan the next one from its end). False: no path.
static func _take(w: SimWorld, e: SimEntity) -> bool:
	var job: Pathfind = e.nav_job
	var pts: PackedVector2Array = job.result["points"]
	e.nav_job = null
	if pts.is_empty():
		return false
	e.path = PackedFloat64Array()
	for p: Vector2 in pts:
		e.path.append(p.x)
		e.path.append(p.y)
	e.path_i = 0
	e.path_stuck = 0
	e.path_wp_t = 0
	e.path_wp_best = INF
	e.path_px = e.x
	e.path_pz = e.z
	e.route_i = e.nav_k + 1
	if e.route_i < e.route.size() / 2:
		_plan(w, e, Vector2(e.route[e.nav_k * 2], e.route[e.nav_k * 2 + 1]), e.route_i, true)
	return true


## Replan from where the golem stands (it waits while the job runs).
static func _replan(w: SimWorld, e: SimEntity) -> void:
	e.path = PackedFloat64Array()
	e.dir_x = 0.0
	e.dir_z = 0.0
	e.route_i = maxi(0, e.route_i - 1)
	_plan(w, e, Vector2(e.x, e.z), e.route_i, false)


static func cancel(w: SimWorld, e: SimEntity, reason: String) -> void:
	if e.path.is_empty() and e.route.is_empty():
		return
	e.route = PackedFloat64Array()
	e.route_i = 0
	_drop(w, e)
	e.path = PackedFloat64Array()
	e.path_i = 0
	e.dir_x = 0.0
	e.dir_z = 0.0
	w.events.append({"type": "travel", "id": e.id, "what": "stop", "reason": reason})


## Görev 20e: the segment job is done with: a worker search still running is left to finish (reaped later).
static func _drop(w: SimWorld, e: SimEntity) -> void:
	var job: Pathfind = e.nav_job
	if job != null and job.task >= 0:
		w.nav_orphans.append(job.task)
		job.task = -1
	e.nav_job = null


## Görev 20e: the job's result may be read now. A worker search: only from its due tick on (then waited for if late).
static func _ready(w: SimWorld, job: Pathfind) -> bool:
	if job.task < 0:
		return job.done
	if w.tick < job.due:
		return false
	var t0: int = Time.get_ticks_usec()
	WorkerThreadPool.wait_for_task_completion(job.task)
	async_wait_us += Time.get_ticks_usec() - t0
	async_taken += 1
	async_max_us = maxi(async_max_us, job.async_us)
	job.task = -1
	return true


## Görev 20e: worker searches nobody waits for any more, once finished.
static func _reap(w: SimWorld) -> void:
	var i: int = 0
	while i < w.nav_orphans.size():
		if WorkerThreadPool.is_task_completed(w.nav_orphans[i]):
			WorkerThreadPool.wait_for_task_completion(w.nav_orphans[i])
			w.nav_orphans.remove_at(i)
		else:
			i += 1


## An enemy that has noticed a golem near it (chasing or winding up), awake and not far.
static func enemy_alert(w: SimWorld, e: SimEntity) -> bool:
	var r2: float = ALERT_RANGE * ALERT_RANGE
	for o: SimEntity in w.entities.values():
		if o.kind != "enemy" or not w.is_alive(o) or o.spawn_ticks > 0:
			continue
		var dx: float = o.x - e.x
		var dz: float = o.z - e.z
		if dx * dx + dz * dz > r2:
			continue
		if o.windup_ticks > 0 or (o.camp_id != "" and o.camp_mode == SimEntity.CAMP_CHASE) or o.camp_id == "":
			return true
	return false


static func system(w: SimWorld) -> void:
	if not w.nav_orphans.is_empty():
		_reap(w)
	for e: SimEntity in w.entities.values():
		if e.kind != "player" or (e.path.is_empty() and e.route.is_empty()):
			continue
		if e.dead_ticks > 0:
			cancel(w, e, "dead")
			continue
		if enemy_alert(w, e):
			cancel(w, e, "enemy")
			continue
		# Görev 17: long routes: the segment job works its slice; with no segment to walk, take it when done (wait)
		if e.nav_job != null and (e.nav_job as Pathfind).task < 0 and (e.nav_job as Pathfind).due < 0 and not (e.nav_job as Pathfind).done:
			var u0: int = (e.nav_job as Pathfind).units
			(e.nav_job as Pathfind).step(tick_budget if e.path.is_empty() else ahead_budget)
			units_done += (e.nav_job as Pathfind).units - u0
		if e.route.size() > 0 and e.path.is_empty():
			e.dir_x = 0.0
			e.dir_z = 0.0
			if e.nav_job == null:
				_replan(w, e)
				continue
			if not _ready(w, e.nav_job):
				continue
			if not _take(w, e):
				cancel(w, e, "blocked")
			continue
		var n: int = e.path.size() / 2
		while e.path_i < n:
			var tx: float = e.path[e.path_i * 2]
			var tz: float = e.path[e.path_i * 2 + 1]
			var d: float = SimMath.hypot(tx - e.x, tz - e.z)
			var last: bool = e.path_i == n - 1
			var arrive: float = ARRIVE
			if last and e.route.size() > 0 and e.route_i < e.route.size() / 2:
				arrive = ARRIVE_PORTAL
			if d <= (arrive if last else WAYPOINT):
				e.path_i += 1
				e.path_wp_t = 0
				e.path_wp_best = INF
				continue
			if d < e.path_wp_best - 1.0:
				e.path_wp_best = d
				e.path_wp_t = 0
			e.dir_x = SimMath.quantize((tx - e.x) / d)
			e.dir_z = SimMath.quantize((tz - e.z) / d)
			break
		if e.path_i >= n:
			# Görev 16: more of a long route: next segment (a segment that ended short of its point is replanned)
			if e.route.size() > 0:
				var m: int = e.route.size() / 2
				var lx: float = e.route[(e.route_i - 1) * 2]
				var lz: float = e.route[(e.route_i - 1) * 2 + 1]
				var short: bool = SimMath.hypot(lx - e.x, lz - e.z) > ARRIVE_PORTAL + 0.5
				if short:
					e.path_replans += 1
					e.route_i -= 1
				else:
					e.path_replans = 0
				if short and e.path_replans <= MAX_REPLANS:
					e.route_i += 1
					_replan(w, e)
					continue
				if e.route_i < m and not short:
					# the next segment: the job planned from this one's end (waits here until it is done)
					e.path = PackedFloat64Array()
					e.dir_x = 0.0
					e.dir_z = 0.0
					if e.nav_job == null or not e.nav_ahead:
						_plan(w, e, Vector2(e.x, e.z), e.route_i, false)
					if _ready(w, e.nav_job) and not _take(w, e):
						cancel(w, e, "blocked")
					continue
				if e.route_i < m or short:
					cancel(w, e, "blocked")
					continue
				e.route = PackedFloat64Array()
			e.path = PackedFloat64Array()
			e.dir_x = 0.0
			e.dir_z = 0.0
			w.events.append({"type": "travel", "id": e.id, "what": "done"})
			continue
		# Görev 16: a long-route waypoint that takes too long (circling a collider): replan from here
		e.path_wp_t += 1
		if e.route.size() > 0 and e.path_wp_t >= WP_TICKS:
			e.path_wp_t = 0
			e.path_wp_best = INF
			e.path_replans += 1
			if e.path_replans <= MAX_REPLANS:
				_replan(w, e)
				continue
			cancel(w, e, "blocked")
			continue
		# Stuck on something the grid did not know about: give up instead of walking into it forever.
		e.path_stuck += 1
		if e.path_stuck >= STUCK_CHECK:
			var moved: float = SimMath.hypot(e.x - e.path_px, e.z - e.path_pz)
			e.path_px = e.x
			e.path_pz = e.z
			e.path_stuck = 0
			if moved < w.move_speed_of(e) * float(STUCK_CHECK) * SimWorld.DT * 0.2:
				if e.route.size() > 0 and e.path_replans < MAX_REPLANS:
					# Görev 16: replan the segment from here once (a collider the local grid did not see)
					e.path_replans += 1
					_replan(w, e)
					continue
				cancel(w, e, "blocked")
