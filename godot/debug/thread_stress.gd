extends SceneTree
## Sim thread stress test (Aşama 23.7, tools/sim-thread-stress): the same seed and the same bot inputs, run once
## synchronously and once with the worker tick (Sim._pre_draw / _finish_task, like the game's frame_pre_draw /
## frame_post_draw), with jittered frame times and a save every few seconds while a worker tick may be in flight.
## Bot: decides only in Sim.ticked (published state), so both runs see the same commands at the same ticks.
## Per-tick asserts: tick +1, world readable, published events untouched after publish, positions/HP finite and in
## range, unique ids. Prints GOLEM_STRESS checkpoints (hash every 1800 ticks) and the final hashes; exit code 1 on
## any failure. Args (after --): ticks N (default 18000 = 10 min), seed S.

var _ticks: int = 18000
var _seed: int = 7
var _fails: Array[String] = []
var _last_tick: int = 0
var _prev_events: Array = []
var _prev_size: int = 0
var _checkpoints: Array[String] = []
var _saves: int = 0
var _saves_busy: int = 0
var _ahead_frames: int = 0
var _kills: int = 0
var _gains: int = 0


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i: int in args.size() - 1:
		if args[i] == "ticks":
			_ticks = int(args[i + 1])
		elif args[i] == "seed":
			_seed = int(args[i + 1])
	var sim: Node = root.get_node("Sim")
	var t0: int = Time.get_ticks_msec()
	var a: Array = _run(sim, false)
	var t1: int = Time.get_ticks_msec()
	var b: Array = _run(sim, true)
	var t2: int = Time.get_ticks_msec()
	print("GOLEM_STRESS sync: ticks %d hash %s (%d ms); both runs: %d kills, %d loot gains" % [_ticks, a[0], t1 - t0, _kills, _gains])
	print("GOLEM_STRESS thread: ticks %d hash %s (%d ms), worker ticks used %d, saves %d (%d with a tick in flight)" % [_ticks, b[0], t2 - t1, _ahead_frames, _saves, _saves_busy])
	var cp_a: Array = a[1]
	var cp_b: Array = b[1]
	for i: int in mini(cp_a.size(), cp_b.size()):
		if cp_a[i] != cp_b[i]:
			_fails.append("checkpoint %d differs: %s / %s" % [i, cp_a[i], cp_b[i]])
			break
	if a[0] != b[0]:
		_fails.append("final hash differs")
	for f: String in _fails.slice(0, 10):
		print("GOLEM_STRESS FAIL ", f)
	print("GOLEM_STRESS %s: %d checkpoints equal, %d failures" % ["OK" if _fails.is_empty() else "FAIL", mini(cp_a.size(), cp_b.size()), _fails.size()])
	# One-line summary (tools/sim-thread-stress prints it last; no log reading needed).
	print("GOLEM_STRESS SUMMARY seed %d ticks %d hash %s errors %d time %d s" % [_seed, _ticks, "equal" if a[0] == b[0] else "DIFFERENT", _fails.size(), (t2 - t0) / 1000])
	quit(0 if _fails.is_empty() else 1)


func _run(sim: Node, threaded: bool) -> Array:
	sim.start_new(_seed, true)
	sim.threaded = threaded
	var p: SimEntity = sim.player()
	p.level = 15
	_last_tick = sim.world.tick
	_prev_events = []
	_prev_size = 0
	_checkpoints = []
	var cb: Callable = _on_ticked.bind(sim)
	sim.ticked.connect(cb)
	var jit: Rng = Rng.new(99)
	var frame: int = 0
	while sim.world.tick < _ticks:
		# Frame times like a 60 Hz device with hitches: 12-24 ms, every 97th frame 70 ms.
		var dt: float = 0.012 + 0.012 * jit.next()
		if frame % 97 == 0:
			dt = 0.07
		sim._process(dt)
		if sim.ahead_used > 0:
			_ahead_frames += 1
		# UI / render phase on the main thread: the world must be readable here.
		if not sim.readable():
			_fails.append("not readable after _process (tick %d)" % sim.world.tick)
		sim._pre_draw()
		# Draw phase: a worker tick may run now. A save here must wait for it (Save -> Sim.settle()).
		if frame % 211 == 0:
			if sim.busy():
				_saves_busy += 1
			_saves += 1
			if root.get_node("Save").save_golem("stress") != OK:
				_fails.append("save failed (tick %d)" % sim.world.tick)
		# frame_post_draw collects the tick on most frames; sometimes it is left to the next frame's start.
		if jit.next() < 0.8:
			sim._finish_task()
		frame += 1
	sim.settle()
	sim.ticked.disconnect(cb)
	sim.threaded = false
	return [_hash(sim.world), _checkpoints.duplicate()]


func _on_ticked(events: Array[Dictionary], sim: Node) -> void:
	var w: SimWorld = sim.world
	if not sim.readable():
		_fails.append("ticked while a worker tick is in flight (tick %d)" % w.tick)
	if w.tick != _last_tick + 1:
		_fails.append("tick jumped %d -> %d" % [_last_tick, w.tick])
	_last_tick = w.tick
	if _prev_events.size() != _prev_size:
		_fails.append("published events changed after publish (tick %d)" % w.tick)
	if is_same(events, _prev_events) and not events.is_empty():
		_fails.append("events array reused (tick %d)" % w.tick)
	for ev: Dictionary in events:
		if ev["type"] == "death" and int(ev["id"]) != sim.player_id:
			_kills += 1
		elif ev["type"] == "lootGain":
			_gains += 1
	_prev_events = events
	_prev_size = events.size()
	if w.tick % 30 == 0:
		_consistency(w)
	if w.tick % 1800 == 0:
		_checkpoints.append(_hash(w))
	_bot(sim, w)


func _consistency(w: SimWorld) -> void:
	for e: SimEntity in w.entities.values():
		if not (is_finite(e.x) and is_finite(e.z) and is_finite(e.y) and is_finite(e.hp)):
			_fails.append("non-finite entity %d at tick %d" % [e.id, w.tick])
		if e.hp > e.max_hp + 0.001:
			_fails.append("hp over max: entity %d tick %d" % [e.id, w.tick])
		if e.id >= w.next_id:
			_fails.append("id %d >= next_id %d" % [e.id, w.next_id])


## Bot: walk to the nearest living enemy (else circle), attack every 8 ticks, skills in turn, dodge now and then.
func _bot(sim: Node, w: SimWorld) -> void:
	var p: SimEntity = sim.player()
	if p == null or p.dead_ticks > 0:
		return
	var best: SimEntity = null
	var bd: float = 40.0 * 40.0
	for e: SimEntity in w.entities.values():
		if e.kind != "enemy" or e.dead_ticks > 0:
			continue
		var d: float = (e.x - p.x) * (e.x - p.x) + (e.z - p.z) * (e.z - p.z)
		if d < bd:
			bd = d
			best = e
	var dx: float = 0.0
	var dz: float = 0.0
	if best != null:
		if bd > 2.0 * 2.0:
			var l: float = sqrt(bd)
			dx = snappedf((best.x - p.x) / l, 0.25)
			dz = snappedf((best.z - p.z) / l, 0.25)
	else:
		var a: float = float(w.tick / 90) * 0.7
		dx = snappedf(cos(a), 0.25)
		dz = snappedf(sin(a), 0.25)
	sim.set_move_dir(dx, dz)
	if w.tick % 8 == 0:
		sim.attack()
	if w.tick % 75 == 0:
		sim.use_skill((w.tick / 75) % 4)
	if w.tick % 233 == 0:
		sim.dodge()


func _hash(w: SimWorld) -> String:
	var ids: Array = w.entities.keys()
	ids.sort()
	var a: Array = [w.tick, w.next_id, w.rng.state, w.loot_rng.state]
	for id: int in ids:
		var e: SimEntity = w.entities[id]
		a.append([e.id, e.kind, e.def_id, e.x, e.z, e.y, e.facing, e.hp, e.dead_ticks, e.level, e.xp, e.gold, e.inventory.size(), e.pending_loot.size()])
	var h: HashingContext = HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(var_to_bytes(a))
	return h.finish().hex_encode().substr(0, 16)
