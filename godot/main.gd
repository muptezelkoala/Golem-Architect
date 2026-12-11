extends Node3D
## Main scene: builds the world (Sim), the views, HUD and touch controls. Per frame: stick -> MoveDir, buttons ->
## Attack / UseSkill / Dodge / Gather commands; views read the sim (alpha) and its events (Sim.ticked).
## Command line / user://bench_request: --bench (in-game bench), --smoke (device smoke probe),
## --bench --sec S --enemies N (fight bench), --walkthrough (real route bench, Aşama 23.8), --village repaired|cleared (port flag until Aşama 25),
## --time H (time of day 0..24) / --time-scale K (day-night debug, Aşama 23.8).

var art: ArtDirector
var world_view: WorldView
var golem_view: GolemView
var enemy_view: EnemyView
var fx_view: CombatFxView
var vfx: VfxView
var lights: SceneLights
var day_night: DayNight
## Loading screen + shader pre-warm (Aşama 23.8); null once done.
var prewarm: Prewarm
var camera: IsoCamera
var controls: TouchControls
var hud: Hud
var numbers: DamageNumbers
var toast: LootToast
var debug_label: Label
var quality: int = 1
var bench_args: PackedStringArray = PackedStringArray()
## Wall time of main._process (input + view sync), ms.
var frame_ms: float = 0.0
## Damage events seen (device smoke test).
var damage_events: int = 0
var damage_to_enemies: int = 0
var _death_t: float = -1.0
var _cstate: TouchControls.ControlsState = TouchControls.ControlsState.new()
var _hstate: Hud.HudState = Hud.HudState.new()


func _ready() -> void:
	var args: PackedStringArray = launch_args()
	var bench: bool = "--bench" in args
	bench_args = args
	var sti: int = args.find("--sim-thread")
	if sti >= 0 and sti + 1 < args.size() and args[sti + 1] == "off":
		Sim.threaded = false
	var msi: int = args.find("--model-sheet")
	if msi >= 0 and msi + 1 < args.size():
		add_child(ModelSheet.new(args[msi + 1]))
		return
	Sim.start_new(1, not bench)
	var vi: int = args.find("--village")
	if vi >= 0 and vi + 1 < args.size():
		Sim.world.village_state = args[vi + 1]
		Sim.village_repaired = args[vi + 1] == "repaired"
	var adi: int = args.find("--art-diag")
	if adi >= 0 and adi + 1 < args.size():
		ArtDirector.diag = args[adi + 1].split(",")
	art = ArtDirector.new()
	add_child(art)
	var ci: int = args.find("--corruption")
	if ci >= 0 and ci + 1 < args.size():
		ArtDirector.corruption = clampf(args[ci + 1].to_float(), 0.0, 1.0)
	art.setup(quality)
	CombatFeel.setup()
	var tdi: int = args.find("--time")
	if tdi >= 0 and tdi + 1 < args.size():
		DayNight.hour = fposmod(args[tdi + 1].to_float(), 24.0)
	var tsi: int = args.find("--time-scale")
	if tsi >= 0 and tsi + 1 < args.size():
		DayNight.time_scale = maxf(0.0, args[tsi + 1].to_float())
	world_view = WorldView.new()
	add_child(world_view)
	world_view.setup(Sim.gen, Data.json("themes")[Sim.gen.world_def["theme"]], quality)
	art.theme_changed.connect(func(_id: String) -> void: world_view.rebuild_art())
	golem_view = GolemView.new()
	add_child(golem_view)
	var evi: int = args.find("--enemy-view")
	enemy_view = EnemyView.create(args[evi + 1] if evi >= 0 and evi + 1 < args.size() else EnemyView.default_kind())
	add_child(enemy_view)
	fx_view = CombatFxView.new()
	add_child(fx_view)
	fx_view.setup(Sim.gen.terrain)
	vfx = VfxView.new()
	add_child(vfx)
	vfx.setup(Sim.gen.terrain, quality)
	lights = SceneLights.new()
	add_child(lights)
	lights.setup(Sim.gen, vfx)
	art.theme_changed.connect(func(_id: String) -> void: lights.refresh())
	camera = IsoCamera.new()
	add_child(camera)
	camera.current = true
	enemy_view.set_camera(camera)
	day_night = DayNight.new()
	add_child(day_night)
	day_night.setup(art, lights, vfx, camera, self)
	art.theme_changed.connect(func(_id: String) -> void: day_night.apply_now(true))
	var ui: CanvasLayer = CanvasLayer.new()
	add_child(ui)
	numbers = DamageNumbers.new()
	ui.add_child(numbers)
	numbers.setup(camera, Sim.player_id)
	hud = Hud.new()
	ui.add_child(hud)
	toast = LootToast.new()
	ui.add_child(toast)
	controls = TouchControls.new()
	ui.add_child(controls)
	controls.dodge_pressed.connect(Sim.dodge)
	controls.attack_pressed.connect(Sim.attack)
	controls.skill_pressed.connect(Sim.use_skill)
	controls.gather_pressed.connect(_on_gather)
	for d: Dictionary in Sim.data.skills:
		_cstate.skill_icons.append(str(d["id"]))
		_cstate.skill_unlock.append(int(d["unlockLevel"]))
		_cstate.skill_cd.append(0.0)
	Sim.ticked.connect(_on_ticked)
	if OS.is_debug_build():
		debug_label = Label.new()
		debug_label.position = Vector2(16, hud.top_inset() + hud.xp_rect().size.y * 2.0 + 70.0)
		debug_label.add_theme_color_override("font_color", Color("#aab4c0"))
		debug_label.add_theme_font_size_override("font_size", 16)
		ui.add_child(debug_label)
		# Debug: time of day slider + speed (Aşama 23.8), top right.
		var dbg: Control = Control.new()
		dbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dbg.visible = not "--shot" in args
		ui.add_child(dbg)
		day_night.debug_ui(dbg, Vector2(get_viewport().get_visible_rect().size.x - 330.0, hud.top_inset() + 8.0))
	var p: SimEntity = Sim.player()
	world_view.update_focus(p.x, p.z, true)
	_sync()
	if "--smoke" in args and OS.is_debug_build():
		var sp: Node = (load("res://debug/smoke_probe.gd") as GDScript).new()
		sp.set("main", self)
		add_child(sp)
	var shi: int = args.find("--shot")
	if shi >= 0 and shi + 1 < args.size() and OS.is_debug_build():
		var sh: Node = (load("res://debug/shot_probe.gd") as GDScript).new()
		sh.set("main", self)
		sh.set("spot", args[shi + 1])
		var fxi: int = args.find("--fx")
		if fxi >= 0 and fxi + 1 < args.size():
			sh.set("fx", args[fxi + 1])
		add_child(sh)
	# Loading screen + shader pre-warm (Aşama 23.8): start, village, camps, west forest road; not for screenshots.
	if not "--shot" in args and not "--no-prewarm" in args:
		var p0: SimEntity = Sim.player()
		var spots: Array[Vector3] = [Vector3(p0.x, 0.0, p0.z)]
		var vd: Dictionary = Sim.gen.world_def["village"]
		spots.append(Vector3(float(vd["x"]), 0.0, float(vd["z"])))
		for c: SimWorld.CampState in Sim.world.camps:
			spots.append(Vector3(c.x, 0.0, c.z))
		spots.append(Vector3(-40.0, 0.0, 1.0))
		spots.append(Vector3(p0.x, 0.0, p0.z))
		enemy_view.prewarm_looks()
		prewarm = Prewarm.new(spots)
		add_child(prewarm)
	if "--walkthrough" in args:
		# Walkthrough bench (Aşama 23.8): normal new game, fixed route, day / night (bench/walkthrough.gd).
		var wk: Node = (load("res://bench/walkthrough.gd") as GDScript).new()
		wk.set("main", self)
		add_child(wk)
	elif bench:
		var b: Node = (load("res://bench/bench.gd") as GDScript).new()
		b.set("main", self)
		add_child(b)


## Command line + (debug APK) user://bench_request: one line of args, written with
## adb shell run-as com.golemarchitect.godot sh -c "echo --bench > files/bench_request" (the launcher drops intent extras).
static func launch_args() -> PackedStringArray:
	var args: PackedStringArray = OS.get_cmdline_args() + OS.get_cmdline_user_args()
	if FileAccess.file_exists("user://bench_request"):
		args.append_array(FileAccess.get_file_as_string("user://bench_request").strip_edges().split(" ", false))
		DirAccess.remove_absolute("user://bench_request")
	return args


func _on_gather() -> void:
	assert(Sim.readable(), "sim tick in flight: world not readable")
	var p: SimEntity = Sim.player()
	var i: int = ProgressSys.nearest_node(Sim.world, p.x, p.z, 0.5)
	if i >= 0:
		Sim.gather(i)


func _on_ticked(events: Array[Dictionary]) -> void:
	for ev: Dictionary in events:
		if ev["type"] == "damage":
			damage_events += 1
			if int(ev["target"]) != Sim.player_id:
				damage_to_enemies += 1
		elif ev["type"] == "playerDied" and int(ev["id"]) == Sim.player_id:
			_death_t = 0.0
	CombatFeel.on_events(events, Sim.player_id)
	enemy_view.on_events(events)
	fx_view.on_events(events)
	vfx.on_events(events, Sim.world)
	lights.on_events(events)
	golem_view.on_events(events, Sim.player_id)
	world_view.on_events(events)
	numbers.on_events(events, Sim.world)
	toast.on_events(events, Sim.player_id)


func _process(delta: float) -> void:
	if not Sim.has_world():
		return
	var t0: int = Time.get_ticks_usec()
	if not get_tree().root.has_meta("bench_drive"):
		var w: PackedFloat64Array = StickMath.to_world(controls.stick.x, controls.stick.y)
		Sim.set_move_dir(w[0], w[1])
		_hold_repeat()
	_sync()
	_ui(delta)
	frame_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	if debug_label != null and Engine.get_frames_drawn() % 15 == 0:
		debug_label.text = tr("debug.stats") % [Engine.get_frames_per_second(), enemy_view.visible_count, world_view.chunk_count(), Sim.tick_ms]


## Hold to use (Aşama 23.8): each held button repeats as soon as its cooldown ends; at most one command per button
## per two sim ticks (the command must reach the sim before the cooldown is read again). Sim refuses anything early.
var _hold_tick: Dictionary = {}


func _hold_repeat() -> void:
	var held: PackedStringArray = controls.held_actions()
	if held.is_empty():
		return
	var p: SimEntity = Sim.player()
	if p == null or p.hp <= 0:
		return
	var tick: int = Sim.world.tick
	for a: String in held:
		if tick - int(_hold_tick.get(a, -100)) < 2:
			continue
		var ready: bool = false
		if a == "attack":
			ready = HoldRepeat.attack_ready(p)
		elif a == "dodge":
			ready = HoldRepeat.dodge_ready(p)
		else:
			ready = HoldRepeat.skill_ready(p, int(a.substr(5)), _cstate.skill_unlock)
		if not ready:
			continue
		_hold_tick[a] = tick
		if a == "attack":
			Sim.attack()
		elif a == "dodge":
			Sim.dodge()
		else:
			Sim.use_skill(int(a.substr(5)))


func _sync() -> void:
	assert(Sim.readable(), "sim tick in flight: world not readable")
	var p: SimEntity = Sim.player()
	var a: float = Sim.alpha()
	# Hit-stop (Aşama 23.9): animation clocks pause, the sim and positions do not.
	var adt: float = CombatFeel.step(Sim.frame_dt)
	golem_view.sync(p, a, adt, Sim.frame_dt)
	enemy_view.sync(Sim.world, a, Sim.frame_dt, adt)
	fx_view.sync(Sim.world, Sim.frame_dt)
	var focus: Vector3 = golem_view.position
	var warming: bool = prewarm != null and is_instance_valid(prewarm) and prewarm.active()
	if warming:
		focus = prewarm.focus()
	vfx.sync(Sim.world, Sim.frame_dt, focus)
	lights.sync(Sim.frame_dt, focus)
	numbers.sync(Sim.frame_dt)
	camera.follow(focus + Vector3(0, 0.6, 0) + CombatFeel.shake_offset())
	world_view.update_focus(focus.x, focus.z, warming)
	if warming and prewarm.step():
		for fx: String in vfx.effect_names():
			vfx.play(fx, focus.x + 2.0, focus.z + 2.0)
	world_view.animate_npcs(float(Time.get_ticks_msec()) * 0.001)


## HUD + buttons from the sim state (snapshots; UI never reads the sim itself).
func _ui(delta: float) -> void:
	assert(Sim.readable(), "sim tick in flight: world not readable")
	var w: SimWorld = Sim.world
	var p: SimEntity = Sim.player()
	_cstate.level = p.level
	for i: int in p.skill_ids.size():
		_cstate.skill_cd[i] = float(p.skill_cd[i]) / float(maxi(1, p.skill_cd_total[i]))
	_cstate.attack_cd = float(p.cooldown_ticks) / float(maxi(1, p.cooldown_total))
	_cstate.dodge_cd = float(p.dodge_cooldown) / float(maxi(1, p.dodge_cooldown_total))
	_cstate.gather = p.dead_ticks == 0 and p.gather_node < 0 and ProgressSys.nearest_node(w, p.x, p.z, 0.5) >= 0
	controls.set_state(_cstate)
	_hstate.hp = p.hp
	_hstate.max_hp = p.max_hp
	_hstate.xp = p.xp
	_hstate.xp_next = Sim.data.xp_to_next(p.level)
	_hstate.level = p.level
	_hstate.slots_used = Loot.slots_used(p.inventory, p.materials)
	_hstate.slots_max = int(Sim.data.loot["inventorySlots"])
	_hstate.gold = p.gold
	var pend: int = 0
	for q: Dictionary in p.pending_loot:
		pend += int(q["n"])
	_hstate.pending = pend
	_hstate.pending_full = p.pending_loot.size() >= w.pending_max
	_hstate.fade = 0.0
	if _death_t >= 0.0:
		_death_t += delta
		var d: Dictionary = Sim.data.death
		var back: float = Sim.data.death_respawn_sec()
		var t: float = _death_t
		if t < float(d["fadeOutAt"]):
			_hstate.fade = 0.0
		elif t < float(d["fadeOutAt"]) + float(d["fadeOut"]):
			_hstate.fade = (t - float(d["fadeOutAt"])) / float(d["fadeOut"])
		elif t < back:
			_hstate.fade = 1.0
		else:
			_hstate.fade = maxf(0.0, 1.0 - (t - back) / float(d["fadeIn"]))
			if _hstate.fade <= 0.0:
				_death_t = -1.0
	hud.set_state(_hstate)
	toast.place(hud.pending_pos() + Vector2(0, hud.xp_rect().size.y * 0.6), hud.xp_rect().size.y * 1.15)
	toast.tick(delta)
