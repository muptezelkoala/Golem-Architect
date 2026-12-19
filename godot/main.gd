extends Node3D
## Main scene: builds the world (Sim), the views, HUD and touch controls. Per frame: stick -> MoveDir, buttons ->
## Attack / UseSkill / Dodge / Gather commands; views read the sim (alpha) and its events (Sim.ticked).
## Command line / user://bench_request: --bench (in-game bench), --smoke (device smoke probe),
## --bench --sec S --enemies N (fight bench), --walkthrough (real route bench, Aşama 23.8), --village repaired|cleared (port flag until Aşama 25),
## --time H (time of day 0..24) / --time-scale K (day-night debug, Aşama 23.8).
## Aşama 24: a plain start shows the main menu first (no world behind it; --menu forces it for the smoke test,
## --no-menu skips it); a choice reloads this scene into the game, Save.pending_slot applied before the views.
## Windows (GameUi): tab bar + pause button; automatic save on entering the village border and on going to the
## background.

var art: ArtDirector
var world_view: WorldView
var village_view: VillageView
var bubbles: Bubbles
var travel_marker: TravelMarker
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
var notice: Notice
var debug_label: Label
var game_ui: GameUi
## Dialogue camera blend 0..1 (Aşama 27).
var _dlg_t: float = 0.0
var menu: MainMenu
## Normal play (not a bench / smoke / screenshot run): menu, settings quality, automatic saves.
var plain: bool = false
## Görev 20i: every view exists (the staged build reached the first sync); _process waits for it.
var _built: bool = false
## Görev 20i: a loading step that never completes gives up after this (the game streams the rest).
const LOAD_STEP_TIMEOUT_MS: int = 60000
## Görev 20i: model files loaded on threads, kept alive until WorldView.setup used them.
var _preloaded: Array[Resource] = []
var _in_village: bool = false
var _corruption_manual: bool = false
var _corr_f: float = 1.0
## Debug: window to open once the loading pre-warm is done (--open bag|map|...).
var _open_at_start: String = ""
## Debug (Görev 32a): scripted scene to play once the loading pre-warm is done (--scene <id>, data/scenes/<id>.json).
var _scene_at_start: String = ""
## Görev 20h: graphics tier of this world (Graphics.TIERS index: 0 Low, 1 Medium, 2 High).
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
	# Aşama 28 (debug, UI screenshots): --ui-view WxH [DP] lays the whole game out at that logical screen size
	# (letterboxed on the tablet) with DP viewport px per dp (phone density); --ui-scale S sets the UI size for
	# this run only (not saved).
	var uvi: int = args.find("--ui-view")
	if uvi >= 0 and uvi + 1 < args.size() and OS.is_debug_build():
		var wh: PackedStringArray = args[uvi + 1].split("x")
		get_tree().root.content_scale_size = Vector2i(int(wh[0]), int(wh[1]))
		get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		if uvi + 2 < args.size() and args[uvi + 2].is_valid_float():
			UiTheme.dp_test = float(args[uvi + 2])
	# Aşama 32.2 (debug, PC captures): --capture-size WxH renders the root viewport at exactly WxH whatever the window
	# size (stretch mode viewport; 2D factor = the canvas_items scale of a WxH window, so the frame is identical to a
	# WxH window). tools/art/pc-shot and ground-trial open a small window that fits any desktop.
	var csi: int = args.find("--capture-size")
	if csi >= 0 and csi + 1 < args.size() and OS.is_debug_build():
		var cs: PackedStringArray = args[csi + 1].split("x")
		var base: Vector2 = Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width")), float(ProjectSettings.get_setting("display/window/size/viewport_height")))
		var root: Window = get_tree().root
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		var f: float = minf(float(cs[0]) / base.x, float(cs[1]) / base.y)
		# the viewport renders at content_scale_size / factor: pre-multiply so the frame is exactly WxH
		root.content_scale_size = Vector2i(roundi(float(cs[0]) * f), roundi(float(cs[1]) * f))
		root.content_scale_factor = f
	# PC test tools (tools/pc-godot, debug builds): the small test window does not take the focus and stays always on top
	if "--pc-test-window" in args and OS.is_debug_build():
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	# Görev 09 (debug, screenshots): FPS read-out on for this run without writing the settings file
	if "--show-fps" in args and OS.is_debug_build():
		Settings.show_fps = true
	var usi: int = args.find("--ui-scale")
	if usi >= 0 and usi + 1 < args.size() and OS.is_debug_build():
		Settings.override_ui_scale(float(args[usi + 1]))
	var msi: int = args.find("--model-sheet")
	if msi >= 0 and msi + 1 < args.size() and OS.is_debug_build():
		# debug/ is excluded from release exports: never name ModelSheet here (parse error in the Play AAB).
		var msh: Node = (load("res://debug/model_sheet.gd") as GDScript).new(args[msi + 1])
		add_child(msh)
		return
	plain = not (bench or "--smoke" in args or "--shot" in args or "--walkthrough" in args or "--no-menu" in args or "--ground-trial" in args)
	if "--smoke" in args:
		# The smoke test never touches the player's own slots; a fresh smoke run starts with no smoke slots.
		Save.dir = "user://smoke_saves/"
		if not "--menu" in args and not Save.menu_done:
			for s: String in Save.slots():
				Save.delete(s)
	# Görev 08 (H1): --quality-flow Q (debug) = the in-game quality change test: plain start (smoke saves, no menu),
	# switch to Q through SettingsWindow.switch_quality, check the reloaded world (GOLEM_QFLOW lines), restore, quit
	var qfi: int = args.find("--quality-flow")
	if qfi >= 0 and qfi + 1 < args.size() and OS.is_debug_build():
		Save.dir = "user://smoke_saves/"
		Save.menu_done = true
		if not Engine.has_meta("qflow"):
			Engine.set_meta("qflow", {"target": start_quality(false, 1, PackedStringArray(["--tier", args[qfi + 1]]), 1), "orig": Settings.quality, "stage": 0, "keep": "--quality-flow-keep" in args})
		_quality_flow.call_deferred()
	if not Save.menu_done and (plain or "--menu" in args):
		Sim.clear()
		var ml: CanvasLayer = CanvasLayer.new()
		add_child(ml)
		menu = MainMenu.new()
		ml.add_child(menu)
		if "--smoke" in args and OS.is_debug_build():
			var mp: Node = (load("res://debug/smoke_probe.gd") as GDScript).new()
			mp.set("main", self)
			mp.set("menu_mode", true)
			add_child(mp)
		return
	Save.menu_done = true
	_build_world(args, bench)


## Görev 20i: the world build in stages, each followed by one frame (the loading screen redraws and its bar moves;
## no stage blocks long without a redraw). _process / _notification wait for _built; the sim is paused meanwhile.
func _build_world(args: PackedStringArray, bench: bool) -> void:
	var was_paused: bool = Sim.paused
	Sim.paused = true
	var shot_run: bool = "--shot" in args or "--material-sheet" in args or "--ground-trial" in args
	if not shot_run:
		var fresh: bool = not LoadScreen.active()
		LoadScreen.open(get_tree()).reset_bar()
		if fresh:
			await get_tree().process_frame  # added at this frame's flush: drawn before the first stage
		# Görev 20i: no 3D behind the screen while the world is built (cheaper frames); the pre-warm turns it on
		get_viewport().disable_3d = true
	await _stage("load.world", 0.05)
	quality = start_quality(plain, Settings.quality, args, quality)
	Sim.launch_args = args
	Sim.start_new(1, not bench)
	Sim.paused = true
	var new_game: bool = Save.pending_slot == ""
	if Save.pending_slot != "":
		var err: Error = Save.apply(Save.pending_slot)
		if err != OK:
			push_error("load %s failed: %d" % [Save.pending_slot, err])
		if Save.pending_slot == SettingsWindow.RELOAD_SLOT:
			Save.delete(SettingsWindow.RELOAD_SLOT)
		Save.pending_slot = ""
	else:
		Save.reset_progress()
		VillageSys.escort_begin(Sim.world, Sim.player())
		if plain and not Settings.intro_seen:
			_open_at_start = "intro"
	# Aşama 32.0 (debug, screenshots): the golem cannot die (tools/art/pc-shot passes it).
	Sim.world.debug_invulnerable = "--invulnerable" in args and OS.is_debug_build()
	var vi: int = args.find("--village")
	if vi >= 0 and vi + 1 < args.size():
		VillageSys.force_state(Sim.world, "start", args[vi + 1])
	var adi: int = args.find("--art-diag")
	if adi >= 0 and adi + 1 < args.size():
		ArtDirector.diag = args[adi + 1].split(",")
	await _stage("load.art", 0.15)
	art = ArtDirector.new()
	add_child(art)
	var ci: int = args.find("--corruption")
	if ci >= 0 and ci + 1 < args.size():
		ArtDirector.corruption = clampf(args[ci + 1].to_float(), 0.0, 1.0)
		_corruption_manual = true
	if not _corruption_manual and Sim.world.village_state != "invaded":
		ArtDirector.corruption = 0.0
	_corr_f = ArtDirector.corruption
	art.setup(quality)
	CombatFeel.setup()
	var tdi: int = args.find("--time")
	if tdi >= 0 and tdi + 1 < args.size():
		DayNight.hour = fposmod(args[tdi + 1].to_float(), 24.0)
	var tsi: int = args.find("--time-scale")
	if tsi >= 0 and tsi + 1 < args.size():
		DayNight.time_scale = maxf(0.0, args[tsi + 1].to_float())
	await _stage("load.models", 0.16)
	await _preload_models(0.16, 0.24)
	await _stage("load.terrain", 0.24)
	world_view = WorldView.new()
	add_child(world_view)
	world_view.setup(Sim.gen, Data.json("themes")[Sim.gen.world_def["theme"]], ArtDirector.quality)
	_preloaded.clear()
	art.theme_changed.connect(func(_id: String) -> void: world_view.rebuild_art())
	await _stage("load.views", 0.32)
	village_view = VillageView.new()
	add_child(village_view)
	village_view.setup(Sim.gen)
	bubbles = Bubbles.new()
	add_child(bubbles)
	travel_marker = TravelMarker.new()
	add_child(travel_marker)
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
	vfx.setup(Sim.gen.terrain, ArtDirector.quality)
	await _stage("load.lights", 0.38)
	lights = SceneLights.new()
	add_child(lights)
	lights.setup(Sim.gen, vfx)
	lights.props_view.stream_q = world_view.stream_q  # Görev 17 (devam): props share the frame-budgeted render queue
	art.theme_changed.connect(func(_id: String) -> void: lights.refresh())
	camera = IsoCamera.new()
	add_child(camera)
	camera.current = true
	if OS.is_debug_build() and "--buffer-info" in args:
		camera.compositor = Compositor.new()
		camera.compositor.compositor_effects = [BufferInfo.new()]
	var zi: int = args.find("--zoom")
	if zi >= 0 and zi + 1 < args.size() and OS.is_debug_build():
		camera.debug_zoom = clampf(float(args[zi + 1]), 0.1, 3.0)
	enemy_view.set_camera(camera)
	day_night = DayNight.new()
	add_child(day_night)
	day_night.setup(art, lights, vfx, camera, self)
	RenderFx.add_probes(self, Sim.gen, ArtDirector.quality_settings())
	art.theme_changed.connect(func(_id: String) -> void: day_night.apply_now(true))
	art.grade_changed.connect(func() -> void: day_night.apply_now(true))
	await _stage("load.ui", 0.42)
	var ui: CanvasLayer = CanvasLayer.new()
	add_child(ui)
	numbers = DamageNumbers.new()
	ui.add_child(numbers)
	numbers.setup(camera, Sim.player_id)
	hud = Hud.new()
	ui.add_child(hud)
	toast = LootToast.new()
	ui.add_child(toast)
	notice = Notice.new()
	ui.add_child(notice)
	controls = TouchControls.new()
	ui.add_child(controls)
	controls.dodge_pressed.connect(Sim.dodge)
	controls.attack_pressed.connect(Sim.attack)
	controls.skill_pressed.connect(Sim.use_skill)
	controls.gather_pressed.connect(_on_gather)
	controls.interact_pressed.connect(_on_interact)
	game_ui = GameUi.new()
	game_ui.controls = controls
	for ch: Node in get_children():
		if ch is Node3D:
			game_ui.world_nodes.append(ch)
	game_ui.hide_nodes = [hud, toast, numbers, notice] as Array[CanvasItem]
	ui.add_child(game_ui)
	for d: Dictionary in Sim.data.skills:
		_cstate.skill_icons.append(str(d["id"]))
		_cstate.skill_unlock.append(int(d["unlockLevel"]))
		_cstate.skill_cd.append(0.0)
	Sim.ticked.connect(_on_ticked)
	if OS.is_debug_build():
		# Aşama 29: the stats line is opt-in (--stats) and sits bottom-left above the joystick, away from the loot toast.
		if "--stats" in bench_args:
			debug_label = Label.new()
			debug_label.add_theme_color_override("font_color", Color("#aab4c0"))
			debug_label.add_theme_font_size_override("font_size", 16)
			debug_label.position = Vector2(16, get_viewport().get_visible_rect().size.y * 0.62)
			ui.add_child(debug_label)
			game_ui.hide_nodes.append(debug_label)
		# Debug: time of day slider + speed (Aşama 23.8), top right.
		var dbg: Control = Control.new()
		dbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dbg.visible = not "--shot" in args
		ui.add_child(dbg)
		game_ui.hide_nodes.append(dbg)
		day_night.debug_ui(dbg, Vector2(game_ui.pause_button().position.x - 340.0, hud.top_inset() + 8.0))
	var oi: int = args.find("--open")
	if oi >= 0 and oi + 1 < args.size() and OS.is_debug_build():
		_open_at_start = args[oi + 1]
	var si: int = args.find("--scene")
	if si >= 0 and si + 1 < args.size() and OS.is_debug_build():
		_scene_at_start = args[si + 1]
	var p: SimEntity = Sim.player()
	_in_village = _inside_village(p)
	await _stage("load.ground", 0.46)
	p = Sim.player()
	if shot_run:
		world_view.update_focus(p.x, p.z, true)
	else:
		# Görev 20i: ground ring on the worker + main thread, one frame per step (was one 5-10 s frame)
		var tg: int = Time.get_ticks_msec()
		while true:
			var pr: float = world_view.load_step(p.x, p.z)
			LoadScreen.progress(lerpf(0.46, 0.7, pr))
			if pr >= 0.999 or Time.get_ticks_msec() - tg > LOAD_STEP_TIMEOUT_MS:
				break
			await get_tree().process_frame
	_sync()
	_built = true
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
	# Windows dev (debug): --capture OUT.png [SEC] saves the frame + PC FPS and quits (debug/pc_capture.gd, tools/art/pc-shot).
	var cpi: int = args.find("--capture")
	if cpi >= 0 and cpi + 1 < args.size() and OS.is_debug_build():
		var cp: Node = (load("res://debug/pc_capture.gd") as GDScript).new()
		cp.set("out_path", args[cpi + 1])
		if cpi + 2 < args.size() and args[cpi + 2].is_valid_float():
			cp.set("wait_s", float(args[cpi + 2]))
		add_child(cp)
	# Görev 20h (debug): --visual-check SPOTS OUTDIR = fixed-spot frames + visibility checks (debug/visual_probe.gd,
	# tools/visual-check on PC and tablet).
	var vci: int = args.find("--visual-check")
	if vci >= 0 and vci + 1 < args.size() and OS.is_debug_build():
		var vp: Node = (load("res://debug/visual_probe.gd") as GDScript).new()
		vp.set("main", self)
		vp.set("spots", args[vci + 1].split(","))
		if vci + 2 < args.size() and not args[vci + 2].begins_with("--"):
			vp.set("out_dir", args[vci + 2])
		add_child(vp)
	# Aşama 30.5+31 (debug): material library page / biome test area (debug/material_sheet.gd).
	var msh: int = args.find("--material-sheet")
	if msh >= 0 and OS.is_debug_build():
		var ms: Node = (load("res://debug/material_sheet.gd") as GDScript).new()
		ms.set("main", self)
		ms.set("mode", args[msh + 1] if msh + 1 < args.size() else "library")
		add_child(ms)
	# Aşama 32.2 (debug): ground texture trial area (debug/ground_trial.gd, tools/art/ground-trial).
	var gti: int = args.find("--ground-trial")
	if gti >= 0 and gti + 1 < args.size() and OS.is_debug_build():
		var gt: Node = (load("res://debug/ground_trial.gd") as GDScript).new()
		gt.set("main", self)
		gt.set("cfg_path", args[gti + 1])
		add_child(gt)
	# Loading screen + shader pre-warm (Aşama 23.8; Görev 20i: start, village and the nearest camp only, the far
	# frontier camps / the west road drew the same materials and cost ~25 s); not for screenshots.
	if not "--shot" in args and not "--no-prewarm" in args and msh < 0 and gti < 0:
		var p0: SimEntity = Sim.player()
		var spots: Array[Vector3] = Prewarm.pick_spots(Vector3(p0.x, 0.0, p0.z), Sim.gen.world_def["village"], Sim.world.camps)
		await _stage("load.enemies", 0.72)
		var looks: Array[String] = enemy_view.prewarm_keys()
		var tl: int = Time.get_ticks_msec()
		for li: int in looks.size():
			enemy_view.prewarm_one(looks[li])
			LoadScreen.progress(lerpf(0.72, 0.73, float(li + 1) / float(looks.size())))
			if Time.get_ticks_msec() - tl > 30 or li == looks.size() - 1:
				await get_tree().process_frame
				tl = Time.get_ticks_msec()
		# Görev 58a: the first 3D frame compiles the pipelines (~5 s on a cold cache): draw the notice one frame first.
		# Only while no tier is stored yet (first install; later starts hit the warm cache).
		if plain and not Settings.gfx_auto:
			await _stage("load.first", 0.74)
		get_viewport().disable_3d = false
		LoadScreen.stage("load.warm", 0.75)
		prewarm = Prewarm.new(spots, was_paused)
		# Görev 20i: no tier chosen yet (first start / Auto-detect): measure after the pre-warm, behind the same screen
		if plain and not Settings.gfx_auto:
			prewarm.after = _auto_tier.bind(new_game)
		add_child(prewarm)
	else:
		get_viewport().disable_3d = false
		Sim.paused = was_paused
		LoadScreen.close()
	if "--walkthrough" in args:
		# Walkthrough bench (Aşama 23.8): normal new game, fixed route, day / night (bench/walkthrough.gd).
		var wk: Node = (load("res://bench/walkthrough.gd") as GDScript).new()
		wk.set("main", self)
		# Aşama 30.5+31: --soak SEC repeats the route for SEC seconds (thermal / sustained FPS, renderer trial).
		# Aşama 32.3b-2: --move-mix = walk / run / dodge / quick turns on the open legs (movement test of the cover map).
		wk.set("move_mix", "--move-mix" in args)
		if "--walk-route" in args:
			var wri: int = args.find("--walk-route")
			# Görev 20f: --walk-route village = the village raid fight then a walk in the village; else the frontier legs
			wk.set("village_route" if wri + 1 < args.size() and args[wri + 1] == "village" else "travel_route", true)
			wk.set("diag_list", PackedStringArray(["base"]))
		var ski: int = args.find("--soak")
		if ski >= 0 and ski + 1 < args.size():
			wk.set("soak_s", float(args[ski + 1]))
		var dai: int = args.find("--diag-at")
		if dai >= 0 and dai + 1 < args.size():
			var xz: PackedStringArray = args[dai + 1].split(",")
			wk.set("diag_at", Vector2(float(xz[0]), float(xz[1])))
		# Görev 07: --diag-list a,b,c = A/B steps to run (default walkthrough DIAG)
		var dli: int = args.find("--diag-list")
		if dli >= 0 and dli + 1 < args.size():
			wk.set("diag_list", args[dli + 1].split(","))
		add_child(wk)
	elif bench:
		# Görev 12: --bench --deathbench = repeatable death / mass-kill scene (bench/death_bench.gd)
		var b: Node = (load("res://bench/death_bench.gd" if "--deathbench" in args else "res://bench/bench.gd") as GDScript).new()
		b.set("main", self)
		add_child(b)


## Görev 20i: the theme's model files load in parallel (ResourceLoader threads) while the bar moves; held in
## _preloaded until WorldView.setup (ArtAssets.warm_meshes) found them in the resource cache.
func _preload_models(p0: float, p1: float) -> void:
	var waiting: PackedStringArray = []
	for path: String in ArtAssets.warm_paths():
		if not ResourceLoader.has_cached(path) and ResourceLoader.load_threaded_request(path, "", true) == OK:
			waiting.append(path)
	var total: int = maxi(1, waiting.size())
	while not waiting.is_empty():
		for i: int in range(waiting.size() - 1, -1, -1):
			var st: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(waiting[i])
			if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				continue
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				_preloaded.append(ResourceLoader.load_threaded_get(waiting[i]))
			waiting.remove_at(i)
		LoadScreen.progress(lerpf(p0, p1, 1.0 - float(waiting.size()) / float(total)))
		if not waiting.is_empty():
			await get_tree().process_frame


func _auto_tier(new_game: bool, was_paused: bool) -> void:
	var at: AutoTier = AutoTier.new()
	at.was_paused = was_paused
	at.new_game = new_game
	at.built_tier = quality
	add_child(at)


## Görev 20i: next loading stage (text + bar), then one frame so the screen redraws.
func _stage(key: String, p: float) -> void:
	LoadScreen.stage(key, p)
	await get_tree().process_frame


## Command line + (debug APK) user://bench_request: one line of args, written with
## adb shell run-as com.golemarchitect.godot sh -c "echo --bench > files/bench_request" (the launcher drops intent extras).
## The request file is read once per process (Aşama 24: kept for the scene reloads of Load / Continue).
static func launch_args() -> PackedStringArray:
	if Engine.has_meta("golem_args"):
		return Engine.get_meta("golem_args")
	var args: PackedStringArray = OS.get_cmdline_args() + OS.get_cmdline_user_args()
	if FileAccess.file_exists("user://bench_request"):
		args.append_array(FileAccess.get_file_as_string("user://bench_request").strip_edges().split(" ", false))
		DirAccess.remove_absolute("user://bench_request")
	Engine.set_meta("golem_args", args)
	return args


func _on_gather() -> void:
	assert(Sim.readable(), "sim tick in flight: world not readable")
	var p: SimEntity = Sim.player()
	var i: int = ProgressSys.nearest_node(Sim.world, p.x, p.z, 0.5)
	if i >= 0:
		Sim.gather(i)


## Village / quest / forge announcements from sim events (one line at a time, English keys via tr()).
func _notices(events: Array[Dictionary]) -> void:
	for ev: Dictionary in events:
		match str(ev["type"]):
			"villageState":
				if ev["state"] == "cleared":
					notice.push(tr("toast.village_freed"))
				elif ev["state"] == "repaired":
					notice.push(tr("toast.village_repaired"))
			"villageStage":
				notice.push(tr("toast.stage") % [int(ev["stage"]), int(Sim.data.village["repair"]["stages"])])
			"quest":
				if int(ev["id"]) != Sim.player_id:
					continue
				var key: String = "quest." + str(ev["quest"])
				match str(ev["what"]):
					"start":
						notice.push(tr("toast.quest_start") % tr(key))
					"done":
						notice.push(tr("toast.quest_done") % tr(key))
					"ready":
						notice.push(tr("toast.quest_ready") % tr(key))
			"combatBlocked":
				if int(ev["id"]) == Sim.player_id:
					notice.push(tr("toast.combat_blocked"))
			"travel":
				if int(ev["id"]) != Sim.player_id:
					continue
				if ev["what"] == "done":
					notice.push(tr("travel.arrived"))
				elif ev["what"] == "stop" and ev["reason"] == "enemy":
					notice.push(tr("travel.enemy"))
				elif ev["what"] == "stop" and ev["reason"] == "blocked":
					notice.push(tr("travel.stopped"))
			"escortDone":
				notice.push(tr("toast.escort_done"))
			"levelUp":
				# TS HUD banner (Aşama 26 parity): "Level N" + healed / stronger.
				if int(ev["id"]) == Sim.player_id:
					notice.push(tr("toast.level_up") % int(ev["level"]))


## Camera: the golem, eased toward the golem / NPC midpoint, closer and lifted above the dialogue panel while one
## is open (_dlg_t 0..1, smoothstep).
func _follow_camera(focus: Vector3) -> void:
	var e: float = _dlg_t * _dlg_t * (3.0 - 2.0 * _dlg_t)
	var target: Vector3 = focus + Vector3(0, 0.6, 0) + CombatFeel.shake_offset() * (1.0 - e)
	if e > 0.0:
		var npc: Vector3 = Vector3(game_ui.npc_at.x, focus.y, game_ui.npc_at.y)
		if game_ui.npc_at == Vector2.INF:
			npc = focus
		target = target.lerp((focus + npc) * 0.5 + Vector3(0, 0.9, 0), e)
	camera.zoom = lerpf(1.0, 0.6, e)
	# Görev 32a: a scripted scene's camera path overrides the framing (render only).
	var sc: ScenePlayer = game_ui.scene if game_ui != null else null
	var scene_cam: bool = sc != null and sc.is_playing() and sc.cam_active
	if scene_cam:
		camera.set_scene(_scene_focus(sc.cam_point, focus) + Vector3(0, 0.6, 0), sc.cam_zoom)
	target = camera.scene_target(target, get_process_delta_time(), scene_cam)
	camera.follow(target, maxf(0.16 * e, 0.12 * camera.scene_weight()))


## World x / z of a scene camera point -> 3D (terrain height; the golem's height while a tick is in flight).
func _scene_focus(xz: Vector2, focus: Vector3) -> Vector3:
	var y: float = focus.y
	if Sim.readable() and Sim.gen != null and Sim.gen.terrain != null:
		y = Sim.gen.terrain.height_at(xz.x, xz.y)
	return Vector3(xz.x, y, xz.y)


func _on_interact() -> void:
	assert(Sim.readable(), "sim tick in flight: world not readable")
	var p: SimEntity = Sim.player()
	var it: Dictionary = VillageSys.nearest_interactable(Sim.world, p.x, p.z)
	if not it.is_empty() and p.dead_ticks == 0:
		game_ui.npc_at = Vector2(float(it["wx"]), float(it["wz"]))
		game_ui.open_npc(str(it["npc"]))


func _on_ticked(events: Array[Dictionary]) -> void:
	for ev: Dictionary in events:
		if ev["type"] == "damage":
			damage_events += 1
			if int(ev["target"]) != Sim.player_id:
				damage_to_enemies += 1
		elif ev["type"] == "playerDied" and int(ev["id"]) == Sim.player_id:
			_death_t = 0.0
	var t: int = FrameProf.now()
	CombatFeel.on_events(events, Sim.player_id)
	t = FrameProf.lap("ev_feel", t)
	game_ui.on_events(events, Sim.player_id)
	t = FrameProf.lap("ev_codex", t)
	enemy_view.on_events(events)
	t = FrameProf.lap("ev_enemy", t)
	fx_view.on_events(events)
	t = FrameProf.lap("ev_fx", t)
	vfx.on_events(events, Sim.world)
	t = FrameProf.lap("ev_vfx", t)
	lights.on_events(events)
	t = FrameProf.lap("ev_lights", t)
	golem_view.on_events(events, Sim.player_id)
	t = FrameProf.lap("ev_golem", t)
	world_view.on_events(events)
	t = FrameProf.lap("ev_world", t)
	numbers.on_events(events, Sim.world)
	t = FrameProf.lap("ev_numbers", t)
	toast.on_events(events, Sim.player_id)
	t = FrameProf.lap("ev_toast", t)
	_notices(events)
	FrameProf.lap("ev_notices", t)


## Görev 08 / 20h: graphics tier the world starts at: the stored setting on a plain start (also after an in-game change,
## which reloads the scene) and in the quality flow test; bench / walkthrough / shot runs: --tier low|medium|high|0..2
## (default Medium; old names map: minimum -> low, ultra -> high) or --quality 0|1|2.
static func start_quality(p_plain: bool, settings_q: int, args: PackedStringArray, fallback: int) -> int:
	var q: int = settings_q if p_plain or "--quality-flow" in args else fallback
	var qi: int = args.find("--quality")
	if qi >= 0 and qi + 1 < args.size():
		q = Graphics.from_old_quality(int(args[qi + 1]))
	var ti: int = args.find("--tier")
	if ti >= 0 and ti + 1 < args.size():
		var tn: String = {"minimum": "low", "ultra": "high"}.get(args[ti + 1], args[ti + 1])
		var n: int = Graphics.TIERS.find(tn)
		q = n if n >= 0 else int(args[ti + 1])
	return clampi(q, 0, Graphics.TIERS.size() - 1)


## Görev 08 (H1) quality flow (debug): stage 0 records the world, switches quality like the Settings button; stage 1
## (the reloaded scene) checks stored and applied quality, 3D scale, golem place and progress, restores, quits.
func _quality_flow() -> void:
	var st: Dictionary = Engine.get_meta("qflow")
	await get_tree().create_timer(5.0).timeout
	var p: SimEntity = Sim.player()
	var info: Dictionary = {"stage": st["stage"], "saved": Settings.quality, "applied": quality, "art": ArtDirector.tier,
		"scale3d": snappedf(get_viewport().scaling_3d_scale, 0.01), "decor_range": world_view.decor_range if world_view != null else -1.0,
		"x": snappedf(p.x, 0.1) if p != null else 0.0, "z": snappedf(p.z, 0.1) if p != null else 0.0, "xp": p.xp if p != null else -1,
		"draws": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), "prims": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"shadow": ArtDirector.shadows_on(ArtDirector.quality), "cover": str(ArtDirector.quality_settings().get("cover", ""))}
	print("GOLEM_QFLOW " + JSON.stringify(info))
	if int(st["stage"]) == 0:
		st["stage"] = 1
		st["before"] = info
		# the player's path: Settings window open, the quality button pressed (its pressed signal = a tap)
		game_ui.open("settings")
		await get_tree().process_frame
		await get_tree().process_frame
		if int(st["target"]) == ArtDirector.tier:
			print("GOLEM_QFLOW_RESULT fail target q%d is the applied quality (pick another)" % int(st["target"]))
			get_tree().quit(1)
			return
		var label: String = tr("tier." + Graphics.TIERS[int(st["target"])])
		var btn: Button = _find_button(game_ui, label)
		if btn == null:
			print("GOLEM_QFLOW_RESULT fail no '%s' button in Settings" % label)
			get_tree().quit(1)
			return
		btn.pressed.emit()
		await get_tree().create_timer(3.0).timeout
		# still here = no reload happened
		print("GOLEM_QFLOW_RESULT fail no reload after the '%s' tap (saved q%d)" % [label, Settings.quality])
		get_tree().quit(1)
		return
	var b: Dictionary = st["before"]
	var t: int = int(st["target"])
	# the applied tier and its fixed 3D scale must equal the stored tier's
	var ok: bool = int(info["saved"]) == t and int(info["applied"]) == t and int(info["art"]) == t \
		and absf(float(info["scale3d"]) - float(Graphics.resolve(t)["scale"])) < 0.01 \
		and absf(float(info["x"]) - float(b["x"])) < 1.5 and absf(float(info["z"]) - float(b["z"])) < 1.5 and int(info["xp"]) == int(b["xp"]) \
		and not FileAccess.file_exists(Save.slot_path(SettingsWindow.RELOAD_SLOT))
	print("GOLEM_QFLOW_RESULT %s target %d before q%d after saved q%d applied q%d art q%d scale %.2f -> %.2f" % ["ok" if ok else "fail", t,
		int(b["applied"]), int(info["saved"]), int(info["applied"]), int(info["art"]), float(b["scale3d"]), float(info["scale3d"])])
	if not bool(st["keep"]):  # --quality-flow-keep leaves the new quality stored (next run starts fresh at it)
		Settings.quality = int(st["orig"])
	Settings.apply()
	Engine.remove_meta("qflow")
	get_tree().quit(0 if ok else 1)


static func _find_button(n: Node, text: String) -> Button:
	if n is Button and (n as Button).text == text and (n as Button).is_visible_in_tree():
		return n as Button
	for c: Node in n.get_children():
		var b: Button = _find_button(c, text)
		if b != null:
			return b
	return null


func _process(delta: float) -> void:
	if not Sim.has_world() or menu != null or not _built:
		return
	_dlg_t = move_toward(_dlg_t, 1.0 if game_ui.current == "dialog" else 0.0, delta * 2.2)
	if game_ui.is_open():
		# Dialogue (Aşama 27): the world stays on screen, the camera eases toward the NPC (sim paused).
		if game_ui.current == "dialog":
			_follow_camera(golem_view.position)
		return
	var t0: int = Time.get_ticks_usec()
	if game_ui.scene_playing():
		# Görev 32a: no player input during a scripted scene (the golem stands; the sim keeps ticking).
		Sim.set_move_dir(0.0, 0.0)
	elif not get_tree().root.has_meta("bench_drive"):
		var w: PackedFloat64Array = StickMath.to_world(controls.stick.x, controls.stick.y)
		Sim.set_move_dir(w[0], w[1])
		_hold_repeat()
	_sync()
	var tu: int = FrameProf.now()
	_ui(delta)
	tu = FrameProf.lap("ui_hud", tu)
	_auto_save()
	FrameProf.lap("ui_autosave", tu)
	# Görev 20i: only once the loading screen is gone (a window pauses _sync: the pre-warm / AutoTier would stall)
	if _open_at_start != "" and not LoadScreen.active() and (prewarm == null or not is_instance_valid(prewarm) or not prewarm.active()):
		# Aşama 30 (debug): --open ui_edit[:element] starts the UI editor (screenshots).
		if _open_at_start.begins_with("ui_edit"):
			game_ui.edit_layout()
			var sel: PackedStringArray = _open_at_start.split(":")
			if sel.size() > 1 and game_ui.editor != null:
				game_ui.editor.select(sel[1])
		else:
			game_ui.open(_open_at_start)
		_open_at_start = ""
	if _scene_at_start != "" and not LoadScreen.active() and (prewarm == null or not is_instance_valid(prewarm) or not prewarm.active()):
		game_ui.play_scene(_scene_at_start)
		_scene_at_start = ""
	frame_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	if debug_label != null and Engine.get_frames_drawn() % 15 == 0:
		debug_label.text = tr("debug.stats") % [Engine.get_frames_per_second(), enemy_view.visible_count, world_view.chunk_count(), Sim.tick_ms]


func _inside_village(p: SimEntity) -> bool:
	var v: Dictionary = Sim.gen.world_def["village"]
	return Vector2(p.x - float(v["x"]), p.z - float(v["z"])).length() <= float(v["r"])


## Automatic save (normal play): stepping inside the village border, at most once per villageCooldownSec of play;
## map discovery from the golem position.
func _auto_save() -> void:
	var p: SimEntity = Sim.player()
	game_ui.discover(p.x, p.z)
	var inside: bool = _inside_village(p)
	var now: float = Save.play_sec()
	if plain and Save.village_auto_due(_in_village, inside, now, Save.last_village_auto, float(Data.json("saves").get("villageCooldownSec", 120))):
		Save.last_village_auto = now
		Save.write(Save.AUTO)
	_in_village = inside


func _exit_tree() -> void:
	SkeletonKit.release()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if plain and menu == null and _built and Sim.has_world() and Sim.player() != null:
			Save.write(Save.AUTO)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and not LoadScreen.active():
		if menu != null:
			if menu.gui.is_open():
				menu.gui.back()
		elif game_ui != null:
			game_ui.back()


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
	var t: int = FrameProf.now()
	golem_view.sync(p, a, adt, Sim.frame_dt)
	t = FrameProf.lap("v_golem", t)
	enemy_view.sync(Sim.world, a, Sim.frame_dt, adt)
	t = FrameProf.lap("v_enemy", t)
	fx_view.sync(Sim.world, Sim.frame_dt)
	t = FrameProf.lap("v_fx", t)
	var focus: Vector3 = golem_view.position
	var warming: bool = prewarm != null and is_instance_valid(prewarm) and prewarm.active()
	if warming:
		focus = prewarm.focus()
	# No windows during the loading screen.
	game_ui.visible = not warming
	vfx.sync(Sim.world, Sim.frame_dt, focus)
	t = FrameProf.lap("v_vfx", t)
	lights.sync(Sim.frame_dt, focus)
	t = FrameProf.lap("v_lights", t)
	numbers.sync(Sim.frame_dt)
	t = FrameProf.lap("v_numbers", t)
	_follow_camera(focus)
	var spot_ready: bool = true
	if warming:
		# Görev 20i: pre-warm spots stream like the ground stage (no multi-second build_now frame)
		spot_ready = world_view.load_step(focus.x, focus.z, not prewarm.at_last()) >= 0.999
	else:
		world_view.update_focus(focus.x, focus.z, false)
	t = FrameProf.lap("v_world", t)
	if warming and prewarm.step(spot_ready):
		for fx: String in vfx.effect_names():
			vfx.play(fx, focus.x + 2.0, focus.z + 2.0)
	t = FrameProf.lap("v_prewarm", t)
	village_view.sync(Sim.world, Sim.frame_dt, focus, p)
	t = FrameProf.lap("v_village", t)
	bubbles.sync(Sim.world, Sim.frame_dt, village_view, p, game_ui.is_open())
	t = FrameProf.lap("v_bubbles", t)
	travel_marker.sync(p, Sim.gen.terrain, Sim.frame_dt)
	var vsim: SimWorld.VillageSim = Sim.world.villages[0] if not Sim.world.villages.is_empty() else null
	if vsim != null:
		world_view.set_village_stages(VillageSys.stages_done(Sim.data.village, vsim.state, vsim.t))
		# Freed village: corruption eases 1 -> 0 over a minute once the raiders are gone (sky clears, light warms).
		var want: float = 1.0 if vsim.state == "invaded" else 0.0
		if not _corruption_manual:
			_corr_f = move_toward(_corr_f, want, Sim.frame_dt / 45.0)
			# Applied in 5 % steps (each step re-applies the theme).
			if absf(_corr_f - ArtDirector.corruption) >= 0.05 or (_corr_f == want and ArtDirector.corruption != want):
				var tc: int = FrameProf.now()
				art.set_corruption(_corr_f)
				FrameProf.lap("v_corruption", tc)
	FrameProf.lap("v_rest", t)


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
	var near_npc: Dictionary = VillageSys.nearest_interactable(w, p.x, p.z) if p.dead_ticks == 0 else {}
	_cstate.interact = tr("npc.prompt." + str(w.data.npcs_by_id[near_npc["npc"]]["role"])) if not near_npc.is_empty() else ""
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
	notice.tick(delta)
	notice.place(get_viewport().get_visible_rect().size)
	notice.set_quests(w, p)


# Report the effective RD buffer configuration after backend fallback.
class BufferInfo extends CompositorEffect:
	var reported: bool = false

	func _render_callback(_type: int, data: RenderData) -> void:
		if reported:
			return
		var buffers: RenderSceneBuffersRD = data.get_render_scene_buffers() as RenderSceneBuffersRD
		if buffers != null:
			reported = true
			print("GOLEM_BUFFER renderer=", RenderingServer.get_current_rendering_method(), " mode=", buffers.get_scaling_3d_mode(), " internal=", buffers.get_internal_size(), " output=", buffers.get_target_size())
