extends Node
## Görev 12 death bench (repeatable fight scene; bench only, the sim rules are untouched): the real world, the golem at
## CENTER (level 15, HP refilled) and waves of N skeletons (minion / rogue / warrior / mage) spawned on a fixed ring
## from a fixed seed. Scenarios, WAVES each:
##   a  one by one: normal enemies walk in, the golem only uses the basic attack (staggered deaths);
##   b  mass kill: enemies (HP 1) stand inside the slam radius, Ground Slam (even waves) or Quake (odd waves);
##   c  Stone Dust: the dust field kept up around the golem while it fights normal enemies.
##   ab GPU A/B: scenario c waves (where the GPU spikes show), one diagnosis toggle per wave (--ab base,novfx,...).
## AutoScale is stopped and the 3D scale fixed at the tier's scaleMin (the route's settled value; --scale S).
## Per frame: frame ms, GPU ms, main-thread ms (views + sim process), deaths published; FrameProf items (main.gd /
## sim.gd: event consumers, view syncs, HUD, worker wait) and the sim systems' cost of the published tick (world.prof).
## Start: echo "--deathbench [--scen a,b,c,ab] [--waves 3] [--n 18]" > files/bench_request (tools/death-bench).
## Result: user://deathbench.json + GOLEM_DEATHBENCH lines (one per scenario) in the log.

const CENTER: Vector2 = Vector2(-21.0, 16.0)
const TYPES: PackedStringArray = ["minion", "rogue", "warrior", "mage"]
const LEVEL: int = 15
const SETTLE: float = 1.2
const AFTER: float = 2.5
const WAVE_MAX: float = 30.0
const AB: PackedStringArray = ["base", "novfx", "nozones", "nonumbers", "nolights", "noui", "noshake", "noflash", "noenemies"]
const SK_SLAM: int = 0
const SK_DUST: int = 1
const SK_QUAKE: int = 3

var main: Node3D
var scenarios: PackedStringArray = ["a", "b", "c"]
var waves: int = 3
var count: int = 18
var ab_list: PackedStringArray = AB
var fixed_scale: float = -1.0

var _si: int = 0
var _wave: int = 0
var _state: int = 0  # 0 spawn, 1 settle, 2 fight, 3 after
var _t: float = 0.0
var _rng: Rng
var _deaths_frame: int = 0
var _prof_prev: Dictionary = {}
var _ab: String = ""
var _rows: Array[PackedFloat32Array] = []
var _items_death: Dictionary = {}
var _items_all: Dictionary = {}
var _death_frames: int = 0
var _worst: Array[Dictionary] = []
var _result: Dictionary = {}
var _ab_res: Dictionary = {}
var _ab_rows: Array[PackedFloat32Array] = []
## rows per A/B step over all its waves ("warm" waves are not kept: first-use effects)
var _ab_keep: Dictionary = {}


func _ready() -> void:
	var args: PackedStringArray = main.get("bench_args")
	var i: int = args.find("--scen")
	if i >= 0 and i + 1 < args.size():
		scenarios = args[i + 1].split(",")
	i = args.find("--waves")
	if i >= 0 and i + 1 < args.size():
		waves = clampi(args[i + 1].to_int(), 1, 20)
	i = args.find("--n")
	if i >= 0 and i + 1 < args.size():
		count = clampi(args[i + 1].to_int(), 1, 40)
	i = args.find("--ab")
	if i >= 0 and i + 1 < args.size():
		ab_list = args[i + 1].split(",")
	i = args.find("--scale")
	if i >= 0 and i + 1 < args.size():
		fixed_scale = args[i + 1].to_float()
	get_tree().root.set_meta("bench_drive", true)
	Sim.ticked.connect(_on_ticked)
	var w: SimWorld = Sim.world
	var p: SimEntity = Sim.player()
	p.level = LEVEL
	w.apply_golem_stats(p, w.data.compute_stats(p.loadout, p.level))
	w.profile = true
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	print("GOLEM deathbench start: %s, %d waves, %d enemies" % [",".join(scenarios), waves, count])


func _on_ticked(events: Array[Dictionary]) -> void:
	for ev: Dictionary in events:
		if ev["type"] == "death" and int(ev["id"]) != Sim.player_id:
			_deaths_frame += 1


func _scen() -> String:
	return scenarios[_si]


func _ab_step() -> String:
	return ab_list[_wave % ab_list.size()] if _scen() == "ab" else "base"


func _process(delta: float) -> void:
	if Sim.paused:
		return
	if _rng == null:
		_start_bench()
	var p: SimEntity = Sim.player()
	p.hp = p.max_hp
	_t += delta
	match _state:
		0:
			_spawn_wave()
			_drop_frame()
			_state = 1
			_t = 0.0
		1:
			_drop_frame()
			_hold()
			if _t >= SETTLE:
				_state = 2
				_t = 0.0
				_cast_opening()
		2:
			_record(delta)
			_fight()
			if _alive() == 0 or _t >= WAVE_MAX:
				_state = 3
				_t = 0.0
		3:
			_record(delta)
			_hold()
			if _t >= AFTER:
				_end_wave()


func _start_bench() -> void:
	_rng = Rng.new(1212)
	var auto: Node = ArtDirector.current.get_node_or_null("AutoScale") if ArtDirector.current != null else null
	var s: float = fixed_scale
	if auto != null:
		auto.set_process(false)
		if s <= 0.0:
			s = float(auto.get("scale_min"))
	if s > 0.0:
		get_viewport().scaling_3d_scale = s
	_result["scale3d"] = snappedf(get_viewport().scaling_3d_scale, 0.01)
	_result["tier"] = Graphics.TIERS[ArtDirector.tier]
	_result["device"] = OS.get_model_name()
	FrameProf.on = true
	FrameProf.take()


## Same ring every wave of a scenario (seeded jitter): b inside the slam radius, a / c further out.
func _spawn_wave() -> void:
	var w: SimWorld = Sim.world
	var p: SimEntity = Sim.player()
	p.x = CENTER.x
	p.z = CENTER.y
	p.prev_x = p.x
	p.prev_z = p.z
	for k: int in p.skill_cd.size():
		p.skill_cd[k] = 0
	_rng = Rng.new(1212 + _wave)
	var mass: bool = _scen() == "b"
	_ab = _ab_step()
	_apply_ab(_ab, true)
	for k: int in count:
		var a: float = float(k) / float(count) * TAU + _rng.range_f(-0.1, 0.1)
		var r: float = (2.2 + float(k % 3) * 0.6) if mass else (7.0 + float(k % 3) * 1.5)
		var at: PackedFloat64Array = w.nearest_dry(CENTER.x + cos(a) * r, CENTER.y + sin(a) * r, 0.5)
		var e: SimEntity = w.spawn_enemy(TYPES[k % 4], at[0], at[1])
		e.spawn_ticks = 0
		if mass:
			e.hp = 1.0


func _alive() -> int:
	var n: int = 0
	for e: SimEntity in Sim.world.entities.values():
		if e.kind == "enemy" and e.dead_ticks == 0 and e.camp_id == "":
			n += 1
	return n


func _nearest() -> SimEntity:
	var p: SimEntity = Sim.player()
	var best: SimEntity = null
	var bd: float = INF
	for e: SimEntity in Sim.world.entities.values():
		if e.kind == "enemy" and e.dead_ticks == 0:
			var d: float = (e.x - p.x) * (e.x - p.x) + (e.z - p.z) * (e.z - p.z)
			if d < bd:
				bd = d
				best = e
	return best


func _hold() -> void:
	Sim.set_move_dir(0.0, 0.0)


func _cast_opening() -> void:
	match _scen():
		"b":
			Sim.use_skill(SK_SLAM if _wave % 2 == 0 else SK_QUAKE)
		"c", "ab":
			Sim.use_skill(SK_DUST)


## Face the nearest enemy (step toward it when out of reach) and attack; c keeps the dust field up.
func _fight() -> void:
	var p: SimEntity = Sim.player()
	var e: SimEntity = _nearest()
	if e == null:
		_hold()
		return
	var dx: float = e.x - p.x
	var dz: float = e.z - p.z
	var l: float = sqrt(dx * dx + dz * dz)
	if l > 1.6:
		Sim.set_move_dir(snappedf(dx / l, 0.01), snappedf(dz / l, 0.01))
	else:
		Sim.set_move_dir(0.0, 0.0)
	if p.windup_ticks == 0 and p.cooldown_ticks == 0:
		Sim.attack()
	if (_scen() == "c" or _scen() == "ab") and p.skill_cd[SK_DUST] == 0:
		Sim.use_skill(SK_DUST)


func _record(delta: float) -> void:
	var vp: RID = get_viewport().get_viewport_rid()
	var items: Dictionary = FrameProf.take()
	var prof: Dictionary = Sim.world.prof
	for k: String in prof:
		var d: int = int(prof[k]) - int(_prof_prev.get(k, 0))
		if d > 0:
			items["sim:" + k] = d
	_prof_prev = prof.duplicate()
	var main_ms: float = float(main.get("frame_ms")) + Sim.process_ms
	var gpu: float = RenderingServer.viewport_get_measured_render_time_gpu(vp)
	var row: PackedFloat32Array = PackedFloat32Array([delta * 1000.0, gpu, main_ms, float(_deaths_frame), (main.get("vfx") as VfxView).alive()])
	_rows.append(row)
	if _scen() == "ab":
		_ab_rows.append(PackedFloat32Array([delta * 1000.0, gpu, float(_deaths_frame), float(AB.find(_ab))]))
	var dst: Dictionary = _items_death if _deaths_frame > 0 else _items_all
	if _deaths_frame > 0:
		_death_frames += 1
	for k: String in items:
		dst[k] = int(dst.get(k, 0)) + int(items[k])
	if delta > 0.05 and _worst.size() < 12:
		var top: Array = []
		for k: String in items:
			top.append([k, int(items[k])])
		top.sort_custom(func(x: Array, y: Array) -> bool: return x[1] > y[1])
		var s: PackedStringArray = PackedStringArray()
		for j: int in mini(6, top.size()):
			s.append("%s %.1f" % [top[j][0], float(top[j][1]) / 1000.0])
		_worst.append({"ms": snappedf(delta * 1000.0, 0.1), "gpu": snappedf(gpu, 0.1), "main": snappedf(main_ms, 0.1), "deaths": _deaths_frame, "p": int(row[4]), "w": _wave, "L": (main.get("lights") as SceneLights).light_count, "E": (main.get("enemy_view") as EnemyView).visible_count, "top": ", ".join(s)})
	_deaths_frame = 0


func _end_wave() -> void:
	_apply_ab(_ab, false)
	if _scen() == "ab":
		if _ab != "warm":
			var keep: Array = _ab_keep.get(_ab, [])
			keep.append_array(_ab_rows)
			_ab_keep[_ab] = keep
			_ab_res[_ab] = _ab_summary(keep)
		_ab_rows.clear()
	_wave += 1
	_state = 0
	_t = 0.0
	var n_w: int = (ab_list.size() if _scen() == "ab" else waves)
	if _wave < n_w:
		return
	_result[_scen()] = _ab_res if _scen() == "ab" else _summary()
	print("GOLEM_DEATHBENCH %s %s" % [_scen(), JSON.stringify(_result[_scen()])])
	_rows.clear()
	_items_death.clear()
	_items_all.clear()
	_death_frames = 0
	_worst.clear()
	_wave = 0
	_si += 1
	if _si >= scenarios.size():
		_finish()


func _ab_summary(rows: Array) -> Dictionary:
	var g: PackedFloat32Array = PackedFloat32Array()
	var ms: PackedFloat32Array = PackedFloat32Array()
	var over: int = 0
	for r: PackedFloat32Array in rows:
		ms.append(r[0])
		g.append(r[1])
		if r[0] > 50.0:
			over += 1
	return {"gpu_avg": snappedf(_avg(g), 0.01), "gpu_p99": snappedf(_pct(g, 0.99), 0.1), "gpu_max": snappedf(_pct(g, 1.0), 0.1), "ms_p99": snappedf(_pct(ms, 0.99), 0.1), "over50": over, "frames": rows.size()}


func _summary() -> Dictionary:
	var ms: PackedFloat32Array = PackedFloat32Array()
	var g: PackedFloat32Array = PackedFloat32Array()
	var m: PackedFloat32Array = PackedFloat32Array()
	var dm: PackedFloat32Array = PackedFloat32Array()
	var dg: PackedFloat32Array = PackedFloat32Array()
	var dms: PackedFloat32Array = PackedFloat32Array()
	var over50: int = 0
	var over50_gpu: int = 0
	var sum: float = 0.0
	for r: PackedFloat32Array in _rows:
		ms.append(r[0])
		g.append(r[1])
		m.append(r[2])
		sum += r[0]
		if r[0] > 50.0:
			over50 += 1
			if r[1] > 40.0:
				over50_gpu += 1
		if r[3] > 0.0:
			dm.append(r[2])
			dg.append(r[1])
			dms.append(r[0])
	var sorted: PackedFloat32Array = ms.duplicate()
	sorted.sort()
	var n1: int = maxi(1, int(sorted.size() * 0.01))
	var worst1: float = 0.0
	for i: int in n1:
		worst1 += sorted[sorted.size() - 1 - i]
	var df: float = maxf(1.0, float(_death_frames))
	var nd: float = maxf(1.0, float(_rows.size() - _death_frames))
	return {"frames": _rows.size(), "fps": snappedf(1000.0 * ms.size() / maxf(1.0, sum), 0.1), "low1": snappedf(1000.0 / maxf(1.0, worst1 / n1), 0.1),
		"p99": snappedf(_pct(ms, 0.99), 0.1), "over50": over50, "over50_gpu": over50_gpu, "gpu_avg": snappedf(_avg(g), 0.01), "gpu_p99": snappedf(_pct(g, 0.99), 0.1),
		"main_avg": snappedf(_avg(m), 0.01), "main_p99": snappedf(_pct(m, 0.99), 0.1), "death_frames": _death_frames,
		"death_main_avg": snappedf(_avg(dm), 0.01), "death_main_max": snappedf(_pct(dm, 1.0), 0.1), "death_gpu_avg": snappedf(_avg(dg), 0.01), "death_ms_max": snappedf(_pct(dms, 1.0), 0.1),
		"items_death_ms": _per(_items_death, df), "items_other_ms": _per(_items_all, nd), "worst": _worst.duplicate()}


## Top items as ms per frame.
static func _per(d: Dictionary, n: float) -> Dictionary:
	var arr: Array = []
	for k: String in d:
		arr.append([k, float(d[k]) / 1000.0 / n])
	arr.sort_custom(func(x: Array, y: Array) -> bool: return x[1] > y[1])
	var out: Dictionary = {}
	for j: int in mini(14, arr.size()):
		out[arr[j][0]] = snappedf(arr[j][1], 0.001)
	return out


static func _avg(a: PackedFloat32Array) -> float:
	var s: float = 0.0
	for v: float in a:
		s += v
	return s / maxf(1.0, float(a.size()))


static func _pct(a: PackedFloat32Array, q: float) -> float:
	if a.is_empty():
		return 0.0
	var b: PackedFloat32Array = a.duplicate()
	b.sort()
	return b[clampi(int(ceil(q * b.size())) - 1, 0, b.size() - 1)]


## GPU A/B toggles (render visibility only).
func _apply_ab(what: String, on: bool) -> void:
	match what:
		"novfx":
			(main.get("vfx") as Node3D).visible = not on
		"nozones":
			(main.get("fx_view") as Node3D).visible = not on
		"nonumbers":
			(main.get("numbers") as CanvasItem).visible = not on
		"nolights":
			(main.get("lights") as Node3D).visible = not on
		"noshake":
			CombatFeel.shake_on = not on
		"noflash":
			(main.get("enemy_view") as EnemyView).flash_on = not on
		"noenemies":
			(main.get("enemy_view") as Node3D).visible = not on
		"noui":
			for n: String in ["hud", "controls", "toast", "notice", "numbers"]:
				var c: Variant = main.get(n)
				if c is CanvasItem:
					(c as CanvasItem).visible = not on


func _finish() -> void:
	FrameProf.on = false
	_result["date"] = Time.get_datetime_string_from_system()
	var f: FileAccess = FileAccess.open("user://deathbench.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(_result))
	f.close()
	print("GOLEM_DEATHBENCH_DONE")
	get_tree().quit(0)


## Settle frames are not measured: drop their items so the first fight frame carries only its own.
func _drop_frame() -> void:
	FrameProf.take()
	_prof_prev = Sim.world.prof.duplicate()
	_deaths_frame = 0
