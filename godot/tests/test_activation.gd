extends GutTest
## Camp activation (R1, activation.json): enter at viewDistance + margin (36 u), exit beyond + hysteresis (44 u)
## and only when no member is in view, at most maxActive (32) enemies, dormant camps keep abstract timers.

var gen: WorldGen
var act: Dictionary


func before_all() -> void:
	gen = WorldGen.new().build(DataStore.load_json)
	act = DataStore.load_json("activation")


func _world() -> SimWorld:
	var w: SimWorld = SimWorld.new(1)
	w.setup(gen, act, DataStore.load_json("enemies"))
	return w


func _player_at(w: SimWorld, x: float, z: float) -> SimEntity:
	var stats: Dictionary = GolemStats.compute(DataStore.load_json("limbs"), DataStore.load_json("levels"), GolemStats.DEFAULT_LOADOUT, 1)
	return w.spawn_player(stats, x, z)


func _camp(w: SimWorld, id: String) -> SimWorld.CampState:
	for c: SimWorld.CampState in w.camps:
		if c.id == id:
			return c
	return null


func _teleport(w: SimWorld, p: SimEntity, x: float, z: float) -> void:
	p.x = x
	p.z = z
	var none: Array[Dictionary] = []
	w.step(none)


func test_radii_from_data() -> void:
	var w: SimWorld = _world()
	assert_eq(w.enter_radius(), 36.0)
	assert_eq(w.exit_radius(), 44.0)
	assert_eq(w.max_active(), 32)


func test_enter_and_exit_with_hysteresis() -> void:
	var w: SimWorld = _world()
	var p: SimEntity = _player_at(w, 120.0, 120.0)
	w.spawn_camps(gen, DataStore.load_json("camps"))
	var west: SimWorld.CampState = _camp(w, "west")
	assert_false(west.active, "far: dormant")
	assert_eq(w.active_enemy_count(), 0)
	# 35 u from the west camp center (-21, 16): inside the entry radius.
	_teleport(w, p, -21.0 + 35.0, 16.0 + 60.0 * 0.0)
	_teleport(w, p, -21.0, 16.0 + 35.0)
	assert_true(west.active, "35 u: active")
	assert_eq(w.active_enemy_count(), _active_slots(w))
	# 40 u: between entry and exit -> stays active (hysteresis).
	_teleport(w, p, -21.0, 16.0 + 40.0)
	assert_true(west.active, "40 u: still active")
	# 50 u: beyond exit and no member within viewDistance (26) -> dormant, slots abstract.
	_teleport(w, p, -21.0, 16.0 + 50.0)
	assert_false(west.active, "50 u: dormant")
	for s: SimWorld.CampSlot in west.slots:
		assert_eq(s.entity_id, 0)
		assert_true(s.alive)


func _active_slots(w: SimWorld) -> int:
	var n: int = 0
	for c: SimWorld.CampState in w.camps:
		if c.active:
			n += c.slots.size()
	return n


func test_max_active_cap() -> void:
	var w: SimWorld = _world()
	_player_at(w, -20.0, 10.0)
	var camps_json: Dictionary = DataStore.load_json("camps").duplicate(true)
	# Six camps of 7 around the golem: 42 wanted, 32 allowed.
	var many: Array = []
	for i: int in 6:
		var a: float = float(i) / 6.0 * TAU
		many.append({"id": "c%d" % i, "x": -20.0 + cos(a) * 12.0, "z": 10.0 + sin(a) * 12.0, "spread": 3, "members": [{"enemy": "minion", "count": 7}]})
	camps_json["camps"] = many
	var g2: WorldGen = WorldGen.new()
	g2.terrain = gen.terrain
	g2.grid = gen.grid
	g2.walk_half = gen.walk_half
	g2._camp_homes(camps_json, DataStore.load_json("enemies"))
	w.spawn_camps(g2, camps_json)
	var none: Array[Dictionary] = []
	for i: int in 10:
		w.step(none)
	assert_true(w.active_enemy_count() <= 32, "active %d <= 32" % w.active_enemy_count())
	assert_eq(w.active_enemy_count(), 28, "4 camps of 7 fit")


func test_dormant_timer_runs() -> void:
	var w: SimWorld = _world()
	var p: SimEntity = _player_at(w, -21.0, 16.0 + 20.0)
	w.spawn_camps(gen, DataStore.load_json("camps"))
	var west: SimWorld.CampState = _camp(w, "west")
	assert_true(west.active)
	var victim: int = west.slots[0].entity_id
	w.kill(victim)
	# Walk away at once: the corpse slot goes dormant with a fresh respawn timer.
	_teleport(w, p, -21.0, 16.0 + 80.0)
	assert_false(west.active)
	assert_false(west.slots[0].alive)
	var t0: int = west.slots[0].timer
	assert_eq(t0, west.respawn_ticks)
	var none: Array[Dictionary] = []
	for i: int in 30:
		w.step(none)
	assert_eq(west.slots[0].timer, t0 - 30, "timer runs while dormant")
	for i: int in t0:
		w.step(none)
	assert_true(west.slots[0].alive, "alive again after the timer")


func test_water_is_not_walkable() -> void:
	var w: SimWorld = _world()
	var b: Terrain.Bridge = gen.terrain.bridges[0]
	# Start on the bank next to the river and walk across it beside the bridge: must not end in water.
	var p: SimEntity = _player_at(w, b.x + 12.0, b.z)
	var none: Array[Dictionary] = []
	w.step([{"type": "MoveDir", "entity": p.id, "x": -1.0, "z": 0.0}] as Array[Dictionary])
	for i: int in 120:
		w.step(none)
		assert_false(gen.terrain.is_water(p.x, p.z), "golem never stands in deep water")
