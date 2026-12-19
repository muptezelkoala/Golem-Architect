class_name LoadScreen
extends CanvasLayer
## Görev 20i loading screen: one opaque panel (title, stage text, progress bar) that lives under the root window, so it
## survives the scene reload of New Game / Continue / Load / a graphics change and is on screen on the FIRST frame
## after the tap (GameUi.restart opens it, waits until it was drawn, then reloads). main.gd advances it between the
## build stages (one await per stage = the screen never looks frozen), Prewarm per spot, AutoTier while it measures;
## the last owner calls finish(). Each stage's wall time is logged (GOLEM_LOAD stage=...), finish() prints one summary
## line (GOLEM_LOAD SUMMARY total_ms=... top=...) for tools/load-time.

static var current: LoadScreen = null

var _t0: int = 0
var _t_stage: int = 0
var _stage: String = ""
var _stages: Array = []
var _bar_fill: ColorRect
var _bar_bg: ColorRect
var _label: Label
var _progress: float = 0.0
var _shown_ms: int = -1
var _last_frame: int = 0
var _max_gap: int = 0


## The live loading screen, created if needed (parent: the root window; deferred while the root is busy).
static func open(tree: SceneTree) -> LoadScreen:
	if current != null and is_instance_valid(current) and not current.is_queued_for_deletion():
		return current
	current = LoadScreen.new()
	# deferred: the queue flushes before this frame is drawn, and the root may be busy (a scene's _ready)
	tree.root.add_child.call_deferred(current)
	return current


static func active() -> bool:
	return current != null and is_instance_valid(current) and not current.is_queued_for_deletion()


## Stage text + progress (0..1) from anywhere; no screen = no-op.
static func stage(key: String, progress: float) -> void:
	if active():
		current.mark(key, progress)


static func progress(p: float) -> void:
	if active():
		current.set_progress(p)


static func close() -> void:
	if active():
		current.finish()


func _init() -> void:
	layer = 120
	name = "LoadScreen"
	_t0 = Time.get_ticks_msec()
	_t_stage = _t0
	var bg: Panel = Panel.new()
	bg.add_theme_stylebox_override("panel", UiTheme.frame("panel", 1.0, 0.0))
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)
	var v: VBoxContainer = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	var t: Label = Label.new()
	t.text = tr("app.title")
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 52)
	t.add_theme_color_override("font_color", UiTheme.ACCENT)
	v.add_child(t)
	var rule: ColorRect = ColorRect.new()
	rule.color = Color(UiTheme.COPPER, 0.7)
	rule.custom_minimum_size = Vector2(420, 2)
	v.add_child(rule)
	_label = Label.new()
	_label.text = tr("ui.loading")
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 30)
	_label.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	v.add_child(_label)
	_bar_bg = ColorRect.new()
	_bar_bg.color = Color(0.0, 0.0, 0.0, 0.45)
	_bar_bg.custom_minimum_size = Vector2(420, 10)
	v.add_child(_bar_bg)
	_bar_fill = ColorRect.new()
	_bar_fill.color = Color(UiTheme.ACCENT, 0.85)
	_bar_fill.size = Vector2(0, 10)
	_bar_bg.add_child(_bar_fill)
	var c: CenterContainer = CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(v)
	add_child(c)


func _ready() -> void:
	await RenderingServer.frame_post_draw
	_shown_ms = elapsed_ms()
	print("GOLEM_LOAD shown_ms=%d" % _shown_ms)


## Görev 20i: longest gap between two frames while the screen is up (a frozen screen = a long gap).
func _process(_dt: float) -> void:
	var now: int = Time.get_ticks_msec()
	if _last_frame > 0:
		_max_gap = maxi(_max_gap, now - _last_frame)
	_last_frame = now


## Seconds since the screen opened (the tap).
func elapsed_ms() -> int:
	return Time.get_ticks_msec() - _t0


func mark(key: String, p: float) -> void:
	_end_stage()
	_stage = key
	_label.text = tr(key)
	set_progress(p)


func set_progress(p: float) -> void:
	_progress = maxf(_progress, clampf(p, 0.0, 1.0))
	if _bar_fill != null:
		_bar_fill.size = Vector2(420.0 * _progress, 10.0)


func _end_stage() -> void:
	var now: int = Time.get_ticks_msec()
	if _stage != "":
		_stages.append([_stage, now - _t_stage])
		print("GOLEM_LOAD stage=%s ms=%d" % [_stage, now - _t_stage])
	_t_stage = now


## The last owner (Prewarm / AutoTier / main.gd) closes it: summary line, then gone.
func finish() -> void:
	_end_stage()
	_stage = ""
	var top: Array = _stages.duplicate()
	top.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]))
	var parts: PackedStringArray = []
	for i: int in mini(4, top.size()):
		parts.append("%s:%d" % [top[i][0], top[i][1]])
	print("GOLEM_LOAD SUMMARY total_ms=%d shown_ms=%d max_frame_ms=%d tier=%s top=%s" % [elapsed_ms(), _shown_ms, _max_gap,
		Graphics.TIERS[Graphics.clamp_tier(ArtDirector.tier)], ",".join(parts)])
	if current == self:
		current = null
	queue_free()


## A new build on the same screen (a rebuild after AutoTier): the bar starts again, the total time keeps counting.
func reset_bar() -> void:
	_progress = 0.0
	set_progress(0.0)
