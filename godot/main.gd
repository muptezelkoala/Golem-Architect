extends Node3D
## Main scene: builds the world (Sim), the views and the touch controls; per frame sends the stick to the sim
## and syncs the views (read only). Command line: --bench (in-game bench), --enemy-bench (debug builds only).

var world_view: WorldView
var golem_view: GolemView
var enemy_view: EnemyView
var camera: IsoCamera
var controls: TouchControls
var debug_label: Label
var quality: int = 1
var bench_args: PackedStringArray = PackedStringArray()
## Wall time of main._process (input + view sync), ms.
var frame_ms: float = 0.0


func _ready() -> void:
	var args: PackedStringArray = launch_args()
	if "--enemy-bench" in args and OS.is_debug_build():
		get_tree().change_scene_to_file.call_deferred("res://debug/enemy_bench.tscn")
		return
	var bench: bool = "--bench" in args
	bench_args = args
	Sim.start_new(1, not bench)
	world_view = WorldView.new()
	add_child(world_view)
	world_view.setup(Sim.gen, Data.json("themes")[Sim.gen.world_def["theme"]], quality)
	golem_view = GolemView.new()
	add_child(golem_view)
	enemy_view = EnemyView.new()
	add_child(enemy_view)
	camera = IsoCamera.new()
	add_child(camera)
	camera.current = true
	var ui: CanvasLayer = CanvasLayer.new()
	add_child(ui)
	controls = TouchControls.new()
	ui.add_child(controls)
	controls.dodge_pressed.connect(Sim.dodge)
	if OS.is_debug_build():
		debug_label = Label.new()
		debug_label.position = Vector2(16, 12)
		debug_label.add_theme_color_override("font_color", Color("#4a5560"))
		ui.add_child(debug_label)
	var p: SimEntity = Sim.player()
	world_view.update_focus(p.x, p.z, true)
	_sync()
	if "--smoke" in args and OS.is_debug_build():
		var sp: Node = (load("res://debug/smoke_probe.gd") as GDScript).new()
		sp.set("main", self)
		add_child(sp)
	if bench:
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


func _process(_delta: float) -> void:
	if not Sim.has_world():
		return
	var t0: int = Time.get_ticks_usec()
	if not get_tree().root.has_meta("bench_drive"):
		var w: PackedFloat64Array = StickMath.to_world(controls.stick.x, controls.stick.y)
		Sim.set_move_dir(w[0], w[1])
	_sync()
	frame_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	if debug_label != null and Engine.get_frames_drawn() % 15 == 0:
		debug_label.text = tr("debug.stats") % [Engine.get_frames_per_second(), enemy_view.visible_count, world_view.chunk_count(), Sim.tick_ms]


func _sync() -> void:
	var p: SimEntity = Sim.player()
	var a: float = Sim.alpha()
	golem_view.sync(p, a, Sim.frame_dt)
	enemy_view.sync(Sim.world, a)
	camera.follow(golem_view.position + Vector3(0, 0.6, 0))
	world_view.update_focus(golem_view.position.x, golem_view.position.z)
