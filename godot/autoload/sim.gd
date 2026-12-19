extends Node
## Sim autoload: owns the world (WorldGen + SimWorld) and the fixed 30 Hz clock. Input -> command -> tick.
## Render reads `world` (prev/current positions) with `alpha`; it never writes sim state.
## Game-layer rules kept here like TS game/Game.ts: death -> Respawn after world.json death timing, at the
## bridge (outsideSpawn) until the village is repaired, then beside the well (insideSpawn).

signal ticked(events: Array[Dictionary])
signal world_ready

var gen: WorldGen
var world: SimWorld
var data: SimData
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
## Dodge / attack / skill commands sent (device smoke test).
var dodge_count: int = 0
var attack_count: int = 0
var skill_count: int = 0
## Port flag until Aşama 25 (village state machine): repaired -> respawn beside the well.
var village_repaired: bool:
	get:
		return world != null and world.village_state == "repaired"
var _respawn_timer: int = -1
var _queue: Array[Dictionary] = []
## Frame pacing (Aşama 23.6): the next due tick runs on a WorkerThreadPool thread while the frame renders
## (RenderingServer.frame_pre_draw -> frame_post_draw), so the ~4 ms step no longer lands on every other frame's main
## thread. Same commands, same order, same tick count: determinism and goldens unchanged (tests step synchronously).
## A pre-computed tick is "ahead" until the clock makes it due; its events are emitted then, on the main thread.
## Off in headless runs and with --sim-thread off (bench comparison).
## Thread safety (Aşama 23.7 audit): while the worker runs (busy()), nothing else touches the world: render, HUD,
## UI, debug probes and the save run in _process / input handling, which come after _finish_task (frame start) and
## before _pre_draw; commands only go to _queue (the worker steps a copy). Events: the worker clears world.events,
## so _pre_draw gives it a NEW array (the published one stays intact for anyone still holding it). Save: settle()
## first (wait for the worker, publish a pre-computed tick). Debug builds assert readable() at the access points.
## Stress test: tools/sim-thread-stress (threaded vs synchronous, same seed and inputs -> same state hash).
var threaded: bool = false
## Ticks run synchronously on the main thread in the last frame / pre-computed tick consumed in the last frame.
var sync_steps: int = 0
var ahead_used: int = 0
var _task: int = -1
## Görev 20e (bench): last worker tick [wall us, run us, runqueue us] for FrameProf.
var _wk_split: PackedInt64Array = PackedInt64Array()
var _ahead: int = 0
var _ahead_events: Array[Dictionary] = []
var _ahead_ms: float = 0.0
var _est_dt: float = 1.0 / 60.0
var _dts: PackedFloat32Array = PackedFloat32Array([0.0167, 0.0167, 0.0167])
var _move_x: float = 0.0
var _move_z: float = 0.0


func has_world() -> bool:
	return world != null


## A tick is running on the worker (the world must not be read or written).
func busy() -> bool:
	return _task >= 0


## The world may be read: no worker tick in flight (debug asserts at the access points).
func readable() -> bool:
	return _task < 0


## Bring the world to a finished, published tick (before a save): wait for the worker and publish a pre-computed
## tick now (its time is taken from the clock, so the tick count stays in step with real time).
func settle() -> void:
	_finish_task()
	if _ahead > 0:
		_ahead = 0
		clock.acc -= FixedStep.DT
		tick_ms = _ahead_ms
		world.events = _ahead_events
		_death_rules()
		ticked.emit(world.events)


## Görev 17: the world being played ("meadow" = data/world.json, the 300 m test / golden map; others
## data/worlds/<id>.json). A new game opens data/port/sim.json startWorld; loading a slot opens that slot's own world
## (Save checks the id again); debug --world ID overrides.
var world_id: String = "meadow"
## Launch arguments (main.gd hands over its own: on Android they come from the bench_request file, not the OS).
var launch_args: PackedStringArray = PackedStringArray()


func _args() -> PackedStringArray:
	return launch_args if not launch_args.is_empty() else OS.get_cmdline_user_args()


func _pick_world() -> String:
	var args: PackedStringArray = _args()
	var wi: int = args.find("--world")
	if OS.is_debug_build() and wi >= 0 and wi + 1 < args.size():
		return args[wi + 1]
	if Save.pending_slot != "":
		var d: Dictionary = Save.read(Save.pending_slot)
		if not d.is_empty():
			return str((d.get("world", {}) as Dictionary).get("id", "meadow"))
	# GUT runs keep the 300 m test / golden world (the tests drive this autoload)
	for arg: String in OS.get_cmdline_args():
		if arg.ends_with("gut_cmdln.gd"):
			return "meadow"
	return str(Data.json("port/sim").get("startWorld", "meadow"))


## Data loader with "world" mapped to the chosen world's definition.
func _json(name: String) -> Dictionary:
	if name == "world" and world_id != "meadow":
		return Data.json("worlds/" + world_id)
	return Data.json(name)


## Build the starting map from data and spawn the golem at the village's outside spawn (new game).
func start_new(seed: int = 1, with_camps: bool = true) -> void:
	_finish_task()
	_ahead = 0
	# Nothing from a previous world carries over (queued commands, last stick direction).
	_queue.clear()
	_move_x = 0.0
	_move_z = 0.0
	var t0: int = Time.get_ticks_msec()
	world_id = _pick_world()
	data = SimData.from_loader(_json)
	# Görev 14 debug: --region-gen streams the 300 m map's decor / nodes through RegionGen (render / sim check)
	WorldGen.force_procedural = OS.is_debug_build() and "--region-gen" in _args()
	gen = WorldGen.new().build(_json)
	world = SimWorld.new(seed)
	world.setup(gen, data)
	var sx: float = gen.spawn["x"]
	var sz: float = gen.spawn["z"]
	# Görev 17 debug: --spawn X,Z (walkthrough from the frontier's home village)
	var spi: int = _args().find("--spawn")
	if OS.is_debug_build() and spi >= 0 and spi + 1 < _args().size():
		var xz: PackedStringArray = _args()[spi + 1].split(",")
		sx = float(xz[0])
		sz = float(xz[1])
	var p: SimEntity = world.spawn_player(GolemStats.DEFAULT_LOADOUT, sx, sz)
	player_id = p.id
	if with_camps:
		world.spawn_camps(gen)
	VillageSys.setup(world, {}, with_camps)
	clock.reset()
	_respawn_timer = -1
	print("GOLEM world built in %d ms: %d decor, %d nodes, %d colliders" % [Time.get_ticks_msec() - t0, gen.layout.instances.size(), gen.nodes.size(), gen.grid.count()])
	world_ready.emit()


## Apply a command at once between ticks (Aşama 24: Bag equip / unequip / take all while a window pauses the sim).
## Same handler as queued commands (SimWorld._apply); events it makes go out with the next tick.
func command_now(cmd: Dictionary) -> void:
	if world == null:
		return
	settle()
	world._apply(cmd)


## Drop the world (main menu: nothing ticks behind it).
func clear() -> void:
	_finish_task()
	_ahead = 0
	_queue.clear()
	world = null
	paused = false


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


func attack() -> void:
	attack_count += 1
	enqueue({"type": "Attack", "entity": player_id})


func use_skill(slot: int) -> void:
	skill_count += 1
	enqueue({"type": "UseSkill", "entity": player_id, "slot": slot})


func gather(node: int) -> void:
	enqueue({"type": "Gather", "entity": player_id, "node": node})


## Respawn point: bridge (village outsideSpawn) until repaired, then beside the well (insideSpawn).
func respawn_point() -> Vector2:
	return VillageSys.respawn_point(world)


func _process(delta: float) -> void:
	if world == null:
		return
	if paused:
		frame_dt = 0.0
		clock.alpha = 1.0
		return
	frame_dt = delta
	var f0: int = Time.get_ticks_usec()
	_finish_task()
	var n: int = clock.advance(delta)
	ahead_used = 0
	if _ahead > 0 and n > 0:
		# The pre-computed tick is due now: publish it exactly where step_tick would have.
		_ahead = 0
		ahead_used = 1
		n -= 1
		tick_ms = _ahead_ms
		world.events = _ahead_events
		_death_rules()
		ticked.emit(world.events)
	sync_steps = n
	for i: int in n:
		step_tick()
	if _ahead > 0:
		# Mispredicted (short frame): the world is one tick ahead; draw it as is until the tick is due.
		clock.alpha = 0.0
	_dts[Engine.get_process_frames() % 3] = delta
	_est_dt = minf(_dts[0], minf(_dts[1], _dts[2])) * 0.95
	process_ms = float(Time.get_ticks_usec() - f0) / 1000.0


## frame_pre_draw: start the tick that will be due next frame on a worker (main thread is busy drawing).
func _pre_draw() -> void:
	if not threaded or world == null or paused or _ahead > 0 or _task >= 0:
		return
	# Aşama 28: start the worker when the tick is due within 90 % of a step (was 100 % with a 0.95 frame estimate:
	# at 60 Hz the vsync jitter left acc + est just short of DT, ~20 % of the ticks ran on the main thread in the
	# frame they fell due and those frames missed vsync -> 1 % low ~35). A mispredicted tick only draws the next
	# state one frame early (clock.alpha = 0); the state sequence is identical (sim-thread-stress).
	if clock.acc + _est_dt < FixedStep.DT * 0.9:
		return
	var cmds: Array[Dictionary] = _queue.duplicate()
	_queue.clear()
	# The worker clears world.events: give it its own array (the last published one stays as it was emitted).
	world.events = [] as Array[Dictionary]
	_task = WorkerThreadPool.add_task(_worker_step.bind(cmds), true, "sim_tick")


func _worker_step(cmds: Array[Dictionary]) -> void:
	var t0: int = Time.get_ticks_usec()
	var s0: PackedInt64Array = FrameProf.sched()
	world.step(cmds)
	_ahead_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	# Görev 20e (bench): this worker tick's run / runqueue split, added to FrameProf on the main thread
	var s1: PackedInt64Array = FrameProf.sched()
	if s0.size() == 2 and s1.size() == 2:
		_wk_split = PackedInt64Array([Time.get_ticks_usec() - t0, (s1[0] - s0[0]) / 1000, (s1[1] - s0[1]) / 1000])


## frame_post_draw (or the next frame's start): collect the worker tick.
func _finish_task() -> void:
	if _task < 0:
		return
	var fp: int = FrameProf.now()
	var s0: PackedInt64Array = FrameProf.sched()
	WorkerThreadPool.wait_for_task_completion(_task)
	FrameProf.add_sched("wait", s0, fp)
	FrameProf.lap("sim_wait", fp)
	if _wk_split.size() == 3:
		FrameProf.add_split("wk", _wk_split[0], _wk_split[1], _wk_split[2])
		_wk_split = PackedInt64Array()
	_task = -1
	_ahead = 1
	_ahead_events = world.events.duplicate()


func _ready() -> void:
	threaded = DisplayServer.get_name() != "headless"
	RenderingServer.frame_pre_draw.connect(_pre_draw)
	RenderingServer.frame_post_draw.connect(_finish_task)


## One fixed tick: queued commands -> world.step, death/respawn rule, events out.
func step_tick() -> void:
	var t0: int = Time.get_ticks_usec()
	var s0: PackedInt64Array = FrameProf.sched()
	var cmds: Array[Dictionary] = _queue.duplicate()
	_queue.clear()
	# A new events array per tick (as on the worker path): an array published earlier is never cleared under a holder.
	world.events = [] as Array[Dictionary]
	world.step(cmds)
	tick_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	FrameProf.add_sched("tk", s0, t0)  # Görev 20e (bench): run / runqueue / blocked of the main-thread tick
	FrameProf.lap("sim_tick_main", t0)
	_death_rules()
	ticked.emit(world.events)


func _death_rules() -> void:
	for ev: Dictionary in world.events:
		if ev["type"] == "playerDied" and int(ev["id"]) == player_id:
			_respawn_timer = maxi(1, int(I32.js_round(float(SimWorld.TICK_RATE) * data.death_respawn_sec())))
	if _respawn_timer > 0:
		_respawn_timer -= 1
		if _respawn_timer == 0:
			var at: Vector2 = respawn_point()
			enqueue({"type": "Respawn", "entity": player_id, "x": float(at.x), "z": float(at.y)})
			_respawn_timer = -1


func alpha() -> float:
	return clock.alpha
