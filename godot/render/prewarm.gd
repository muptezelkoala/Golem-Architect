class_name Prewarm
extends CanvasLayer
## Loading screen + shader / pipeline pre-warm (Aşama 23.8; walkthrough root cause: the first frames and the first
## view of the village stalled 120–150 ms on pipeline compilation). Behind an opaque "building the world" panel the
## camera visits the key spots (start, ruined village, the three camps, the west forest road) for FRAMES frames each
## with their chunks built at once, fire lights and one burst of every effect, so every material / light / particle
## variant is drawn once before the player gets control. main.gd reads focus() while active; the sim does not run
## (Sim.paused) until done. Bench / walkthrough timing starts after it (done_ms).

const FRAMES: int = 3

var spots: Array[Vector3] = []
var done_ms: int = -1
var _i: int = 0
var _f: int = 0
var _was_paused: bool = false


func _init(p_spots: Array[Vector3]) -> void:
	spots = p_spots
	layer = 100
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#0b0c0e")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var l: Label = Label.new()
	l.text = tr("ui.loading")
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 34)
	l.add_theme_color_override("font_color", Color("#a9adb3"))
	add_child(l)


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
	if _f >= FRAMES:
		_f = 0
		_i += 1
		if _i >= spots.size():
			done_ms = Time.get_ticks_msec()
			Sim.paused = _was_paused
			print("GOLEM prewarm done: %d spots, %d ms since start" % [spots.size(), done_ms])
			queue_free()
	return first
