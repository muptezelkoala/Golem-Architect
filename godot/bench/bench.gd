extends Node
## In-game bench (Aşama 22; fight mode Aşama 23): real world + golem + N AI enemies (default 32, --enemies N).
## The golem walks a circle and fights: Attack whenever ready, skills in turn (level 15, all unlocked); it does not
## die (HP refilled; bench only). Dead enemies are replaced on the ring so N stays active. Sim profiled per system:
## sim ms per tick and AI ms per tick separately.
## Phase 1: vsync ON  -> FPS, 1% low, hitches. Phase 2: vsync OFF -> CPU ms (process + render) and GPU ms separately.
## Aşama 23.7: average point lights, live particles (avg / max), memory per phase.
## Result: user://bench.json + one log line "GOLEM_BENCH {json}" (adb logcat), then quit.
## Start: adb shell run-as com.golemarchitect.godot sh -c "echo --bench --sec 30 > files/bench_request", then launch (tools/godot-check --bench).

const ENEMIES: int = 32
const LEVEL: int = 15
const TYPES: PackedStringArray = ["minion", "rogue", "warrior", "mage"]
const CENTER: Vector2 = Vector2(-21.0, 16.0)
const ROUTE_R: float = 9.0
const WARMUP: float = 4.0

var main: Node3D
var seconds: float = 30.0
var _phase: int = 0
var _t: float = 0.0
var _frames: PackedFloat32Array = PackedFloat32Array()
## Frame pacing: frame time split by frames that ran a tick synchronously on the main thread vs not.
var _f_tick: PackedFloat32Array = PackedFloat32Array()
var _f_notick: PackedFloat32Array = PackedFloat32Array()
## Aşama 28: per-frame GPU / CPU render time (p99: are the slow frames GPU or CPU bound?).
var _f_gpu: PackedFloat32Array = PackedFloat32Array()
var _f_cpu: PackedFloat32Array = PackedFloat32Array()
## Per frame: [frame ms, gpu, sim on main (process_ms), views (main.frame_ms), cpu render, worker tick ms, particles, TIME_PROCESS, TIME_PHYSICS_PROCESS, nodes, draw calls].
var _f_parts: Array[PackedFloat32Array] = []
var _sim_main_tick: float = 0.0
var _ahead_n: int = 0
var _cpu_proc: float = 0.0
var _cpu_render: float = 0.0
var _gpu: float = 0.0
var _draws: float = 0.0
var _prims: float = 0.0
var _ticks: float = 0.0
var _sim_frame: float = 0.0
var _views: float = 0.0
var _lights: float = 0.0
var _parts: float = 0.0
var _parts_max: int = 0
var _n: int = 0
var _result: Dictionary = {}
var _angle: float = 0.0
var enemies: int = ENEMIES
var _tick0: int = 0
var _rng: Rng = Rng.new(22)
var _skill: int = 0


func _ready() -> void:
	var args: PackedStringArray = main.get("bench_args")
	var i: int = args.find("--sec")
	if i >= 0 and i + 1 < args.size():
		seconds = maxf(5.0, args[i + 1].to_float())
	var ei: int = args.find("--enemies")
	if ei >= 0 and ei + 1 < args.size():
		enemies = clampi(args[ei + 1].to_int(), 1, 512)
	# Staggered AI thinking (port flag ai.thinkTicks; 1 = TS) for the budget comparison.
	var ti: int = args.find("--think")
	if ti >= 0 and ti + 1 < args.size():
		Sim.world.data.k["ai"]["thinkTicks"] = clampi(args[ti + 1].to_int(), 1, 8)
	get_tree().root.set_meta("bench_drive", true)
	var w: SimWorld = Sim.world
	var p: SimEntity = Sim.player()
	# Golem to the route start, enemies on rings around the route.
	p.x = CENTER.x + ROUTE_R
	p.z = CENTER.y
	p.prev_x = p.x
	p.prev_z = p.z
	p.level = LEVEL
	w.apply_golem_stats(p, w.data.compute_stats(p.loadout, p.level))
	w.profile = true
	for k: int in enemies:
		_spawn_one(k)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	print("GOLEM bench start: %d enemies, %.0f s per phase" % [enemies, seconds])


func _spawn_one(k: int) -> void:
	var w: SimWorld = Sim.world
	var a: float = float(k) / float(enemies) * TAU + _rng.range_f(-0.08, 0.08)
	var r: float = ROUTE_R + (-3.5 if k % 2 == 0 else 3.5) + _rng.range_f(-0.8, 0.8)
	var at: PackedFloat64Array = w.nearest_dry(CENTER.x + cos(a) * r, CENTER.y + sin(a) * r, 0.5)
	var e: SimEntity = w.spawn_enemy(TYPES[k % 4], at[0], at[1])
	e.spawn_ticks = 0


## Keep N free (non-camp) enemies alive; fight: attack when ready, next unlocked skill when off cooldown.
func _fight() -> void:
	var w: SimWorld = Sim.world
	var p: SimEntity = Sim.player()
	p.hp = p.max_hp
	var alive: int = 0
	for e: SimEntity in w.entities.values():
		if e.kind == "enemy" and e.camp_id == "" and e.dead_ticks == 0:
			alive += 1
	for k: int in enemies - alive:
		_spawn_one(alive + k)
	if p.windup_ticks == 0 and p.cooldown_ticks == 0:
		Sim.attack()
	if p.skill_ids.size() > 0:
		_skill = (_skill + 1) % p.skill_ids.size()
		if p.skill_cd[_skill] == 0:
			Sim.use_skill(_skill)


func _process(delta: float) -> void:
	_drive()
	_fight()
	_t += delta
	if _phase == 0:
		if _t >= WARMUP:
			_next_phase()
		return
	_frames.append(delta * 1000.0)
	if Sim.sync_steps > 0:
		_f_tick.append(delta * 1000.0)
		_sim_main_tick += Sim.process_ms
	else:
		_f_notick.append(delta * 1000.0)
	_ahead_n += Sim.ahead_used
	var vp: RID = get_viewport().get_viewport_rid()
	_cpu_proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_cpu_render += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
	_gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	_f_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	_f_cpu.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 + RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
	var vx0: VfxView = main.get("vfx")
	_f_parts.append(PackedFloat32Array([delta * 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(vp), Sim.process_ms, float(main.get("frame_ms")), RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(), Sim.tick_ms if Sim.ahead_used > 0 or Sim.sync_steps > 0 else 0.0, float(vx0.alive()) if vx0 != null else 0.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]))
	_draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	_ticks += Sim.tick_ms
	_sim_frame += Sim.process_ms
	_views += float(main.get("frame_ms"))
	var sl: SceneLights = main.get("lights")
	if sl != null:
		_lights += float(sl.light_count)
	var vx: VfxView = main.get("vfx")
	if vx != null:
		var a: int = vx.alive()
		_parts += float(a)
		_parts_max = maxi(_parts_max, a)
	_n += 1
	if _t >= seconds:
		_result["vsync_on" if _phase == 1 else "vsync_off"] = _summary()
		if _phase == 1:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			Engine.max_fps = 0
			_next_phase()
		else:
			_finish()


func _drive() -> void:
	# Walk the circle: aim at a point ahead on the route (MoveDir, same path as the stick).
	var p: SimEntity = Sim.player()
	var a: float = atan2(p.z - CENTER.y, p.x - CENTER.x) + 0.35
	var tx: float = CENTER.x + cos(a) * ROUTE_R - p.x
	var tz: float = CENTER.y + sin(a) * ROUTE_R - p.z
	var l: float = maxf(0.001, sqrt(tx * tx + tz * tz))
	Sim.set_move_dir(snappedf(tx / l, 0.01), snappedf(tz / l, 0.01))


func _next_phase() -> void:
	_phase += 1
	_t = 0.0
	_frames.clear()
	_f_tick.clear()
	_f_notick.clear()
	_f_gpu.clear()
	_f_cpu.clear()
	_f_parts.clear()
	_sim_main_tick = 0.0
	_ahead_n = 0
	_cpu_proc = 0.0
	_cpu_render = 0.0
	_gpu = 0.0
	_draws = 0.0
	_prims = 0.0
	_ticks = 0.0
	_sim_frame = 0.0
	_views = 0.0
	_lights = 0.0
	_parts = 0.0
	_parts_max = 0
	_n = 0
	Sim.world.prof.clear()
	_tick0 = Sim.world.tick


func _alive_enemies() -> int:
	var n: int = 0
	for e: SimEntity in Sim.world.entities.values():
		if e.kind == "enemy" and e.dead_ticks == 0:
			n += 1
	return n


func _summary() -> Dictionary:
	var w: SimWorld = Sim.world
	var ticks: float = maxf(1.0, float(w.tick - _tick0))
	var total_us: int = 0
	for key: String in w.prof:
		total_us += int(w.prof[key])
	var ai_ms: float = float(int(w.prof.get("ai", 0))) / 1000.0 / ticks
	var sim_ms: float = float(total_us) / 1000.0 / ticks
	var per_sys: Dictionary = {}
	for key: String in w.prof:
		per_sys[key] = snappedf(float(int(w.prof[key])) / 1000.0 / ticks, 0.001)
	var sorted: PackedFloat32Array = _frames.duplicate()
	sorted.sort()
	var total: float = 0.0
	var hitches: int = 0
	for f: float in _frames:
		total += f
		if f > 50.0:
			hitches += 1
	var worst: int = maxi(1, _frames.size() / 100)
	var low_sum: float = 0.0
	for i: int in worst:
		low_sum += sorted[sorted.size() - 1 - i]
	var n: float = maxf(1.0, float(_n))
	return {
		"frames": _frames.size(),
		"fps": snappedf(1000.0 * float(_frames.size()) / maxf(1.0, total), 0.1),
		"low1": snappedf(1000.0 / (low_sum / float(worst)), 0.1),
		"hitches": hitches,
		"cpu_process_ms": snappedf(_cpu_proc / n, 0.01),
		"cpu_render_ms": snappedf(_cpu_render / n, 0.01),
		"gpu_ms": snappedf(_gpu / n, 0.01),
		"sim_tick_ms": snappedf(_ticks / n, 0.01),
		"cpu_sim_frame_ms": snappedf(_sim_frame / n, 0.01),
		"cpu_views_ms": snappedf(_views / n, 0.01),
		"cpu_frame_ms": snappedf((_sim_frame + _views) / n + _cpu_render / n, 0.01),
		"draw_calls": snappedf(_draws / n, 0.1),
		"primitives": int(_prims / n),
		"vsync_effective": DisplayServer.window_get_vsync_mode(),
		"ticks": int(ticks),
		"sim_ms_per_tick": snappedf(sim_ms, 0.001),
		"ai_ms_per_tick": snappedf(ai_ms, 0.001),
		"sys_ms_per_tick": per_sys,
		"sim_ms_per_frame": snappedf(sim_ms * ticks / maxf(1.0, float(_n)), 0.001),
		"ai_ms_per_frame": snappedf(ai_ms * ticks / maxf(1.0, float(_n)), 0.001),
		"active_enemies": _alive_enemies(),
		"lights_avg": snappedf(_lights / n, 0.1),
		"particles_avg": int(_parts / n),
		"particles_max": _parts_max,
		"mem_static_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"video_mem_mb": snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1),
		"pacing": {
			"threaded": Sim.threaded,
			"sync_tick_frames": _f_tick.size(),
			"worker_tick_frames": _ahead_n,
			"frame_ms_tick_p50": _pct(_f_tick, 0.5),
			"frame_ms_tick_p99": _pct(_f_tick, 0.99),
			"frame_ms_notick_p50": _pct(_f_notick, 0.5),
			"frame_ms_notick_p99": _pct(_f_notick, 0.99),
			"gpu_ms_p50": _pct(_f_gpu, 0.5),
			"gpu_ms_p99": _pct(_f_gpu, 0.99),
			"cpu_ms_p99": _pct(_f_cpu, 0.99),
			"frame_ms_p99": _pct(_frames, 0.99),
			"worst1": _worst1(),
			"sim_main_ms_on_tick_frames": snappedf(_sim_main_tick / maxf(1.0, float(_f_tick.size())), 0.01),
		},
	}


## Mean of each per-frame component over the worst 1 % frames (by frame time), and over all frames.
func _worst1() -> Dictionary:
	var idx: Array = range(_f_parts.size())
	idx.sort_custom(func(a: int, b: int) -> bool: return _f_parts[a][0] > _f_parts[b][0])
	var n: int = maxi(1, _f_parts.size() / 100)
	var names: Array[String] = ["frame", "gpu", "sim_main", "views", "cpu_render", "tick", "particles", "proc", "physics", "nodes", "draws"]
	var out: Dictionary = {}
	for c: int in names.size():
		var sum: float = 0.0
		var all: float = 0.0
		for i: int in n:
			sum += _f_parts[idx[i]][c]
		for f: PackedFloat32Array in _f_parts:
			all += f[c]
		out[names[c]] = [snappedf(sum / float(n), 0.01), snappedf(all / maxf(1.0, float(_f_parts.size())), 0.01)]
	return out


static func _pct(a: PackedFloat32Array, q: float) -> float:
	if a.is_empty():
		return 0.0
	var s: PackedFloat32Array = a.duplicate()
	s.sort()
	return snappedf(s[mini(s.size() - 1, int(float(s.size()) * q))], 0.01)


func _finish() -> void:
	_result["device"] = OS.get_model_name()
	_result["godot"] = Engine.get_version_info()["string"]
	_result["renderer"] = RenderingServer.get_current_rendering_method()
	_result["enemies"] = enemies
	_result["mode"] = "fight"
	var ev: Object = main.get("enemy_view")
	_result["enemy_view"] = "vat" if ev is VatEnemyView else ("skinned" if ev is SkinnedEnemyView else "placeholder")
	_result["theme"] = ArtDirector.theme_id
	_result["time_of_day"] = snappedf(DayNight.hour, 0.01)
	_result["think_ticks"] = int(Sim.world.data.k["ai"]["thinkTicks"])
	_result["seconds_per_phase"] = seconds
	_result["quality"] = ["low", "medium", "high"][int(main.get("quality"))]
	_result["mem_static_mb"] = snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1)
	_result["video_mem_mb"] = snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1)
	_result["objects"] = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	_result["date"] = Time.get_datetime_string_from_system()
	var json: String = JSON.stringify(_result)
	var f: FileAccess = FileAccess.open("user://bench.json", FileAccess.WRITE)
	if f != null:
		f.store_string(json)
		f.close()
	print("GOLEM_BENCH " + json)
	get_tree().quit()
