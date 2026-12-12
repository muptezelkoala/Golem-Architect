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


static func active(e: SimEntity) -> bool:
	return e.path.size() > 0


## The command may carry the route the map already computed ("points": flat x, z numbers; the sim then does no
## search inside a tick); without it the sim searches itself (same code, same result).
static func start(w: SimWorld, e: SimEntity, gx: float, gz: float, given: Array = []) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	var reached: bool = true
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


static func cancel(w: SimWorld, e: SimEntity, reason: String) -> void:
	if e.path.is_empty():
		return
	e.path = PackedFloat64Array()
	e.path_i = 0
	e.dir_x = 0.0
	e.dir_z = 0.0
	w.events.append({"type": "travel", "id": e.id, "what": "stop", "reason": reason})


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
	for e: SimEntity in w.entities.values():
		if e.kind != "player" or e.path.is_empty():
			continue
		if e.dead_ticks > 0:
			cancel(w, e, "dead")
			continue
		if enemy_alert(w, e):
			cancel(w, e, "enemy")
			continue
		var n: int = e.path.size() / 2
		while e.path_i < n:
			var tx: float = e.path[e.path_i * 2]
			var tz: float = e.path[e.path_i * 2 + 1]
			var d: float = SimMath.hypot(tx - e.x, tz - e.z)
			var last: bool = e.path_i == n - 1
			if d <= (ARRIVE if last else WAYPOINT):
				e.path_i += 1
				continue
			e.dir_x = SimMath.quantize((tx - e.x) / d)
			e.dir_z = SimMath.quantize((tz - e.z) / d)
			break
		if e.path_i >= n:
			e.path = PackedFloat64Array()
			e.dir_x = 0.0
			e.dir_z = 0.0
			w.events.append({"type": "travel", "id": e.id, "what": "done"})
			continue
		# Stuck on something the grid did not know about: give up instead of walking into it forever.
		e.path_stuck += 1
		if e.path_stuck >= STUCK_CHECK:
			var moved: float = SimMath.hypot(e.x - e.path_px, e.z - e.path_pz)
			e.path_px = e.x
			e.path_pz = e.z
			e.path_stuck = 0
			if moved < w.move_speed_of(e) * float(STUCK_CHECK) * SimWorld.DT * 0.2:
				cancel(w, e, "blocked")
