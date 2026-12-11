class_name SimFixture
extends RefCounted
## Shared test setup: SimData from res://data (cached), the starting-map WorldGen (cached), worlds and golems.

static var _data: SimData
static var _gen: WorldGen


static func data() -> SimData:
	if _data == null:
		_data = SimData.from_loader(DataStore.load_json)
	return _data


static func gen() -> WorldGen:
	if _gen == null:
		_gen = WorldGen.new().build(DataStore.load_json)
	return _gen


## World on the starting map (terrain, colliders, nodes).
static func world(seed: int = 1) -> SimWorld:
	var w: SimWorld = SimWorld.new(seed)
	w.setup(gen(), data())
	return w


## Bare world like TS `new World(seed)`: terrain only (no statics), halfSize 40, no nodes.
static func bare_world(seed: int = 1) -> SimWorld:
	var w: SimWorld = SimWorld.new(seed, data())
	w.terrain = gen().terrain
	w.statics = null
	w.half_size = 40.0
	w.walk_half = 40.0
	return w


static func golem(w: SimWorld, x: float, z: float, level: int = 1) -> SimEntity:
	return w.spawn_player(GolemStats.DEFAULT_LOADOUT, x, z, level)


static func step(w: SimWorld, n: int = 1, cmds: Array[Dictionary] = []) -> void:
	for i: int in n:
		w.step(cmds if i == 0 else ([] as Array[Dictionary]))
