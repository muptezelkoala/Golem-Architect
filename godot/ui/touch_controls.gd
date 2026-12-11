class_name TouchControls
extends Control
## Touch-only controls: fixed virtual joystick (bottom left) + dodge button (bottom right).
## Multi-touch by finger index; mouse is not used (rule 5). Sizes follow the screen height (≥ 48 dp targets).

signal dodge_pressed

const DEAD: float = 0.12
const FULL: float = 0.85

var stick: Vector2 = Vector2.ZERO
var _finger: int = -1
var _dodge_finger: int = -1
var _base: Vector2 = Vector2.ZERO
var _radius: float = 110.0
var _knob: Vector2 = Vector2.ZERO
var _dodge_center: Vector2 = Vector2.ZERO
var _dodge_r: float = 70.0
var _dodge_label: Label
## Event counters (device smoke test).
var touch_events: int = 0
var drag_events: int = 0


func _ready() -> void:
	# Parent is a CanvasLayer (not a Control): anchors do not resolve there and size stays 0 (Stage 22 bug:
	# controls drawn off screen, touches never claimed). Size from the viewport rect instead.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dodge_label = Label.new()
	_dodge_label.text = tr("ui.dodge")
	_dodge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dodge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dodge_label.add_theme_color_override("font_color", Color("#4a5560"))
	add_child(_dodge_label)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var r: Rect2 = get_viewport().get_visible_rect()
	position = r.position
	size = r.size
	_layout()


func _layout() -> void:
	var s: Vector2 = size
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var margin: float = maxf(24.0, s.y * 0.04)
	_radius = clampf(s.y * 0.11, 80.0, 160.0)
	_base = Vector2(margin + _radius + float(safe.position.x) * 0.0, s.y - margin - _radius)
	_dodge_r = clampf(s.y * 0.065, 48.0, 96.0)
	_dodge_center = Vector2(s.x - margin - _dodge_r * 1.4, s.y - margin - _dodge_r * 1.4)
	_dodge_label.position = _dodge_center - Vector2(_dodge_r, _dodge_r)
	_dodge_label.size = Vector2(_dodge_r * 2.0, _dodge_r * 2.0)
	_dodge_label.add_theme_font_size_override("font_size", int(_dodge_r * 0.38))
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		touch_events += 1
		var t: InputEventScreenTouch = event
		var p: Vector2 = _local(t.position)
		if t.pressed:
			if p.distance_to(_dodge_center) <= _dodge_r * 1.25 and _dodge_finger < 0:
				_dodge_finger = t.index
				dodge_pressed.emit()
				queue_redraw()
			elif _finger < 0 and p.x < size.x * 0.5 and p.y > size.y * 0.35:
				_finger = t.index
				_drag(p)
		else:
			if t.index == _finger:
				_finger = -1
				stick = Vector2.ZERO
				_knob = Vector2.ZERO
				queue_redraw()
			if t.index == _dodge_finger:
				_dodge_finger = -1
				queue_redraw()
	elif event is InputEventScreenDrag:
		drag_events += 1
		var d: InputEventScreenDrag = event
		if d.index == _finger:
			_drag(_local(d.position))


func _local(screen_pos: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen_pos


func _drag(p: Vector2) -> void:
	var v: Vector2 = p - _base
	var reach: float = minf(v.length(), _radius)
	_knob = v.normalized() * reach if v.length() > 0.0 else Vector2.ZERO
	var m: float = reach / _radius
	var k: float = 0.0 if m < DEAD else minf(1.0, (m - DEAD) / (FULL - DEAD))
	stick = Vector2(v.normalized().x, -v.normalized().y) * k if v.length() > 0.0 else Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	# Light fill + dark outline: readable on the pale pastel ground.
	var line: Color = Color(0.18, 0.24, 0.3, 0.55)
	draw_circle(_base, _radius, Color(1, 1, 1, 0.3))
	draw_arc(_base, _radius, 0.0, TAU, 48, line, 4.0, true)
	draw_circle(_base + _knob, _radius * 0.42, Color(1, 1, 1, 0.8))
	draw_arc(_base + _knob, _radius * 0.42, 0.0, TAU, 32, line, 3.0, true)
	var pressed: bool = _dodge_finger >= 0
	draw_circle(_dodge_center, _dodge_r, Color(1, 1, 1, 0.85 if pressed else 0.6))
	draw_arc(_dodge_center, _dodge_r, 0.0, TAU, 40, line, 4.0, true)

func joystick_rect() -> Rect2:
	return Rect2(_base - Vector2(_radius, _radius), Vector2(_radius, _radius) * 2.0)


func dodge_rect() -> Rect2:
	return Rect2(_dodge_center - Vector2(_dodge_r, _dodge_r), Vector2(_dodge_r, _dodge_r) * 2.0)
