extends GutTest
## Aşama 25 item 5: A* route over the real map (rivers only at the bridge, around trees / houses, deterministic,
## nearest reachable point for unreachable goals) and the Travel command (follows the route, ends on arrival, on
## joystick / other input and when an enemy notices the golem).


func _world() -> SimWorld:
	var w: SimWorld = SimFixture.world(3)
	w.camp_sleep = false
	return w


func _spawn() -> Vector2:
	return Vector2(float(SimFixture.gen().spawn["x"]), float(SimFixture.gen().spawn["z"]))


func _length(from: Vector2, pts: PackedVector2Array) -> float:
	var len: float = 0.0
	var prev: Vector2 = from
	for p: Vector2 in pts:
		len += prev.distance_to(p)
		prev = p
	return len


## Every sample along the route is dry and clear of colliders (golem body).
func _clear_route(w: SimWorld, from: Vector2, pts: PackedVector2Array) -> bool:
	var prev: Vector2 = from
	for p: Vector2 in pts:
		var n: int = int(prev.distance_to(p) / 0.3) + 1
		for i: int in n + 1:
			var q: Vector2 = prev.lerp(p, float(i) / float(n))
			if w.terrain.is_water(q.x, q.y) or w.statics.hits(q.x, q.y, 0.42):
				return false
		prev = p
	return true


func _wet_line(w: SimWorld, a: Vector2, b: Vector2) -> bool:
	var n: int = int(a.distance_to(b) / 0.5) + 1
	for i: int in n + 1:
		var p: Vector2 = a.lerp(b, float(i) / float(n))
		if w.terrain.is_water(p.x, p.y):
			return true
	return false


func test_route_crosses_the_brook_only_on_the_bridge() -> void:
	var w: SimWorld = _world()
	var from: Vector2 = Vector2(60.0, -92.0)
	var to: Vector2 = Vector2(60.0, -50.0)
	assert_true(_wet_line(w, from, to), "the straight line wades through the brook")
	var r: Dictionary = Pathfind.find(w, from, to)
	assert_true(bool(r["reached"]))
	assert_true(_clear_route(w, from, r["points"]), "route stays dry and clear")
	assert_gt(_length(from, r["points"]), from.distance_to(to) * 1.05, "it detours to the bridge")
	var vs: Vector2 = _spawn()
	var vd: Vector2 = Vector2(17.0, -17.0)
	var r2: Dictionary = Pathfind.find(w, vs, vd)
	assert_true(_clear_route(w, vs, r2["points"]))


func test_route_goes_around_houses_and_trees() -> void:
	var w: SimWorld = _world()
	var from: Vector2 = Vector2(-5.0, -17.0)
	var to: Vector2 = Vector2(39.0, -17.0)
	var r: Dictionary = Pathfind.find(w, from, to)
	assert_true(bool(r["reached"]))
	assert_true(_clear_route(w, from, r["points"]))
	assert_gte(_length(from, r["points"]), from.distance_to(to) - 0.01)


func test_route_is_deterministic() -> void:
	var w: SimWorld = _world()
	var a: Dictionary = Pathfind.find(w, Vector2(-100.0, 60.0), Vector2(110.0, -90.0))
	var b: Dictionary = Pathfind.find(w, Vector2(-100.0, 60.0), Vector2(110.0, -90.0))
	assert_eq(a["points"], b["points"])
	assert_true(_clear_route(w, Vector2(-100.0, 60.0), a["points"]))


func test_unreachable_goal_goes_to_nearest_reachable_point() -> void:
	var w: SimWorld = _world()
	var from: Vector2 = _spawn()
	# Middle of the brook: nobody stands there.
	var goal: Vector2 = Vector2(32.0, -62.0)
	assert_true(w.terrain.is_water(goal.x, goal.y))
	var r: Dictionary = Pathfind.find(w, from, goal)
	assert_false(bool(r["reached"]))
	var end: Vector2 = r["goal"]
	assert_lt(end.distance_to(goal), 6.0)
	assert_false(w.terrain.is_water(end.x, end.y))
	assert_true(_clear_route(w, from, r["points"]))
	# Inside a house footprint.
	var house: Vector2 = Vector2(17.0 - 10.44, -17.0 + 1.1)
	var r2: Dictionary = Pathfind.find(w, from, house)
	assert_false(w.statics.hits((r2["goal"] as Vector2).x, (r2["goal"] as Vector2).y, 0.42))


func test_travel_walks_the_golem_to_the_goal() -> void:
	var w: SimWorld = _world()
	var s: Vector2 = _spawn()
	var g: SimEntity = SimFixture.golem(w, s.x, s.y)
	var goal: Vector2 = Vector2(15.0, -36.0)
	w._apply({"type": "Travel", "entity": g.id, "x": goal.x, "z": goal.y})
	assert_true(TravelSys.active(g))
	var done: bool = false
	for i: int in 1800:
		w.events.clear()
		SimFixture.step(w, 1)
		for ev: Dictionary in w.events:
			if ev["type"] == "travel" and ev["what"] == "done":
				done = true
		if done:
			break
	assert_true(done, "arrived")
	assert_lt(SimMath.hypot(g.x - goal.x, g.z - goal.y), 1.2)
	assert_false(TravelSys.active(g))
	assert_eq(g.dir_x, 0.0)


func test_input_cancels_travel() -> void:
	var w: SimWorld = _world()
	var s: Vector2 = _spawn()
	var g: SimEntity = SimFixture.golem(w, s.x, s.y)
	w._apply({"type": "Travel", "entity": g.id, "x": 15.0, "z": -36.0})
	SimFixture.step(w, 10)
	assert_true(TravelSys.active(g))
	# Stick released (0, 0) is not input; touching it is.
	w._apply({"type": "MoveDir", "entity": g.id, "x": 0.0, "z": 0.0})
	assert_true(TravelSys.active(g))
	w._apply({"type": "MoveDir", "entity": g.id, "x": 1.0, "z": 0.0})
	assert_false(TravelSys.active(g))
	assert_eq(g.dir_x, 1.0, "the joystick direction wins")


func test_enemy_that_noticed_the_golem_stops_the_walk() -> void:
	var w: SimWorld = _world()
	var s: Vector2 = _spawn()
	var g: SimEntity = SimFixture.golem(w, s.x, s.y)
	w._apply({"type": "Travel", "entity": g.id, "x": 15.0, "z": -36.0})
	var stopped: String = ""
	w.spawn_enemy("minion", s.x + 12.0, s.y + 2.0)
	for i: int in 45:
		w.events.clear()
		SimFixture.step(w, 1)
		for ev: Dictionary in w.events:
			if ev["type"] == "travel" and ev["what"] == "stop":
				stopped = str(ev["reason"])
	assert_eq(stopped, "enemy")
	assert_false(TravelSys.active(g))
