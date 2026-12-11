extends Node
## Sim autoload: owns the world (WorldGen + SimWorld) and the fixed 30 Hz clock. Input -> command -> tick.
## Render reads `world` (prev/current positions) with `alpha`; it never writes sim state.

signal ticked(events: Array[Dictionary])
signal world_ready

var gen: WorldGen
var world: SimWorld
var clock: FixedStep = FixedStep.new()
var player_id: int = 0
## Paused: no ticks; render receives dt = 0 (effect timers reset, see render/fx_timer.gd).
var paused: bool = false
## Real frame time handed to render this frame (0 while paused).
var frame_dt: float = 0.0
## Last tick's wall time (ms) for the bench.
var tick_ms: float = 0.0
## Wall time of this frame's Sim._process (all ticks), ms.
var process_ms: float = 0.0
## Dodge commands received (device smoke test).
var dodge_count: int = 0
var _queue: Array[Dictionary] = []
var _move_x: float = 0.0
var _move_z: float = 0.0


func has_world() -> bool:
	return world != null


## Build the starting map from data and spawn the golem at the village's outside spawn (new game).
func start_new(seed: int = 1, with_camps: bool = true) -> void:
	var t0: int = Time.get_ticks_msec()
	gen = WorldGen.new().build(Data.json)
	world = SimWorld.new(seed)
	world.setup(gen, Data.json("activation"), Data.json("enemies"))
	var stats: Dictionary = GolemStats.compute(Data.json("limbs"), Data.json("levels"), GolemStats.DEFAULT_LOADOUT, 1)
	var p: SimEntity = world.spawn_player(stats, gen.spawn["x"], gen.spawn["z"])
	player_id = p.id
	if with_camps:
		world.spawn_camps(gen, Data.json("camps"))
	clock.reset()
	print("GOLEM world built in %d ms: %d decor, %d nodes, %d colliders" % [Time.get_ticks_msec() - t0, gen.layout.instances.size(), gen.nodes.size(), gen.grid.count()])
	world_ready.emit()


func player() -> SimEntity:
	return world.get_entity(player_id) if world != null else null


func enqueue(cmd: Dictionary) -> void:
	_queue.append(cmd)


## Stick direction in world space; sent as MoveDir only when it changed (like TouchInput.update).
func set_move_dir(x: float, z: float) -> void:
	if x == _move_x and z == _move_z:
		return
	_move_x = x
	_move_z = z
	enqueue({"type": "MoveDir", "entity": player_id, "x": x, "z": z})


func dodge() -> void:
	dodge_count += 1
	enqueue({"type": "Dodge", "entity": player_id})


func _process(delta: float) -> void:
	if world == null:
		return
	if paused:
		frame_dt = 0.0
		clock.alpha = 1.0
		return
	frame_dt = delta
	var f0: int = Time.get_ticks_usec()
	var n: int = clock.advance(delta)
	for i: int in n:
		var t0: int = Time.get_ticks_usec()
		var cmds: Array[Dictionary] = _queue.duplicate()
		_queue.clear()
		world.step(cmds)
		tick_ms = float(Time.get_ticks_usec() - t0) / 1000.0
		ticked.emit(world.events)
	process_ms = float(Time.get_ticks_usec() - f0) / 1000.0


func alpha() -> float:
	return clock.alpha
