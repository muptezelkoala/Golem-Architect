extends Node
## In-game bench (Aşama 22): real world + golem + 32 placeholder enemies, the golem walks a circle among them.
## Phase 1: vsync ON  -> FPS, 1% low, hitches. Phase 2: vsync OFF -> CPU ms (process + render) and GPU ms separately.
## Result: user://bench.json + one log line "GOLEM_BENCH {json}" (adb logcat), then quit.
## Start: adb shell run-as com.golemarchitect.godot sh -c "echo --bench --sec 30 > files/bench_request", then launch (tools/godot-check --bench).

const ENEMIES: int = 32
const CENTER: Vector2 = Vector2(-21.0, 16.0)
const ROUTE_R: float = 9.0
const WARMUP: float = 4.0

var main: Node3D
var seconds: float = 30.0
var _phase: int = 0
var _t: float = 0.0
var _frames: PackedFloat32Array = PackedFloat32Array()
var _cpu_proc: float = 0.0
var _cpu_render: float = 0.0
var _gpu: float = 0.0
var _draws: float = 0.0
var _prims: float = 0.0
var _ticks: float = 0.0
var _sim_frame: float = 0.0
var _views: float = 0.0
var _n: int = 0
var _result: Dictionary = {}
var _angle: float = 0.0


func _ready() -> void:
	var args: PackedStringArray = main.get("bench_args")
	var i: int = args.find("--sec")
	if i >= 0 and i + 1 < args.size():
		seconds = maxf(5.0, args[i + 1].to_float())
	get_tree().root.set_meta("bench_drive", true)
	var w: SimWorld = Sim.world
	var p: SimEntity = Sim.player()
	# Golem to the route start, enemies on rings around the route.
	p.x = CENTER.x + ROUTE_R
	p.z = CENTER.y
	p.prev_x = p.x
	p.prev_z = p.z
	var rng: Rng = Rng.new(22)
	for k: int in ENEMIES:
		var a: float = float(k) / float(ENEMIES) * TAU + rng.range_f(-0.08, 0.08)
		var r: float = ROUTE_R + (-3.5 if k % 2 == 0 else 3.5) + rng.range_f(-0.8, 0.8)
		var types: PackedStringArray = ["minion", "rogue", "warrior", "mage"]
		var e: SimEntity = w.spawn_enemy(types[k % 4], CENTER.x + cos(a) * r, CENTER.y + sin(a) * r)
		e.spawn_ticks = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	print("GOLEM bench start: %d enemies, %.0f s per phase" % [ENEMIES, seconds])


func _process(delta: float) -> void:
	_drive()
	_t += delta
	if _phase == 0:
		if _t >= WARMUP:
			_next_phase()
		return
	_frames.append(delta * 1000.0)
	var vp: RID = get_viewport().get_viewport_rid()
	_cpu_proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_cpu_render += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
	_gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	_draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	_ticks += Sim.tick_ms
	_sim_frame += Sim.process_ms
	_views += float(main.get("frame_ms"))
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
	_cpu_proc = 0.0
	_cpu_render = 0.0
	_gpu = 0.0
	_draws = 0.0
	_prims = 0.0
	_ticks = 0.0
	_sim_frame = 0.0
	_views = 0.0
	_n = 0


func _summary() -> Dictionary:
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
	}


func _finish() -> void:
	_result["device"] = OS.get_model_name()
	_result["godot"] = Engine.get_version_info()["string"]
	_result["renderer"] = RenderingServer.get_current_rendering_method()
	_result["enemies"] = ENEMIES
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
