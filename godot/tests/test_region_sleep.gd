extends GutTest
## Görev 15 regional simulation on a synthetic 4 x 4 km world: camps and villages of non-resident regions sleep
## (no per-tick work) and catch up from the world tick on wake with exactly the states of ticking them; camp
## members keep their HP and count across leave / return (no copies); schema-5 region saves (RegionSave) bring
## gathered nodes, regrow times and camp members back after a full close / reopen; the per-tick cost does not grow
## with the number of far camps.

const TT := preload("res://tests/test_terrain_tiles.gd")
const HALF: float = 2000.0
const SYN: String = "user://t15_world_h.bin"
const CAMP0 := Vector2(-1700.0, -1700.0)

static var _pack_done: bool = false


func _terrain() -> Terrain:
	if not _pack_done:
		var tile: PackedByteArray = TT._syn_tile(0, 0)
		var n: int = int(HALF * 2.0 / 0.5) + 1
		assert_eq(TilePack.write(SYN, TilePack.KIND_F32, 1, n, 0.5, -HALF, 128.0, null, func(_cx: int, _cz: int) -> PackedByteArray: return tile), "")
		_pack_done = true
	return Terrain.new({"heightTiles": SYN, "bitmapHalf": HALF, "seed": 1})


## Streamed synthetic world: golem at `start`, `ncamps` camps on a grid over the map (camp 0 at CAMP0), the data
## villages (the start village near the origin, with its raiders).
func _world(sleep: bool, start: Vector2, ncamps: int = 12) -> SimWorld:
	var g: WorldGen = WorldGen.new()
	g.space = WorldSpace.from_data({"id": "syn4k", "halfSize": HALF, "walkHalf": HALF - 10.0, "regionSize": 128.0}, {})
	g.terrain = _terrain()
	g.half_size = HALF
	g.walk_half = HALF - 10.0
	g.base_colliders = Colliders.new()
	g.grid = StaticGrid.new(g.base_colliders)
	var theme: Dictionary = DataStore.load_json("themes")[DataStore.load_json("world")["theme"]]
	g.regions = RegionGen.create(77, g.space, g.terrain, theme, DataStore.load_json("nodes"), DataStore.load_json("colliders")["models"], HALF - 10.0)
	var w: SimWorld = SimWorld.new(3, SimFixture.data())
	w.setup(g, SimFixture.data())
	assert_true(w.region_sleep, "a 4 km world sleeps by region")
	w.region_sleep = sleep
	w.debug_invulnerable = true  # the golem stands among a camp for a while: no death / respawn detour
	w.spawn_player(GolemStats.DEFAULT_LOADOUT, start.x, start.y)
	var src: Array = SimFixture.data().camps["camps"]
	var defs: Array = []
	for i: int in ncamps:
		var d: Dictionary = (src[i % src.size()] as Dictionary).duplicate(true)
		d["id"] = "c%d" % i
		d.erase("points")
		var gx: int = i % 20
		var gz: int = i / 20
		d["x"] = CAMP0.x + float(gx) * 180.0
		d["z"] = CAMP0.y + float(gz) * 180.0
		defs.append(d)
	w.spawn_camps_from_defs(defs)
	VillageSys.setup(w, {}, true)
	return w


func _player(w: SimWorld) -> SimEntity:
	return w.get_entity(w.region_focus)


## Golem jumps to (x, z) and one tick runs (regions follow).
func _go(w: SimWorld, x: float, z: float, ticks: int = 1, ev: Array = []) -> void:
	var p: SimEntity = _player(w)
	p.x = x
	p.z = z
	p.target_x = x
	p.target_z = z
	p.move_active = false
	p.hp = p.max_hp
	for i: int in ticks:
		w.step([])
		for e: Dictionary in w.events:
			if str(e["type"]) in ["villageStage", "villageState"]:
				ev.append(str(e["type"]) + ":" + str(e.get("stage", e.get("state", ""))))


## Camp + village state signature (members by slot: alive, timer, hp; live entity HP and count).
func _sig(w: SimWorld) -> PackedStringArray:
	w.catch_up_frozen()
	var out: PackedStringArray = PackedStringArray()
	for c: SimWorld.CampState in w.camps:
		var line: String = "%s %s" % [c.id, c.active]
		for s: SimWorld.CampSlot in c.slots:
			var hp: float = s.hp
			if s.entity_id != 0:
				var e: SimEntity = w.get_entity(s.entity_id)
				hp = e.hp if e != null else -2.0
			line += " [%s %d %.2f]" % [s.alive, s.timer, hp]
		out.append(line)
	for v: SimWorld.VillageSim in w.villages:
		out.append("village %s %s %d" % [v.id, v.state, v.t])
	return out


func _camp_entities(w: SimWorld, id: String) -> int:
	var n: int = 0
	for e: SimEntity in w.entities.values():
		if e.camp_id == id and w.is_alive(e):
			n += 1
	return n


## Fight at camp 0 (one member hurt, one killed), repair the village, go far away for long, come back.
func _scenario(w: SimWorld, ev: Array) -> void:
	VillageSys.force_state(w, "start", "repairing")
	_go(w, CAMP0.x + 6.0, CAMP0.y, 40, ev)
	var c0: SimWorld.CampState = w.camps[0]
	assert_true(c0.active, "camp 0 active by the golem")
	var a: SimEntity = w.get_entity(c0.slots[0].entity_id)
	var b: SimEntity = w.get_entity(c0.slots[1].entity_id)
	a.hp = a.max_hp * 0.5
	w.kill(b.id)
	_go(w, CAMP0.x + 6.0, CAMP0.y, 200, ev)
	_go(w, CAMP0.x + 6.0, CAMP0.y + 160.0, 30, ev)  # neighbour region: camp 0 stays resident
	for k: int in 12:  # 1.2 km north-east in 100 m jumps
		_go(w, CAMP0.x + 100.0 * float(k), CAMP0.y + 100.0 * float(k), 1, ev)
	_go(w, CAMP0.x + 1200.0, CAMP0.y + 1200.0, 6000, ev)
	for k: int in range(11, -1, -1):
		_go(w, CAMP0.x + 100.0 * float(k), CAMP0.y + 100.0 * float(k), 1, ev)
	_go(w, CAMP0.x + 6.0, CAMP0.y, 30, ev)


func test_far_regions_sleep_and_wake_with_the_ticked_states() -> void:
	var a: SimWorld = _world(true, CAMP0 + Vector2(6, 0))
	var b: SimWorld = _world(false, CAMP0 + Vector2(6, 0))
	assert_lt(a.camps_live.size(), a.camps.size(), "far camps asleep")
	assert_eq(b.camps_live.size(), b.camps.size())
	var ea: Array = []
	var eb: Array = []
	_scenario(a, ea)
	_scenario(b, eb)
	assert_eq(_sig(a), _sig(b), "sleeping + catch-up == ticking every camp and village")
	# the asleep village's stage events come with its catch-up (here: _sig before the save)
	for e: Dictionary in a.events:
		if str(e["type"]) in ["villageStage", "villageState"]:
			ea.append(str(e["type"]) + ":" + str(e.get("stage", e.get("state", ""))))
	assert_eq(ea, eb, "same village events")
	assert_true(eb.has("villageState:repaired"), "the village finished its repair (asleep in a)")
	var c0: SimWorld.CampState = a.camps[0]
	assert_true(c0.active)
	assert_eq(_camp_entities(a, "c0"), a.camp_alive_count(c0), "no copies: one entity per living member")
	var hurt: SimEntity = a.get_entity(c0.slots[0].entity_id)
	assert_almost_eq(hurt.hp, hurt.max_hp * 0.5 + 0.0, hurt.max_hp * 0.5, "HP kept across sleep (regen only)")
	assert_lt(hurt.hp, hurt.max_hp, "not reset to full")


func test_save_close_reopen_keeps_nodes_camps_and_regrow() -> void:
	var a: SimWorld = _world(true, CAMP0 + Vector2(6, 0))
	_go(a, CAMP0.x + 6.0, CAMP0.y, 40)
	var c0: SimWorld.CampState = a.camps[0]
	var m0: SimEntity = a.get_entity(c0.slots[0].entity_id)
	m0.hp = m0.max_hp * 0.4
	a.kill(c0.slots[2].entity_id)
	_go(a, CAMP0.x + 6.0, CAMP0.y, 200)
	# gather the nearest node
	var p: SimEntity = _player(a)
	var ni: int = ProgressSys.nearest_node(a, p.x, p.z, 300.0)
	assert_gte(ni, 0)
	var nid: String = a.nodes[ni]["id"]
	_go(a, float(a.nodes[ni]["x"]) + 1.0, float(a.nodes[ni]["z"]))
	ni = ProgressSys.nearest_node(a, p.x, p.z, 2.0)
	ProgressSys.start_gather(a, p, ni)
	for i: int in 400:
		a.step([])
		if p.gather_node < 0:
			break
	assert_false(ProgressSys.node_ready(a, ni))
	# leave: camp 0 and the node's cell unload
	for k: int in 8:
		_go(a, CAMP0.x + 150.0 * float(k), CAMP0.y)
	_go(a, CAMP0.x + 1200.0, CAMP0.y, 20)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(RegionSave.save(a)))
	var reg_count: int = saved.size()
	assert_gt(reg_count, 0)
	assert_true(JSON.stringify(saved).contains(nid), "gathered node saved by id")
	assert_true(JSON.stringify(saved).contains("\"c0\""), "camp 0 changes saved")
	# full close / reopen: a fresh world, golem where it was, then the slot
	var c: SimWorld = _world(true, Vector2(CAMP0.x + 1200.0, CAMP0.y))
	RegionSave.apply(c, saved)
	assert_eq(JSON.stringify(JSON.parse_string(JSON.stringify(RegionSave.save(c)))), JSON.stringify(saved), "reopened world saves the same changes")
	# both walk back to the camp: same members, HP and timers; the node still gathered, then regrows on time
	for w: SimWorld in [a, c]:
		for k: int in range(7, -1, -1):
			_go(w, CAMP0.x + 150.0 * float(k), CAMP0.y)
		_go(w, CAMP0.x + 6.0, CAMP0.y, 20)
	var sa: PackedStringArray = _sig(a)
	var sc: PackedStringArray = _sig(c)
	assert_eq(sc[0], sa[0], "camp 0 after reopen == never closed")
	assert_eq(_camp_entities(c, "c0"), c.camp_alive_count(c.camps[0]))
	var left: int = -1
	for i: int in c.nodes.size():
		if not c.nodes[i].is_empty() and c.nodes[i]["id"] == nid:
			left = c.node_regrow_at[i] - c.tick
			assert_false(ProgressSys.node_ready(c, i), "still gathered after reopen")
	var left_a: int = -1
	for i: int in a.nodes.size():
		if not a.nodes[i].is_empty() and a.nodes[i]["id"] == nid:
			left_a = a.node_regrow_at[i] - a.tick
	assert_gt(left, 0)
	assert_eq(left, left_a, "same regrow time left")
	# old slot (no regions): nothing applied, defaults
	var d: SimWorld = _world(true, CAMP0 + Vector2(6, 0))
	RegionSave.apply(d, {})
	assert_eq(RegionSave.save(d).size(), 0)


func test_load_order_does_not_change_states() -> void:
	var p: SimWorld = _world(true, Vector2(0, 0))
	var q: SimWorld = _world(true, Vector2(0, 0))
	for k: int in 8:
		_go(p, 0.0, 120.0 * float(k), 50)
	for k: int in 8:
		_go(p, 120.0 * float(k), 840.0, 50)
	for k: int in 8:
		_go(q, 120.0 * float(k), 0.0, 50)
	for k: int in 8:
		_go(q, 840.0, 120.0 * float(k), 50)
	_go(p, 840.0, 840.0, 100)
	_go(q, 840.0, 840.0, 100)
	assert_eq(p.tick, q.tick)
	assert_eq(_sig(p), _sig(q), "camp / village states do not depend on the path (load order)")


func test_cost_does_not_grow_with_far_camps() -> void:
	var out: Array = []
	for n: int in [20, 400]:
		var at: Vector2 = CAMP0 + Vector2(180.0 * 10.0 + 40.0, 0.0)  # among the first camp row
		var w: SimWorld = _world(true, at, n)
		_go(w, at.x, at.y, 30)
		var t0: int = Time.get_ticks_usec()
		_go(w, at.x, at.y, 300)
		var us: float = float(Time.get_ticks_usec() - t0) / 300.0
		out.append([n, w.camps_live.size(), us, w.entities.size()])
		assert_lte(w.camps_live.size(), 4, "only camps of resident cells are live")
	gut.p("T15 COST far camps %d: live %d, %.1f us/tick, %d entities | far camps %d: live %d, %.1f us/tick, %d entities" % [out[0][0], out[0][1], out[0][2], out[0][3], out[1][0], out[1][1], out[1][2], out[1][3]])
	assert_lt(float(out[1][2]), float(out[0][2]) * 2.0 + 200.0, "per-tick cost ~flat with 20x more far camps")
