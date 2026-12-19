extends Node
## Walkthrough bench (Aşama 23.8; real gameplay, not the synthetic fight ring): from the NEW-GAME start (normal
## Sim.start_new, normal world, normal camps) the golem walks a fixed route — bridge -> north road -> ruined village ->
## south / west road -> southwest camp -> west camp -> forest (off road) -> east camp — and fights at each camp
## (hold-to-attack + skills while an enemy is near, at most FIGHT_MAX s per camp), west forest road out and back,
## then back through the village to the bridge (~2.5 min). HP is topped up (bench only).
## Measures from the very first frame after the scene is ready: first-30-s hitches (> 50 / > 100 ms, worst), frame
## time percentiles, average FPS, 1 % low, the 10 worst frames (time, leg, position), per-leg stats (FPS, worst frame,
## GPU, draws), CPU main (process / render setup) and sim, GPU ms, draw calls, primitives, shadow-pass draws.
## Then an A/B diagnosis at the heaviest leg's spot (DIAG_S each): base, no shadows, no decor (trees / houses / rocks),
## no glow, no VFX, no fog — the GPU-ms difference names the cost (shadow pass, canopy overdraw, post).
## Start: echo "--walkthrough --time 12 --time-scale 0" > files/bench_request (tools/godot-check --walkthrough).
## Result: GOLEM_WALK {json} + user://walkthrough.json.

const SPEED_CAP: float = 1.0
const FIGHT_R: float = 10.0
const FIGHT_MAX: float = 26.0
const MAX_T: float = 210.0
const DIAG_S: float = 4.0
const DIAG: PackedStringArray = ["base", "noshadow", "nodecor", "noglow", "novfx", "nofog", "nocover", "nomist", "terrainflat", "t_surf", "t_two", "t_ral", "t_lowpath"]
## Görev 07: A/B steps (main.gd --diag-list); f_<family> hides that decor family (trees, bush, rocks, props, house,
## camp, lights, gothic, proc), s_small = no shadow from small decor (only trees / houses / big rocks cast).
var diag_list: PackedStringArray = DIAG

var main: Node3D
## Aşama 32.1: --diag-at X,Z = no route: park the golem at (X, Z), settle DIAG_SETTLE s, run only the A/B diagnosis
## (shader A/B on the phone in ~1.5 min). t_lowpath flips the Low terrain path (terrainLow) on / off.
var diag_at: Vector2 = Vector2.INF
const DIAG_SETTLE: float = 8.0
## Aşama 30.5+31: > 0 = repeat the route until this many seconds (sustained / thermal run); per-minute FPS.
var soak_s: float = 0.0
## Aşama 32.3b-2: movement mix on the legs without a camp (6 s cycle: walk 0.45 for 1.5 s, run, dodge at 4 s, a 0.4 s
## reversal at 4.8 s = quick turn), plus memory / chunk samples (start, each leg, end) for growth and release.
var move_mix: bool = false
## Görev 17 (--walk-route frontier): long legs walked by Travel (NavGraph route computed on a worker thread like the
## map, then the sim's sliced segments): frontier home -> Orin's village -> the meeting point. Legs [name, [target], "T"].
var travel_route: bool = false
## Görev 20f (--walk-route village): fight the village raiders (invaded start) until none is left, then walk the village
## ~60 s (the Minimum freeze after the raid; spawn next to the village with --spawn).
var village_route: bool = false
var _task: int = -1
var _task_res: Dictionary = {}
var _travel_wait: float = 0.0
var _travel_issued: bool = false
## Görev 20h: route requests of the current travel leg (an unreachable target ends the leg after TRAVEL_TRIES).
var _travel_tries: int = 0
const TRAVEL_TRIES: int = 20
var _mix_t: float = 0.0
var _mix_dodges: int = 0
var _mem: Array = []
var _laps: int = 0
var _min_frames: PackedFloat32Array = PackedFloat32Array()
var _min_ms: PackedFloat32Array = PackedFloat32Array()
var _legs: Array = []
var _leg: int = 0
var _wp: int = 0
var _t: float = 0.0
var _fight_t: float = 0.0
var _start_ms: int = 0
var _stuck_t: float = 0.0
var _stuck_p: Vector2 = Vector2.ZERO
var _side_t: float = 0.0
var _side: float = 1.0
var _skill: int = 0
var _idle_t: float = 0.0
var _prev: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
## Görev 11: pipeline compilations (mesh + surface + draw + specialization) so far: spike rows carry the per-frame
## delta (a new pipeline / ubershader fallback shows as a GPU burst), the result the route total.
var _pipe_prev: int = -1
var _pipe_route: int = 0
var _done: bool = false
## per frame: [t, ms, leg, x, z, gpu, draws, prims, shadow_draws, cpu_process, cpu_render, sim]
var _rows: Array[PackedFloat32Array] = []
var _diag_i: int = -1
var _diag_t: float = 0.0
var _diag: Dictionary = {}
var _diag_acc: Array = [0.0, 0.0, 0.0, 0, 0.0]
var _result: Dictionary = {}
## ms since engine start when the player gets control (after the loading screen / pre-warm).
var _load_ms: int = -1
var _leg_t0: PackedFloat32Array = PackedFloat32Array([0.0])
## Frames > 50 ms with what changed since the previous frame (lights, live particles, visible enemies, chunks).
var _spikes: Array = []
## Sim event types seen this frame (spike attribution).
var _ev_types: PackedStringArray = PackedStringArray()
## usec stamps: [prev frame end (tail node), this frame start (head node)] filled by Stamp nodes.
var _ts: Array = [0, 0, 0]
var _last_split: String = ""
## Görev 20d: FrameProf main-thread items (ms, >= 1 ms) taken at this node per frame; a spike row carries this
## frame's ("prof") and the previous take ("prof_prev"), the spike frame's work straddles the two.
var _last_prof: String = ""
var _fr_s0: PackedInt64Array = PackedInt64Array()
var _fr_t0: int = 0


func _ready() -> void:
	_start_ms = Time.get_ticks_msec()
	get_tree().root.set_meta("bench_drive", true)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	_legs = route()
	FrameProf.on = true
	FrameProf.take()
	# Frame split for spikes: a head node (runs first) and a tail node (runs last) stamp the time.
	var head: Stamp = Stamp.new(_ts, 1)
	head.process_priority = -100000
	var tail: Stamp = Stamp.new(_ts, 2)
	tail.process_priority = 100000
	get_tree().root.add_child.call_deferred(head)
	get_tree().root.add_child.call_deferred(tail)
	Sim.ticked.connect(func(evs: Array[Dictionary]) -> void:
		for ev: Dictionary in evs:
			if _ev_types.size() < 12 and not str(ev["type"]) in _ev_types:
				_ev_types.append(str(ev["type"])))
	print("GOLEM walkthrough start: %d legs %s, time %.1f" % [_legs.size(), str(_legs.map(func(l: Array) -> String: return str(l[0]))), DayNight.hour])


## Route legs: [name, waypoints (Vector2), camp id or ""]. Waypoints follow the road polylines of data/world.json.
func route() -> Array:
	var g: WorldGen = Sim.gen
	if village_route:
		var vd: Dictionary = g.world_def["village"]
		var vcen: Vector2 = Vector2(float(vd["x"]), float(vd["z"]))
		var loop: Array = []
		for i: int in 6:
			loop.append_array([vcen + Vector2(6, 4), vcen + Vector2(-6, 5), vcen + Vector2(-5, -6), vcen + Vector2(5, -5)])
		return [["village_fight", [vcen], "V"], ["village_after", loop, ""]]
	if travel_route:
		var v0: Dictionary = g.world_def["village"]
		var meet: Vector2 = Vector2(880, -880)
		for d: Dictionary in Sim.world.space.dungeons:
			if (d.get("entrance", {}) as Dictionary).has("x"):
				meet = Vector2(float(d["entrance"]["x"]), float(d["entrance"]["z"]))
		# Görev 20h: a far camp fight first: of the camps > 300 m from Orin, nearest the start first, the first whose
		# approach point (dry ground 12 m short of the camp, start side) the map route reaches; then Orin, the meeting
		# point. (The ford camp: the map route reaches its approach but the golem's travel stalls at the river bank,
		# 140 m short; frontier start -620,620 picks the waystone camp.)
		var orin: Vector2 = Vector2(float(v0["x"]), float(v0["z"]))
		var start: Vector2 = Vector2(Sim.player().x, Sim.player().z)
		var cands: Array = []
		for c: SimWorld.CampState in Sim.world.camps:
			if Vector2(c.x, c.z).distance_to(orin) > 300.0:
				cands.append(c)
		cands.sort_custom(func(a: SimWorld.CampState, b: SimWorld.CampState) -> bool: return Vector2(a.x, a.z).distance_to(start) < Vector2(b.x, b.z).distance_to(start))
		var legs: Array = []
		var nav: NavGraph = MapWindow._nav_graph()
		for c: SimWorld.CampState in cands:
			var fc: Vector2 = Vector2(c.x, c.z)
			var ap: Vector2 = fc + (start - fc).normalized() * 12.0
			var dry: PackedFloat64Array = Sim.world.nearest_dry(ap.x, ap.y, Sim.player().radius)
			if dry.size() == 2:
				ap = Vector2(dry[0], dry[1])
			if bool(nav.route(start, ap).get("reached", false)):
				legs.append_array([["to_camp_" + c.id, [ap], "T"], ["camp_" + c.id, [fc], c.id]])
				break
		legs.append(["to_orin", [orin], "T"])
		legs.append(["to_meeting", [meet], "T"])
		return legs
	var roads: Dictionary = {}
	for r: Dictionary in g.world_def["terrain"]["roads"]:
		var pts: Array[Vector2] = []
		for q: Array in r["points"]:
			pts.append(Vector2(float(q[0]), float(q[1])))
		roads[r["id"]] = pts
	var camps: Dictionary = {}
	for c: SimWorld.CampState in Sim.world.camps:
		camps[c.id] = Vector2(c.x, c.z)
	var v: Dictionary = g.world_def["village"]
	var vc: Vector2 = Vector2(float(v["x"]), float(v["z"]))
	var p: SimEntity = Sim.player()
	var north: Array[Vector2] = roads["north"]
	# Spawn is by the bridge on the north road: walk it back toward the village.
	var start_i: int = 0
	var best: float = INF
	for i: int in north.size():
		var d: float = north[i].distance_to(Vector2(p.x, p.z))
		if d < best:
			best = d
			start_i = i
	var bridge_wps: Array[Vector2] = []
	for i: int in range(start_i, -1, -1):
		bridge_wps.append(north[i])
	return [
		["bridge", bridge_wps.slice(0, 1), ""],
		["north_road", bridge_wps.slice(1), ""],
		["village", [vc + Vector2(6, 4), vc + Vector2(-6, 5), vc + Vector2(-5, -6), vc + Vector2(5, -5), vc + Vector2(3, 8)], ""],
		["south_road", [Vector2(14, -11), Vector2(8, -6), Vector2(0, 0), Vector2(-14, -3)], ""],
		["camp_southwest", [camps.get("southwest", Vector2(-25, -10))], "southwest"],
		["west_forest_road", [Vector2(-14, -3), Vector2(-30, 6), Vector2(-52, -4), Vector2(-30, 6), Vector2(-14, -3), Vector2(-10, 12)], ""],
		["camp_west", [camps.get("west", Vector2(-21, 16))], "west"],
		["forest", [Vector2(-10, 12), Vector2(0, 14), Vector2(12, 18)], ""],
		["camp_east", [camps.get("east", Vector2(23, 21))], "east"],
		["return", [Vector2(24, 8), Vector2(22, -10), vc, Vector2(17, -17)] + north.slice(1, start_i + 1), ""],
	]


func _process(delta: float) -> void:
	if _done:
		return
	var pw: Variant = main.get("prewarm")
	if pw != null and is_instance_valid(pw) and (pw as Prewarm).active():
		return
	if _load_ms < 0:
		_load_ms = Time.get_ticks_msec()
		_mem_sample("start")
	if _diag_i >= 0:
		_diag_step(delta)
		return
	if diag_at != Vector2.INF:
		_t += delta
		var pp: SimEntity = Sim.player()
		pp.hp = pp.max_hp
		pp.x = diag_at.x
		pp.z = diag_at.y
		pp.prev_x = pp.x
		pp.prev_z = pp.z
		Sim.set_move_dir(0.0, 0.0)
		if _t > DIAG_SETTLE:
			_result = {"legs": {}, "heaviest_leg": "", "diag_only": [diag_at.x, diag_at.y], "quality": Graphics.TIERS[ArtDirector.tier]}
			_diag_i = 0
			_diag_t = 0.0
			_apply_diag(diag_list[0], true)
		return
	_t += delta
	var p: SimEntity = Sim.player()
	p.hp = p.max_hp
	_drive(p, delta)
	var vp: RID = get_viewport().get_viewport_rid()
	var row: PackedFloat32Array = PackedFloat32Array([
		_t, delta * 1000.0, float(_leg), p.x, p.z,
		RenderingServer.viewport_get_measured_render_time_gpu(vp),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		float(RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)),
		float(main.get("frame_ms")) + Sim.process_ms,
		RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(),
		Sim.tick_ms,
	])
	_rows.append(row)
	# Görev 20e: main thread's whole frame (this node to this node): run / runqueue / blocked
	FrameProf.add_sched("fr", _fr_s0, _fr_t0)
	_fr_s0 = FrameProf.sched()
	_fr_t0 = Time.get_ticks_usec()
	var prof: String = _prof_items(FrameProf.take())
	var prof_prev: String = _last_prof
	_last_prof = prof
	var us: int = Time.get_ticks_usec()
	# between = previous frame's tail -> this frame's head (render, physics, deferred frees / calls);
	# before_wk = head -> this node (Sim, main, views); the rest of the previous frame = after this node -> tail.
	var split: String = "prev_after_wk %.1f, between %.1f, before_wk %.1f" % [float(int(_ts[2]) - int(_ts[0])) / 1000.0, float(int(_ts[1]) - int(_ts[2])) / 1000.0, float(us - int(_ts[1])) / 1000.0]
	_ts[0] = us
	var prev_split: String = _last_split
	_last_split = "before_wk %.1f main %.1f sim %.1f tick %.1f" % [float(us - int(_ts[1])) / 1000.0, float(main.get("frame_ms")), Sim.process_ms, Sim.tick_ms]
	var now: PackedInt32Array = PackedInt32Array([(main.get("lights") as SceneLights).light_count, (main.get("vfx") as VfxView).alive(), (main.get("enemy_view") as EnemyView).visible_count, (main.get("world_view") as WorldView).chunk_count()])
	var pipe: int = _pipelines()
	var dpipe: int = 0 if _pipe_prev < 0 else pipe - _pipe_prev
	_pipe_prev = pipe
	_pipe_route += dpipe
	if delta > 0.05:
		_keep_spike({"ms": snappedf(delta * 1000.0, 0.1), "t": snappedf(_t, 0.01), "leg": _legs[mini(_leg, _legs.size() - 1)][0], "lights": "%d->%d" % [_prev[0], now[0]], "particles": "%d->%d" % [_prev[1], now[1]], "enemies": "%d->%d" % [_prev[2], now[2]], "chunks": "%d->%d" % [_prev[3], now[3]], "main_ms": snappedf(row[9], 0.1), "gpu_ms": snappedf(row[5], 0.1), "tick_ms": snappedf(row[11], 0.1), "x": snappedf(row[3], 0.1), "z": snappedf(row[4], 0.1), "events": ",".join(_ev_types), "split": split, "prev": prev_split, "sim_frame_ms": snappedf(Sim.process_ms, 0.1), "pipe": dpipe, "scale": snappedf(get_viewport().scaling_3d_scale, 0.01), "prof": prof, "prof_prev": prof_prev})
	_prev = now
	_ev_types.clear()
	var mi: int = int(_t / 60.0)
	while _min_frames.size() <= mi:
		_min_frames.append(0.0)
		_min_ms.append(0.0)
	_min_frames[mi] += 1.0
	_min_ms[mi] += delta * 1000.0
	if soak_s > 0.0 and _leg >= _legs.size() and _t < soak_s:
		# lap: drive the route again from its first waypoint (the last leg returns near the start)
		_laps += 1
		_leg = 0
		_wp = 0
		_fight_t = 0.0
		_idle_t = 0.0
	if (_leg >= _legs.size() or _t >= (900.0 if travel_route else MAX_T)) and (soak_s <= 0.0 or _t >= soak_s):
		_summarize()
		_start_diag()


func _drive(p: SimEntity, delta: float) -> void:
	if _leg >= _legs.size():
		Sim.set_move_dir(0.0, 0.0)
		return
	var leg: Array = _legs[_leg]
	var wps: Array = leg[1]
	var here: Vector2 = Vector2(p.x, p.z)
	var camp: String = leg[2]
	if camp == "T":
		_drive_travel(p, wps[0], delta)
		return
	# Fight: nearest living enemy within FIGHT_R (camp legs only, at most FIGHT_MAX s).
	if camp != "" and _wp >= wps.size() - 1 and here.distance_to(wps[wps.size() - 1]) < 9.0:
		_fight_t += delta
		var tgt: SimEntity = _nearest_enemy(here, 25.0 if camp == "V" else FIGHT_R)
		if tgt != null:
			_idle_t = 0.0
		else:
			_idle_t += delta
		if _fight_t < (150.0 if camp == "V" else FIGHT_MAX) and (tgt != null or _idle_t < 3.0):
			if tgt == null:
				Sim.set_move_dir(0.0, 0.0)
				return
			var to: Vector2 = Vector2(tgt.x, tgt.z) - here
			if to.length() > 1.6:
				Sim.set_move_dir(snappedf(to.normalized().x, 0.01), snappedf(to.normalized().y, 0.01))
			else:
				Sim.set_move_dir(0.0, 0.0)
			if HoldRepeat.attack_ready(p):
				Sim.attack()
			_skill = (_skill + 1) % maxi(1, p.skill_ids.size())
			if p.skill_ids.size() > 0 and HoldRepeat.skill_ready(p, _skill, PackedInt32Array()):
				Sim.use_skill(_skill)
			return
		_next_leg()
		return
	if wps.is_empty():
		_next_leg()
		return
	var target: Vector2 = wps[_wp]
	var d: Vector2 = target - here
	if d.length() < 1.5:
		_wp += 1
		if _wp >= wps.size():
			if camp == "":
				_next_leg()
			else:
				_wp = wps.size() - 1
		return
	var dir: Vector2 = d.normalized()
	# Stuck (collider): side-step for 0.8 s.
	_stuck_t += delta
	if _stuck_t > 1.5:
		if here.distance_to(_stuck_p) < 0.5:
			_side_t = 0.8
			_side = -_side
		_stuck_t = 0.0
		_stuck_p = here
	if _side_t > 0.0:
		_side_t -= delta
		dir = (dir + Vector2(-dir.y, dir.x) * _side * 1.4).normalized()
	var sp: float = SPEED_CAP
	if move_mix:
		_mix_t += delta
		var c: float = fmod(_mix_t, 6.0)
		if c < 1.5:
			sp = 0.45
		elif c >= 4.8 and c < 5.2:
			dir = -dir
		if c >= 4.0 and c - delta < 4.0:
			Sim.dodge()
			_mix_dodges += 1
	Sim.set_move_dir(snappedf(dir.x * sp, 0.01), snappedf(dir.y * sp, 0.01))


## A Travel leg: route search on a worker thread (the map's NavGraph), then the sim walks it; a walk stopped by an
## enemy alert / block is re-planned from where the golem stands after 2 s. Leg done within 6 m of the target.
func _drive_travel(p: SimEntity, target: Vector2, delta: float) -> void:
	var here: Vector2 = Vector2(p.x, p.z)
	if here.distance_to(target) < 6.0:
		_travel_issued = false
		_next_leg()
		return
	if _task >= 0:
		if WorkerThreadPool.is_task_completed(_task):
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
			var flat: Array = []
			for q: Vector2 in _task_res.get("points", PackedVector2Array()):
				flat.append(q.x)
				flat.append(q.y)
			Sim.enqueue({"type": "Travel", "entity": Sim.player_id, "x": target.x, "z": target.y, "route": flat})
			_travel_issued = true
			_travel_wait = 0.0
		return
	if _travel_issued and TravelSys.active(p):
		return
	_travel_wait += delta
	if _travel_issued and _travel_wait < 2.0:
		return
	_travel_tries += 1
	if _travel_tries > TRAVEL_TRIES:
		print("GOLEM walkthrough: travel leg %s gave up at %s" % [str(_legs[_leg][0]), str(here)])
		_travel_issued = false
		_next_leg()
		return
	var nav: NavGraph = MapWindow._nav_graph()
	_task = WorkerThreadPool.add_task(func() -> void: _task_res = nav.route(here, target))


func _mem_sample(tag: String) -> void:
	var wv: WorldView = main.get("world_view") as WorldView
	_mem.append({"at": tag, "t": snappedf(_t, 0.1), "static_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"vmem_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)), "nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"chunks": wv.chunk_count(), "cover_builds": int(wv.cover_stats[0]), "cover_avg_ms": snappedf(float(wv.cover_stats[1]) / maxf(1.0, float(wv.cover_stats[0])), 0.1),
		"cover_max_ms": snappedf(float(wv.cover_stats[2]), 0.1)})


func _next_leg() -> void:
	_mem_sample(str(_legs[mini(_leg, _legs.size() - 1)][0]))
	_leg += 1
	_wp = 0
	_fight_t = 0.0
	_travel_tries = 0
	_idle_t = 0.0
	_leg_t0.append(_t)


func _nearest_enemy(at: Vector2, r: float = FIGHT_R) -> SimEntity:
	var best: SimEntity = null
	var bd: float = r
	for e: SimEntity in Sim.world.entities.values():
		if e.kind != "enemy" or e.dead_ticks > 0 or e.hp <= 0.0:
			continue
		var d: float = at.distance_to(Vector2(e.x, e.z))
		if d < bd:
			bd = d
			best = e
	return best


func _summarize() -> void:
	var ms: PackedFloat32Array = PackedFloat32Array()
	for r: PackedFloat32Array in _rows:
		ms.append(r[1])
	var total: float = 0.0
	for m: float in ms:
		total += m
	var sorted: PackedFloat32Array = ms.duplicate()
	sorted.sort()
	var n1: int = maxi(1, ms.size() / 100)
	var low: float = 0.0
	for i: int in n1:
		low += sorted[sorted.size() - 1 - i]
	# First 30 s.
	var f30: Dictionary = {"over50": 0, "over100": 0, "worst_ms": 0.0, "frames": 0}
	for r: PackedFloat32Array in _rows:
		if r[0] > 30.0:
			break
		f30["frames"] = int(f30["frames"]) + 1
		f30["over50"] = int(f30["over50"]) + int(r[1] > 50.0)
		f30["over100"] = int(f30["over100"]) + int(r[1] > 100.0)
		f30["worst_ms"] = snappedf(maxf(float(f30["worst_ms"]), r[1]), 0.1)
	# 10 worst frames.
	var idx: Array = range(_rows.size())
	idx.sort_custom(func(a: int, b: int) -> bool: return _rows[a][1] > _rows[b][1])
	var worst: Array = []
	for k: int in mini(10, idx.size()):
		var r: PackedFloat32Array = _rows[idx[k]]
		worst.append({"ms": snappedf(r[1], 0.1), "t": snappedf(r[0], 0.01), "leg": _legs[mini(int(r[2]), _legs.size() - 1)][0], "x": snappedf(r[3], 0.1), "z": snappedf(r[4], 0.1)})
	# Per leg.
	var legs: Dictionary = {}
	for r: PackedFloat32Array in _rows:
		var name: String = _legs[mini(int(r[2]), _legs.size() - 1)][0]
		if not legs.has(name):
			legs[name] = {"frames": 0, "ms": 0.0, "worst": 0.0, "gpu": 0.0, "draws": 0.0, "prims": 0.0, "shadow_draws": 0.0, "over33": 0, "x": r[3], "z": r[4]}
		var l: Dictionary = legs[name]
		l["frames"] = int(l["frames"]) + 1
		l["ms"] = float(l["ms"]) + r[1]
		l["gpu"] = float(l["gpu"]) + r[5]
		l["draws"] = float(l["draws"]) + r[6]
		l["prims"] = float(l["prims"]) + r[7]
		l["shadow_draws"] = float(l["shadow_draws"]) + r[8]
		l["over33"] = int(l["over33"]) + int(r[1] > 33.4)
		if r[1] > float(l["worst"]):
			l["worst"] = r[1]
			l["x"] = r[3]
			l["z"] = r[4]
	var heavy: String = ""
	var heavy_gpu: float = -1.0
	for name: String in legs:
		var l: Dictionary = legs[name]
		var fn: float = maxf(1.0, float(l["frames"]))
		var g: float = float(l["gpu"]) / fn
		legs[name] = {"fps": snappedf(1000.0 * fn / maxf(1.0, float(l["ms"])), 0.1), "worst_ms": snappedf(float(l["worst"]), 0.1), "at": [snappedf(float(l["x"]), 0.1), snappedf(float(l["z"]), 0.1)], "gpu_ms": snappedf(g, 0.01), "draws": int(float(l["draws"]) / fn), "prims": int(float(l["prims"]) / fn), "shadow_draws": int(float(l["shadow_draws"]) / fn), "frames_over_33ms": l["over33"]}
		if g > heavy_gpu:
			heavy_gpu = g
			heavy = name
	var avg: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	for r: PackedFloat32Array in _rows:
		for j: int in 7:
			avg[j] += r[5 + j]
	var n: float = maxf(1.0, float(_rows.size()))
	_mem_sample("end")
	_result = {
		"mode": "walkthrough",
		"time_of_day": snappedf(DayNight.hour, 0.01),
		"seconds": snappedf(_t, 0.1),
		"legs_done": mini(_leg, _legs.size()),
		"frames": ms.size(),
		"fps": snappedf(1000.0 * float(ms.size()) / maxf(1.0, total), 0.1),
		"low1": snappedf(1000.0 / (low / float(n1)), 0.1),
		"p50_ms": _pct(ms, 0.5), "p90_ms": _pct(ms, 0.9), "p99_ms": _pct(ms, 0.99),
		"over50": _count_over(ms, 50.0),
		"over100": _count_over(ms, 100.0),
		"first30": f30,
		"worst10": worst,
		"legs": legs,
		"heaviest_leg": heavy,
		"gpu_ms": snappedf(avg[0] / n, 0.01),
		"draw_calls": int(avg[1] / n),
		"primitives": int(avg[2] / n),
		"shadow_draws": int(avg[3] / n),
		"cpu_main_ms": snappedf(avg[4] / n, 0.01),
		"cpu_render_ms": snappedf(avg[5] / n, 0.01),
		"sim_tick_ms": snappedf(avg[6] / n, 0.01),
		"soak_s": soak_s,
		"move_mix": move_mix,
		"dodges": _mix_dodges,
		"mem": _mem,
		"laps": _laps,
		"fps_per_min": Array(range(_min_frames.size())).map(func(i: int) -> float: return snappedf(1000.0 * _min_frames[i] / maxf(1.0, _min_ms[i]), 0.1)),
		"startup_ms": _start_ms,
		"loading_ms": _load_ms,
		"spikes": _spikes,
		"leg_start_s": Array(_leg_t0).map(func(x: float) -> float: return snappedf(x, 0.1)),
		"quality": Graphics.TIERS[int(main.get("quality"))],
		"device": OS.get_model_name(),
		"godot": Engine.get_version_info()["string"],
		"date": Time.get_datetime_string_from_system(),
	}


static func _pct(a: PackedFloat32Array, q: float) -> float:
	if a.is_empty():
		return 0.0
	var s: PackedFloat32Array = a.duplicate()
	s.sort()
	return snappedf(s[mini(s.size() - 1, int(float(s.size()) * q))], 0.01)


static func _count_over(a: PackedFloat32Array, lim: float) -> int:
	var c: int = 0
	for x: float in a:
		c += int(x > lim)
	return c


## A/B diagnosis at the heaviest leg's worst spot (golem parked there, no fighting).
func _start_diag() -> void:
	_result["route_scale3d"] = {"end": snappedf(get_viewport().scaling_3d_scale, 0.01)}
	_result["route_pipelines"] = _pipe_route
	# Görev 20f: village states at the end (the village route must leave its village cleared)
	_result["villages"] = Sim.world.villages.map(func(v: SimWorld.VillageSim) -> String: return "%s:%s" % [v.id, v.state])
	var l: Dictionary = _result["legs"].get(_result["heaviest_leg"], {})
	var p: SimEntity = Sim.player()
	if l.has("at"):
		p.x = float(l["at"][0])
		p.z = float(l["at"][1])
		p.prev_x = p.x
		p.prev_z = p.z
	Sim.set_move_dir(0.0, 0.0)
	_diag_i = 0
	_diag_t = 0.0
	_apply_diag(diag_list[0], true)


func _diag_step(delta: float) -> void:
	_diag_t += delta
	Sim.player().hp = Sim.player().max_hp
	if _diag_t > 0.6:
		var vp: RID = get_viewport().get_viewport_rid()
		_diag_acc[0] += delta * 1000.0
		_diag_acc[1] += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		_diag_acc[2] += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_diag_acc[3] += 1
		_diag_acc[4] += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	if _diag_t < DIAG_S:
		return
	var n: float = maxf(1.0, float(_diag_acc[3]))
	_diag[diag_list[_diag_i]] = {"fps": snappedf(1000.0 * n / maxf(1.0, _diag_acc[0]), 0.1), "gpu_ms": snappedf(_diag_acc[1] / n, 0.01), "draws": int(_diag_acc[2] / n), "prims": int(_diag_acc[4] / n)}
	_apply_diag(diag_list[_diag_i], false)
	_diag_acc = [0.0, 0.0, 0.0, 0, 0.0]
	_diag_t = 0.0
	_diag_i += 1
	if _diag_i >= diag_list.size():
		_finish()
		return
	_apply_diag(diag_list[_diag_i], true)


func _apply_diag(what: String, on: bool) -> void:
	var art: ArtDirector = main.get("art")
	match what:
		"noshadow":
			art.sun.shadow_enabled = not on
		"nodecor":
			var root: Node3D = (main.get("world_view") as Node).get("_art_root")
			if root != null:
				root.visible = not on
		"noglow":
			art.env.glow_enabled = not on and ArtDirector.quality > 0
		"novfx":
			(main.get("vfx") as Node3D).visible = not on
		"nofog":
			art.env.fog_enabled = not on
		# Aşama 32: ground cover cards (+ rocks), ground mist sheet, terrain shader (flat colour = its fragment cost)
		"nocover":
			# cards / stones collapse in the vertex shader (fade distance 0): no fragments, the overdraw cost shows
			var wv: Node = main.get("world_view")
			var view: Dictionary = Data.json("art/view")
			var cfg: Dictionary = view["clutter"]
			var cf: Array = ArtDirector.quality_settings().get("clutterFade", [cfg["fadeNear"], cfg["fadeFar"]])
			for m: ShaderMaterial in wv.get("_clutter_mats"):
				m.set_shader_parameter("fade_near", -2.0 if on else float(cf[0]))
				m.set_shader_parameter("fade_far", -1.0 if on else float(cf[1]))
		"nomist":
			for c: Node in (main.get("world_view") as Node).get_children():
				for k: Node in c.get_children():
					if k.name == "Mist":
						(k as Node3D).visible = not on
		"t_surf", "t_two", "t_ral":
			ArtDirector.terrain_mat.set_shader_parameter("dbg", ({"t_surf": 1, "t_two": 2, "t_ral": 4}[what] as int) if on else 0)
		"t_lowpath":
			var lq: bool = bool(ArtDirector.quality_settings().get("terrainLow", false))
			ArtDirector.terrain_mat.set_shader_parameter("low_path", (not lq) if on else lq)
		"terrainflat":
			ArtDirector.terrain_mat.set_shader_parameter("detail", -1 if on else int(ArtDirector.quality_settings()["terrainDetail"]))
		_:
			# Görev 07: decor family off (f_<family>) / small decor without shadow (s_small); the base step also
			# records the decor in view per family (decor_stats)
			if what == "base" and on:
				_result["decor_stats"] = _decor_stats()
			for mmi: MultiMeshInstance3D in _decor_mmis():
				var fam: String = decor_family(str(mmi.get_meta("kind")))
				if what == "f_" + fam:
					if on:
						mmi.set_meta("was_visible", mmi.visible)
						mmi.visible = false
					else:
						mmi.visible = bool(mmi.get_meta("was_visible", true))
				elif what == "s_small" and not ArtAssets.big_caster(str(mmi.get_meta("kind"))):
					if on:
						mmi.set_meta("was_shadow", mmi.cast_shadow)
						mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					else:
						mmi.cast_shadow = mmi.get_meta("was_shadow", mmi.cast_shadow)


## Görev 07: decor family of a render kind (ArtAssets families; bush = bushes, grass, heath; proc = procedural).
static func decor_family(kind: String) -> String:
	if not kind.begins_with("asset:"):
		return "proc"
	var model: String = kind.substr(6).get_slice("|", 0)
	if model.begins_with("bush_") or model.begins_with("grass_") or model.begins_with("heath_"):
		return "bush"
	var fam: String = ArtAssets.family_of(model)
	return fam if fam != "" else "other"


func _decor_mmis() -> Array[MultiMeshInstance3D]:
	var out: Array[MultiMeshInstance3D] = []
	var root: Node = (main.get("world_view") as Node).get("_art_root")
	if root == null:
		return out
	for c: Node in root.get_children():
		if c is MultiMeshInstance3D and c.has_meta("kind"):
			out.append(c as MultiMeshInstance3D)
	return out


## Per family, blocks in view (visible, inside the visibility range, a corner in the camera frustum): draws, shadow
## casting draws, instances, triangles (instances x mesh triangles).
func _decor_stats() -> Dictionary:
	var cam: Camera3D = get_viewport().get_camera_3d()
	var out: Dictionary = {}
	var tri_cache: Dictionary = {}
	for mmi: MultiMeshInstance3D in _decor_mmis():
		if not mmi.is_visible_in_tree() or mmi.multimesh == null or mmi.multimesh.mesh == null:
			continue
		var a: AABB = mmi.global_transform * mmi.get_aabb()
		var near: float = cam.global_position.distance_to(a.get_center()) - a.size.length() * 0.5
		if near > mmi.visibility_range_end:
			continue
		var seen: bool = cam.is_position_in_frustum(a.get_center())
		for i: int in 8:
			seen = seen or cam.is_position_in_frustum(a.get_endpoint(i))
		if not seen:
			continue
		var mesh: Mesh = mmi.multimesh.mesh
		if not tri_cache.has(mesh):
			var t: int = 0
			if mesh is ArrayMesh:
				for s: int in (mesh as ArrayMesh).get_surface_count():
					var il: int = (mesh as ArrayMesh).surface_get_array_index_len(s)
					t += (il if il > 0 else (mesh as ArrayMesh).surface_get_array_len(s)) / 3
			tri_cache[mesh] = t
		var fam: String = decor_family(str(mmi.get_meta("kind")))
		if not out.has(fam):
			out[fam] = {"draws": 0, "shadow_draws": 0, "inst": 0, "tris": 0}
		var d: Dictionary = out[fam]
		var surf: int = mesh.get_surface_count()
		d["draws"] = int(d["draws"]) + surf
		if mmi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			d["shadow_draws"] = int(d["shadow_draws"]) + surf
		d["inst"] = int(d["inst"]) + mmi.multimesh.instance_count
		d["tris"] = int(d["tris"]) + int(tri_cache[mesh]) * mmi.multimesh.instance_count
	return out


func _finish() -> void:
	_done = true
	_result["diag_at"] = _result["legs"].get(_result["heaviest_leg"], {}).get("at", _result.get("diag_only", []))
	_result["diag"] = _diag
	# Görev 20h: fixed 3D scale of the tier (no dynamic resolution)
	_result["scale3d"] = {"end": snappedf(get_viewport().scaling_3d_scale, 0.01)}
	var json: String = JSON.stringify(_result)
	var f: FileAccess = FileAccess.open("user://walkthrough.json", FileAccess.WRITE)
	if f != null:
		f.store_string(json)
		f.close()
	print("GOLEM_WALK " + json)
	get_tree().quit()


## Frame stamp helper (spike split): writes Time.get_ticks_usec() into arr[slot] every frame.
class Stamp:
	extends Node
	var arr: Array
	var slot: int

	func _init(p_arr: Array, p_slot: int) -> void:
		arr = p_arr
		slot = p_slot

	func _process(_dt: float) -> void:
		arr[slot] = Time.get_ticks_usec()


static func _pipelines() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))


## Görev 20d: the 24 worst spikes of the route (was: the first 24), so late region entries are kept.
func _keep_spike(s: Dictionary) -> void:
	if _spikes.size() < 24:
		_spikes.append(s)
		return
	var lo: int = 0
	for i: int in _spikes.size():
		if float(_spikes[i]["ms"]) < float(_spikes[lo]["ms"]):
			lo = i
	if float(s["ms"]) > float(_spikes[lo]["ms"]):
		_spikes[lo] = s


## Görev 20d: FrameProf items >= 1 ms, heaviest first ("key 12.3, ...").
static func _prof_items(items: Dictionary) -> String:
	var ks: Array = items.keys().filter(func(k: Variant) -> bool: return int(items[k]) >= 1000)
	ks.sort_custom(func(a: Variant, b: Variant) -> bool: return int(items[a]) > int(items[b]))
	return ", ".join(ks.map(func(k: Variant) -> String: return "%s %.1f" % [k, float(items[k]) / 1000.0]))
