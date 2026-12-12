class_name TouchControls
extends Control
## Touch-only controls (rule 5): fixed virtual joystick (bottom left); bottom right: attack (big), dodge beside
## it, the four skills in an arc above, a Gather button when a node is in reach. Multi-touch: every finger owns
## one control (by index), so joystick + attack + skill work at once. Sizes follow the screen height.
## Reads only a ControlsState snapshot (main.gd fills it from the sim); sends signals, never sim commands.

signal dodge_pressed
signal attack_pressed
signal skill_pressed(slot: int)
signal gather_pressed
## Aşama 25: the gather button doubles as the NPC button (Talk / Craft / Trade / Train) while one is in reach.
signal interact_pressed

const DEAD: float = 0.12
const FULL: float = 0.85
const B_ATTACK: int = 0
const B_DODGE: int = 1
const B_GATHER: int = 2
const B_SKILL0: int = 10


## What the buttons show (filled by main.gd each frame from the sim; no sim access here).
class ControlsState:
	extends RefCounted
	var level: int = 1
	var skill_icons: PackedStringArray = PackedStringArray()
	var skill_unlock: PackedInt32Array = PackedInt32Array()
	## 0..1 cooldown left per skill.
	var skill_cd: PackedFloat32Array = PackedFloat32Array()
	var attack_cd: float = 0.0
	var dodge_cd: float = 0.0
	var gather: bool = false
	var interact: String = ""


var stick: Vector2 = Vector2.ZERO
## Attack held (kept for older callers; see held_actions).
var attack_held: bool = false
## Hold to use (Aşama 23.8): button -> time it was pressed (s). A tap fires once (the press signal); main.gd
## repeats a button held longer than HOLD_DELAY each time its cooldown ends (one command per sim tick).
const HOLD_DELAY: float = 0.3
var _since: Dictionary = {}
var state: ControlsState = ControlsState.new()
## Event counters (device smoke test).
var touch_events: int = 0
var drag_events: int = 0
var _finger: int = -1
## finger index -> button id
var _held: Dictionary = {}
var _base: Vector2 = Vector2.ZERO
var _radius: float = 110.0
var _knob: Vector2 = Vector2.ZERO
## button id -> [center: Vector2, radius: float]
var _buttons: Dictionary = {}
## Screen rects the controls leave alone (Aşama 24: bottom tab bar, pause button; set by GameUi).
var blocked: Array[Rect2] = []
var _font: Font
## UI size (Settings "UI scale" 80–120 %, Aşama 26: the HUD follows it too); < 0 = read Settings.ui_scale.
var ui_scale: float = -1.0


func _ready() -> void:
	# Parent is a CanvasLayer (not a Control): anchors do not resolve there and size stays 0 (Aşama 22.1 bug).
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	get_viewport().size_changed.connect(_fit)
	Settings.changed.connect(_fit)
	_fit()


func _fit() -> void:
	var r: Rect2 = get_viewport().get_visible_rect()
	position = r.position
	size = r.size
	_layout()


func _layout() -> void:
	var s: Vector2 = size
	var sc: float = ui_scale if ui_scale > 0.0 else UiTheme.scale_of_view(s)
	var margin: float = s.y * 0.04
	# Aşama 26: joystick clearly bigger (0.11 -> 0.14 of the height), right-hand buttons a little (0.085 -> 0.093).
	# Aşama 28: proportional to the height on every screen (no px floor), times the effective UI size.
	_radius = minf(s.y * 0.14, 210.0) * sc
	_base = Vector2(margin + _radius, s.y - margin - _radius)
	var big: float = minf(s.y * 0.093, 132.0) * sc
	var small: float = big * 0.58
	var attack: Vector2 = Vector2(s.x - margin - big * 1.15, s.y - margin - big * 1.15)
	_buttons[B_ATTACK] = [attack, big]
	# Skills on an arc around the attack button (left -> top), spaced so no two circles overlap.
	var arc_r: float = big + small * 2.0
	for i: int in 4:
		var a: float = deg_to_rad(188.0 + 32.0 * float(i))
		_buttons[B_SKILL0 + i] = [attack + Vector2(cos(a), sin(a)) * arc_r, small]
	_buttons[B_DODGE] = [attack + Vector2(-big * 3.3, big * 0.45), small]
	_buttons[B_GATHER] = [attack + Vector2(0.0, -arc_r - small * 1.8), small]
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		touch_events += 1
		var t: InputEventScreenTouch = event
		var p: Vector2 = _local(t.position)
		if t.pressed and _in_blocked(p):
			return
		if t.pressed:
			var b: int = _button_at(p)
			if b >= 0 and not _held.values().has(b):
				_held[t.index] = b
				_since[b] = Time.get_ticks_msec() * 0.001
				_press(b)
			elif b < 0 and _finger < 0 and p.x < size.x * 0.5 and p.y > size.y * 0.35:
				_finger = t.index
				_drag(p)
		else:
			if t.index == _finger:
				_finger = -1
				stick = Vector2.ZERO
				_knob = Vector2.ZERO
			if _held.has(t.index):
				if int(_held[t.index]) == B_ATTACK:
					attack_held = false
				_since.erase(_held[t.index])
				_held.erase(t.index)
			queue_redraw()
	elif event is InputEventScreenDrag:
		drag_events += 1
		var d: InputEventScreenDrag = event
		if d.index == _finger:
			_drag(_local(d.position))


func _in_blocked(p: Vector2) -> bool:
	for r: Rect2 in blocked:
		if r.has_point(p):
			return true
	return false


## Let go of everything (a window opened: no stuck stick or held button).
func release_all() -> void:
	_finger = -1
	stick = Vector2.ZERO
	_knob = Vector2.ZERO
	_held.clear()
	_since.clear()
	attack_held = false
	queue_redraw()


## Buttons held longer than HOLD_DELAY (auto-repeat): action ids "attack", "dodge", "skill0".."skill3" (not Gather).
func held_actions() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var now: float = Time.get_ticks_msec() * 0.001
	for b: int in _since:
		if now - float(_since[b]) < HOLD_DELAY or b == B_GATHER:
			continue
		out.append("attack" if b == B_ATTACK else ("dodge" if b == B_DODGE else "skill%d" % (b - B_SKILL0)))
	return out


## Test / bench hook: hold or release a button as if a finger were on it.
func hold_button(b: int, on: bool, since: float = -100.0) -> void:
	if on:
		_since[b] = since
	else:
		_since.erase(b)


func _press(b: int) -> void:
	match b:
		B_ATTACK:
			attack_held = true
			attack_pressed.emit()
		B_DODGE:
			dodge_pressed.emit()
		B_GATHER:
			if state.interact != "":
				interact_pressed.emit()
			else:
				gather_pressed.emit()
		_:
			skill_pressed.emit(b - B_SKILL0)
	queue_redraw()


func _button_at(p: Vector2) -> int:
	var best: int = -1
	var bd: float = INF
	for b: int in _buttons:
		if b == B_GATHER and not state.gather and state.interact == "":
			continue
		var c: Vector2 = _buttons[b][0]
		var r: float = _buttons[b][1]
		var d: float = p.distance_to(c)
		if d <= r * 1.15 and d < bd:
			bd = d
			best = b
	return best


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


## New button state from the sim (main.gd); redraws only when something visible changed.
func set_state(s: ControlsState) -> void:
	state = s
	queue_redraw()


## Aşama 27 skin (assets/gen/ui, tools/art/make_ui.gd): iron joystick ring with copper notches and a stone knob;
## buttons are stone rings with a translucent face and a chiselled rune (bone white; copper for skills), locked
## skills show their unlock level, the cooldown is a dark sweep with a copper edge.
func _draw() -> void:
	var jb: Texture2D = UiTheme.tex("joy_base")
	var jk: Texture2D = UiTheme.tex("joy_knob")
	if jb != null and jk != null:
		draw_texture_rect(jb, Rect2(_base - Vector2(_radius, _radius), Vector2(_radius, _radius) * 2.0), false)
		var kr: float = _radius * 0.42
		draw_texture_rect(jk, Rect2(_base + _knob - Vector2(kr, kr), Vector2(kr, kr) * 2.0), false)
	else:
		draw_circle(_base, _radius, Color(1, 1, 1, 0.3))
		draw_circle(_base + _knob, _radius * 0.42, Color(1, 1, 1, 0.8))
	_button(B_ATTACK, "", state.attack_cd, false, "attack")
	_button(B_DODGE, "", state.dodge_cd, false, "dodge")
	for i: int in 4:
		var locked: bool = i < state.skill_unlock.size() and state.level < state.skill_unlock[i]
		var label: String = tr("ui.level_short") % state.skill_unlock[i] if locked else ""
		_button(B_SKILL0 + i, label, state.skill_cd[i] if i < state.skill_cd.size() else 0.0, locked, "s%d" % i)
	if state.interact != "":
		_button(B_GATHER, state.interact, 0.0, false, "talk")
	elif state.gather:
		_button(B_GATHER, tr("ui.gather"), 0.0, false, "gather")


func _button(b: int, label: String, cd: float, locked: bool, rune: String = "") -> void:
	var c: Vector2 = _buttons[b][0]
	var r: float = _buttons[b][1]
	var pressed: bool = _held.values().has(b)
	var rect: Rect2 = Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
	var ring: Texture2D = UiTheme.tex("ring_lock" if locked else "ring")
	if ring != null:
		draw_texture_rect(ring, rect, false, Color(0.75, 0.75, 0.75) if pressed else Color.WHITE)
	else:
		draw_circle(c, r, Color(0.1, 0.1, 0.11, 0.6))
	if pressed:
		draw_circle(c, r * 0.8, Color(0.85, 0.55, 0.3, 0.16))
	var icon: Texture2D = UiTheme.tex("rune_" + rune) if rune != "" and not locked else null
	var skill: bool = b >= B_SKILL0
	var tint: Color = UiTheme.ACCENT if skill else UiTheme.TEXT
	if icon != null:
		var ir: float = r * (0.5 if label == "" else 0.36)
		var ic: Vector2 = c - Vector2(0, r * 0.12 if label != "" else 0.0)
		draw_texture_rect(icon, Rect2(ic - Vector2(ir, ir), Vector2(ir, ir) * 2.0), false, Color(tint, 0.95 if cd <= 0.0 else 0.45))
	if cd > 0.0 and not locked:
		# Cooldown: dark sweep over the part still cooling (clockwise from the top), copper edge.
		var pts: PackedVector2Array = PackedVector2Array([c])
		var steps: int = 32
		for k2: int in steps + 1:
			var a: float = -PI * 0.5 + TAU * cd * float(k2) / float(steps)
			pts.append(c + Vector2(cos(a), sin(a)) * r * 0.8)
		if pts.size() >= 3:
			draw_colored_polygon(pts, Color(0, 0, 0, 0.5))
		draw_arc(c, r * 0.86, -PI * 0.5, -PI * 0.5 + TAU * cd, 40, Color(UiTheme.ACCENT, 0.9), maxf(2.0, r * 0.07), true)
	if label != "":
		var fs: int = int(r * (0.3 if icon != null else 0.4))
		var w: float = _font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		var y: float = r * 0.5 if icon != null else fs * 0.35
		draw_string_outline(_font, c + Vector2(-w * 0.5, y), label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs, 3, Color(0, 0, 0, 0.7))
		draw_string(_font, c + Vector2(-w * 0.5, y), label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs, UiTheme.TEXT if not locked else UiTheme.TEXT_DIM)


func joystick_rect() -> Rect2:
	return Rect2(_base - Vector2(_radius, _radius), Vector2(_radius, _radius) * 2.0)


func button_rect(b: int) -> Rect2:
	var c: Vector2 = _buttons[b][0]
	var r: float = _buttons[b][1]
	return Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)


func dodge_rect() -> Rect2:
	return button_rect(B_DODGE)


func attack_rect() -> Rect2:
	return button_rect(B_ATTACK)


func skill_rect(i: int) -> Rect2:
	return button_rect(B_SKILL0 + i)
