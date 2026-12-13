class_name Prewarm
extends CanvasLayer
## Loading screen + shader / pipeline pre-warm (Aşama 23.8; walkthrough root cause: the first frames and the first
## view of the village stalled 120–150 ms on pipeline compilation). Behind an opaque "building the world" panel the
## camera visits the key spots (start, ruined village, the three camps, the west forest road) for FRAMES frames each
## with their chunks built at once, fire lights and one burst of every effect, so every material / light / particle
## variant is drawn once before the player gets control. main.gd reads focus() while active; the sim does not run
## (Sim.paused) until done. Bench / walkthrough timing starts after it (done_ms).

const FRAMES: int = 3
const HOLD_LAST: int = 20

var spots: Array[Vector3] = []
var done_ms: int = -1
var _i: int = 0
var _f: int = 0
var _was_paused: bool = false


func _init(p_spots: Array[Vector3]) -> void:
	spots = p_spots
	layer = 100
	# Aşama 27 skin: the stone / iron window frame full screen, the title and a copper rule above the loading line.
	var bg: Panel = Panel.new()
	bg.add_theme_stylebox_override("panel", UiTheme.frame("panel", 1.0, 0.0))
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v: VBoxContainer = VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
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
	var l: Label = Label.new()
	l.text = tr("ui.loading")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	v.add_child(l)
	var c: CenterContainer = CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(v)
	add_child(c)


func _ready() -> void:
	_was_paused = Sim.paused
	Sim.paused = true


func active() -> bool:
	return done_ms < 0


## Camera / chunk / light focus this frame (null = the golem).
func focus() -> Vector3:
	return spots[mini(_i, spots.size() - 1)]


## Called once per frame by main.gd after the views synced; true on the first frame at a new spot.
func step() -> bool:
	if not active():
		return false
	var first: bool = _f == 0
	_f += 1
	# Aşama 31.1: the last spot (the start) is held HOLD_LAST frames: late pipelines (mist, new particle kinds, the
	# full light set) compile behind the panel, not in the first second of play.
	if _f >= (HOLD_LAST if _i == spots.size() - 1 else FRAMES):
		_f = 0
		_i += 1
		if _i >= spots.size():
			done_ms = Time.get_ticks_msec()
			Sim.paused = _was_paused
			print("GOLEM prewarm done: %d spots, %d ms since start" % [spots.size(), done_ms])
			queue_free()
	return first
