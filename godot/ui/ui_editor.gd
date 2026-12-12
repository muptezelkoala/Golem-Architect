class_name UiEditor
extends Control
## Aşama 30 UI editor (Settings -> Edit layout): the game stays paused with the HUD and controls visible; every
## UiLayout element (joystick, attack, skills, dodge, interact, tab bar, HP / XP, quest tracker, pause) is outlined
## and can be dragged (snapped to the table grid, kept on the screen, never over another element: an invalid move
## is refused). Tapping selects an element; its size (element scale, multiplied with the global UI size) changes with
## the slider or - / +. Reset to default clears this view size's layout; Done stores it (Settings, ui_layout.json,
## per device and view size) and returns to the game.

signal finished

var view: Vector2 = Vector2.ZERO
var work: Dictionary = {}
var items: Dictionary = {}
var selected: String = ""
var _finger: int = -1
var _drag_off: Vector2 = Vector2.ZERO
var _bar: PanelContainer
var _name: Label
var _slider: HSlider
var _pct: Label
var _font: Font
var _syncing: bool = false
var k: float = 1.0
var touch: float = 48.0


func _init(p_view: Vector2, p_k: float, p_touch: float) -> void:
	view = p_view
	k = p_k
	touch = p_touch


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	position = Vector2.ZERO
	size = view
	work = Settings.layout_for(view).duplicate(true)
	_rebuild()
	_build_bar()


func _rebuild() -> void:
	items = UiLayout.build(view, UiTheme.scale_of_view(view), UiLayout.top_inset(view), work)
	queue_redraw()


func _build_bar() -> void:
	_bar = PanelContainer.new()
	_bar.name = "EditBar"
	_bar.add_theme_stylebox_override("panel", UiTheme.frame("panel_glass", k, 12.0))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", int(8.0 * k))
	_bar.add_child(v)
	var hint: Label = UiTheme.label(tr("ui_edit.hint"), UiTheme.LABEL, k, UiTheme.TEXT_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", int(10.0 * k))
	v.add_child(h)
	_name = UiTheme.label(tr("ui_edit.none"), UiTheme.BODY, k)
	_name.custom_minimum_size = Vector2(200.0 * k, 0)
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(_name)
	h.add_child(UiKit.button("−", k, touch, func() -> void: _step(-1), touch))
	_slider = HSlider.new()
	var es: Array = UiLayout.cfg().get("elementScale", [0.6, 1.5])
	_slider.min_value = float(es[0])
	_slider.max_value = float(es[1])
	_slider.step = 0.05
	_slider.value = 1.0
	_slider.custom_minimum_size = Vector2(260.0 * k, touch)
	_slider.value_changed.connect(func(x: float) -> void:
		if not _syncing:
			set_el_scale(x))
	h.add_child(_slider)
	h.add_child(UiKit.button("+", k, touch, func() -> void: _step(1), touch))
	_pct = UiTheme.label("", UiTheme.BODY, k)
	_pct.custom_minimum_size = Vector2(70.0 * k, 0)
	_pct.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(_pct)
	var rb: Button = UiKit.button(tr("ui_edit.reset"), k, touch, reset, 200.0 * k)
	rb.name = "Reset"
	h.add_child(rb)
	var db: Button = UiKit.button(tr("ui_edit.done"), k, touch, done, 150.0 * k)
	db.name = "Done"
	h.add_child(db)
	add_child(_bar)
	_sync_bar()
	_place_bar.call_deferred()


## Toolbar in the middle of the screen (game elements sit on the edges).
func _place_bar() -> void:
	if _bar == null:
		return
	_bar.reset_size()
	var bs: Vector2 = _bar.get_combined_minimum_size()
	_bar.size = bs
	_bar.position = Vector2((view.x - bs.x) * 0.5, view.y * 0.36 - bs.y * 0.5)


func _sync_bar() -> void:
	if _bar == null:
		return
	_syncing = true
	var on: bool = selected != ""
	_name.text = tr("ui_el." + selected) if on else tr("ui_edit.none")
	_slider.editable = on
	var es: float = float((work.get(selected, {}) as Dictionary).get("s", 1.0)) if on else 1.0
	_slider.value = es
	_pct.text = tr("ui_edit.pct") % roundi(es * 100.0) if on else String()
	_syncing = false


func _step(d: int) -> void:
	if selected == "":
		return
	set_el_scale(float((work.get(selected, {}) as Dictionary).get("s", 1.0)) + 0.05 * float(d))


## Element under a point (smallest bounding rect wins), "" = none.
func pick(p: Vector2) -> String:
	var best: String = ""
	var area: float = INF
	for id: String in UiLayout.IDS:
		var it: UiLayout.Item = items[id]
		if it.rect.grow(6.0).has_point(p) and it.rect.get_area() < area:
			area = it.rect.get_area()
			best = id
	return best


## Valid layout: the element is on the screen (UiLayout clamps) and overlaps no other element.
func valid(cand: Dictionary, id: String) -> bool:
	var a: UiLayout.Item = cand[id]
	if not Rect2(Vector2.ZERO, view).grow(0.5).encloses(a.rect):
		return false
	for o: String in UiLayout.IDS:
		if o != id and UiLayout.overlaps(a, cand[o]):
			return false
	return true


func _try(id: String, entry: Dictionary) -> bool:
	var w2: Dictionary = work.duplicate(true)
	w2[id] = entry
	var cand: Dictionary = UiLayout.build(view, UiTheme.scale_of_view(view), UiLayout.top_inset(view), w2)
	if not valid(cand, id):
		return false
	# Store the clamped centre so the saved layout is what is drawn.
	var c: Vector2 = (cand[id] as UiLayout.Item).center()
	entry["c"] = [c.x / view.x, c.y / view.y]
	w2[id] = entry
	work = w2
	items = cand
	Settings.set_layout(view, work, false)
	queue_redraw()
	return true


## Move the selected element so its centre is at c (snapped to the grid); false = refused (off screen / overlap).
func move_to(id: String, c: Vector2) -> bool:
	var g: float = UiLayout._f("grid", 1.0) * UiLayout.base_u(view)
	var sc: Vector2 = (c / g).round() * g
	var e: Dictionary = (work.get(id, {}) as Dictionary).duplicate()
	e["c"] = [sc.x / view.x, sc.y / view.y]
	return _try(id, e)


## Element scale of the selected element; false = refused.
func set_el_scale(es: float) -> bool:
	if selected == "":
		return false
	var rng: Array = UiLayout.cfg().get("elementScale", [0.6, 1.5])
	var e: Dictionary = (work.get(selected, {}) as Dictionary).duplicate()
	if not e.has("c"):
		var c: Vector2 = (items[selected] as UiLayout.Item).center()
		e["c"] = [c.x / view.x, c.y / view.y]
	e["s"] = snappedf(clampf(es, float(rng[0]), float(rng[1])), 0.05)
	var ok: bool = _try(selected, e)
	_sync_bar()
	return ok


func select(id: String) -> void:
	selected = id
	_sync_bar()
	queue_redraw()


func reset() -> void:
	work = {}
	Settings.set_layout(view, work, true)
	_rebuild()
	_sync_bar()


func done() -> void:
	Settings.set_layout(view, work, true)
	finished.emit()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * t.position
		if t.pressed:
			if _finger >= 0 or (_bar != null and _bar.get_global_rect().has_point(p)):
				return
			var id: String = pick(p)
			get_viewport().set_input_as_handled()
			if id == "":
				return
			_finger = t.index
			select(id)
			_drag_off = p - (items[id] as UiLayout.Item).center()
		elif t.index == _finger:
			_finger = -1
			get_viewport().set_input_as_handled()
			if _bar != null:
				_bar.visible = true
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		if d.index != _finger or selected == "":
			return
		get_viewport().set_input_as_handled()
		var p2: Vector2 = get_global_transform_with_canvas().affine_inverse() * d.position
		if _bar != null:
			_bar.visible = false
		move_to(selected, p2 - _drag_off)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, view), Color(0, 0, 0, 0.18))
	var fs: int = UiTheme.font(UiTheme.LABEL, k)
	for id: String in UiLayout.IDS:
		var it: UiLayout.Item = items[id]
		var sel: bool = id == selected
		var col: Color = UiTheme.ACCENT if sel else Color(0.9, 0.88, 0.82, 0.55)
		draw_rect(it.rect, Color(col, 0.12 if sel else 0.05))
		draw_rect(it.rect, col, false, maxf(2.0, 2.5 * k) if sel else maxf(1.0, 1.5 * k))
		for c3: Vector3 in it.circles:
			draw_arc(Vector2(c3.x, c3.y), c3.z, 0.0, TAU, 40, Color(col, 0.7), maxf(1.0, 1.5 * k), true)
		var t: String = tr("ui_el." + id)
		var tw: float = _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tp: Vector2 = Vector2(it.rect.get_center().x - tw * 0.5, it.rect.position.y - fs * 0.4)
		if tp.y < fs:
			tp.y = it.rect.end.y + fs * 1.1
		draw_string_outline(_font, tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.8))
		draw_string(_font, tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
