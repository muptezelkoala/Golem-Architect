class_name GameUi
extends Control
## Windows (Aşama 24, TS-approved UI): bottom tab bar between the joystick and the skill buttons (Map, Bag, Quests,
## Codex, Skills; icon + small label), pause button top right. A window is full screen and opaque, with the same
## tab strip at its top; while one is open the sim is paused, the HUD / controls are hidden and the 3D world is not
## drawn. Menu mode (main menu): no bar, no sim; only Settings / Load windows.
## Window ids: map, bag, quests, codex, skills (tabs), pause, settings, saves_save, saves_load.

signal window_changed(id: String)

var menu_mode: bool = false
var controls: TouchControls
## HUD nodes hidden while a window is open.
var hide_nodes: Array[CanvasItem] = []
## 3D nodes hidden while a window is open (hiding their Node3D parent also hid the UI layer, and the root
## viewport's disable_3d blanked the whole screen on the Mobile renderer).
var world_nodes: Array[Node3D] = []
var current: String = ""
## NPC window context (Aşama 25): the NPC, the dialogue node, the selected row, the trade mode / amount.
var npc_id: String = ""
## World x / z of the NPC talked to (dialogue camera; INF = unknown).
var npc_at: Vector2 = Vector2.INF
var dlg_node: String = ""
var sel: String = ""
var trade_buy: bool = true
var trade_qty: int = 1
var _last_kill: String = ""
var k: float = 1.0
var touch: float = 48.0
var tabs: Array = []
var _frame: Control
var _window: Control
var _bar: Array[Rect2] = []
var _pause_rect: Rect2
var _icons: Array[Texture2D] = []
var _font: Font
var _fps_t: float = 0.0
var _fps_text: String = ""
var _ui_cfg: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	_ui_cfg = Data.json("port/ui")
	tabs = _ui_cfg.get("tabs", [])
	for t: Array in tabs:
		_icons.append(UiTheme.icon(str(t[1])))
	get_viewport().size_changed.connect(_fit)
	Settings.changed.connect(_on_settings)
	_fit()


## Tests: > 0 lays the UI out for this viewport size instead of the real one (test_ui_layout screens).
var view_override: Vector2 = Vector2.ZERO


func _fit() -> void:
	var r: Rect2 = get_viewport().get_visible_rect()
	if view_override.x > 0.0:
		r = Rect2(Vector2.ZERO, view_override)
	position = r.position
	size = r.size
	var sc: float = UiTheme.scale_of_view(r.size)
	k = UiTheme.k_for(r.size.y, sc)
	touch = UiTheme.touch_for(r.size, sc)
	theme = UiTheme.make_theme(k)
	if controls != null and not menu_mode:
		controls._layout()
		_bar = bar_rects(size, controls.joystick_rect(), _buttons_left(controls), k, touch, tabs.size())
		_pause_rect = pause_rect(size, k, touch)
		var bl: Array[Rect2] = []
		for br: Rect2 in _bar:
			bl.append(br)
		bl.append(_pause_rect)
		controls.blocked = bl
	queue_redraw()


func _on_settings() -> void:
	_fit()
	if current != "":
		_build()


## Left edge of the right-hand buttons (dodge, skills, attack) with their tap margin.
static func _buttons_left(c: TouchControls) -> float:
	var x: float = INF
	for b: int in [TouchControls.B_DODGE, TouchControls.B_ATTACK, TouchControls.B_SKILL0, TouchControls.B_SKILL0 + 1, TouchControls.B_SKILL0 + 2, TouchControls.B_SKILL0 + 3]:
		var r: Rect2 = c.button_rect(b)
		x = minf(x, r.position.x - r.size.x * 0.075)
	return x


## In-game tab bar: n equal tap areas (one touch size square each, >= 44 dp) centred between the joystick and the
## right-hand buttons, bottom aligned. Aşama 27: the drawn icon plate is half the Aşama 25 size (plate_rect), its
## label right under it, both inside the tap area.
static func bar_rects(view: Vector2, joy: Rect2, right_x: float, p_k: float, p_touch: float, n: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if n <= 0:
		return out
	var margin: float = maxf(16.0, view.y * 0.025)
	var gap: float = 6.0 * p_k
	var left: float = joy.end.x + gap * 2.0
	var right: float = right_x - gap * 2.0
	var w: float = maxf(p_touch, plate_size(p_touch, p_k) + 4.0 * p_k)
	var total: float = w * float(n) + gap * float(n - 1)
	var x0: float = left + (right - left - total) * 0.5
	for i: int in n:
		out.append(Rect2(x0 + float(i) * (w + gap), view.y - margin - w, w, w))
	return out


## Icon plate edge: half the Aşama 25 plate (touch * 1.05).
static func plate_size(p_touch: float, p_k: float) -> float:
	return maxf(p_touch * 0.53, 26.0 * p_k)


## Drawn icon plate inside a tap area (top centred; the label goes under it).
static func plate_rect(tap: Rect2, p_touch: float, p_k: float) -> Rect2:
	var p: float = plate_size(p_touch, p_k)
	return Rect2(tap.position.x + (tap.size.x - p) * 0.5, tap.position.y + (tap.size.y - p - label_height(p_k)) * 0.5, p, p)


## Height of a tab label (under its plate, inside the tap area).
static func label_height(p_k: float) -> float:
	return UiTheme.font(UiTheme.LABEL * 0.8, p_k) * 1.3


static func pause_rect(view: Vector2, p_k: float, p_touch: float) -> Rect2:
	var m: float = 16.0 * p_k
	return Rect2(view.x - m - p_touch, m, p_touch, p_touch)


func bar() -> Array[Rect2]:
	return _bar


func pause_button() -> Rect2:
	return _pause_rect


func is_open() -> bool:
	return current != ""


func _process(delta: float) -> void:
	if menu_mode or current != "":
		return
	if Settings.show_fps:
		_fps_t -= delta
		if _fps_t <= 0.0:
			_fps_t = 0.5
			_fps_text = tr("hud.fps") % int(Engine.get_frames_per_second())
			queue_redraw()


func _draw() -> void:
	if menu_mode or current != "":
		return
	var fs: int = UiTheme.font(UiTheme.LABEL * 0.8, k)
	for i: int in _bar.size():
		var r: Rect2 = plate_rect(_bar[i], touch, k)
		if _icons[i] != null:
			draw_texture_rect(_icons[i], r, false)
		var t: String = tr("tab." + str(tabs[i][0]))
		var tw: float = _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tp: Vector2 = Vector2(r.position.x + (r.size.x - tw) * 0.5, r.end.y + fs * 1.0)
		draw_string_outline(_font, tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0, 0, 0, 0.7))
		draw_string(_font, tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.TEXT)
	# Pause: iron-framed stone plate with two copper bars.
	var p: Rect2 = _pause_rect
	draw_style_box(UiTheme.frame("button", k, 0.0), p)
	var bw: float = p.size.x * 0.11
	var bh: float = p.size.y * 0.4
	for sx: float in [-1.0, 1.0]:
		var br2: Rect2 = Rect2(p.get_center() + Vector2(sx * bw * 1.1 - bw * 0.5, -bh * 0.5), Vector2(bw, bh))
		draw_rect(br2.grow(1.5 * k), Color(0, 0, 0, 0.6))
		draw_rect(br2, UiTheme.ACCENT)
	if Settings.show_fps and _fps_text != "":
		var w: float = _font.get_string_size(_fps_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(_font, Vector2(p.position.x - w - 12.0 * k, p.get_center().y + fs * 0.35), _fps_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0, 0, 0, 0.6))
		draw_string(_font, Vector2(p.position.x - w - 12.0 * k, p.get_center().y + fs * 0.35), _fps_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.TEXT)


func _input(event: InputEvent) -> void:
	if menu_mode or current != "" or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		var p: Vector2 = (event as InputEventScreenTouch).position
		p = get_global_transform_with_canvas().affine_inverse() * p
		var hit: String = hit_test(p)
		if hit != "":
			get_viewport().set_input_as_handled()
			open(hit)


## Tab id / "pause" under a point of the in-game bar ("" = none).
func hit_test(p: Vector2) -> String:
	for i: int in _bar.size():
		if _bar[i].grow(3.0 * k).has_point(p):
			return str(tabs[i][0])
	return "pause" if _pause_rect.has_point(p) else ""


## Open (or switch to) a window: pause the sim, hide the HUD and the 3D world.
func open(id: String) -> void:
	visible = true
	if not menu_mode:
		if current == "":
			Sim.settle()
			Sim.paused = true
			if controls != null:
				controls.release_all()
				controls.visible = false
			for n: CanvasItem in hide_nodes:
				n.visible = false
			# Dialogue (Aşama 27): the world stays visible behind the bottom talk panel.
			if id != "dialog":
				for n3: Node3D in world_nodes:
					n3.visible = false
	elif not menu_mode and id != "dialog":
		for n3: Node3D in world_nodes:
			n3.visible = false
	current = id
	_build()
	queue_redraw()
	window_changed.emit(id)


## Talk to an NPC (dialogue window) or open its window directly (direct NPCs).
func open_npc(npc: String) -> void:
	var n: Dictionary = Sim.data.npcs_by_id.get(npc, {})
	if n.is_empty():
		return
	npc_id = npc
	dlg_node = ""
	sel = ""
	if VillageSys.npc_direct(Sim.world, n) and str(n.get("open", "")) != "":
		open_npc_window(str(n["open"]))
	else:
		open("dialog")


func open_npc_window(kind: String) -> void:
	sel = ""
	trade_qty = 1
	open({"craft": "craft", "trade": "trade", "master": "master"}.get(kind, "dialog"))


func close() -> void:
	if _frame != null:
		_frame.queue_free()
		_frame = null
		_window = null
	current = ""
	if not menu_mode:
		Sim.paused = false
		if controls != null:
			controls.visible = true
		for n: CanvasItem in hide_nodes:
			n.visible = true
		for n3: Node3D in world_nodes:
			n3.visible = true
	queue_redraw()
	window_changed.emit("")


## Android back: close a confirm box, step back to Pause, close, or open Pause.
func back() -> void:
	if _frame != null and _frame.find_child("Confirm", true, false) != null:
		_frame.find_child("Confirm", true, false).queue_free()
	elif current in ["settings", "saves_save", "saves_load"] and not menu_mode:
		open("pause")
	elif current != "":
		close()
	elif not menu_mode:
		open("pause")


func window() -> Control:
	return _window


## Rebuild the open window (after an action or a settings change).
func refresh() -> void:
	if current != "":
		_build()


func _build() -> void:
	if _frame != null:
		# Not freed at once: a button of this window may be running its handler (refresh from a press).
		remove_child(_frame)
		_frame.queue_free()
	_frame = Control.new()
	_frame.name = "Window"
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_frame)
	if current == "dialog":
		_build_dialog()
		return
	var bg: Panel = Panel.new()
	bg.add_theme_stylebox_override("panel", UiTheme.frame("panel", k, 0.0))
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(bg)
	var pad: float = 14.0 * k
	var strip_h: float = touch * 1.2
	var strip: HBoxContainer = HBoxContainer.new()
	strip.name = "Strip"
	strip.position = Vector2(pad, pad * 0.6)
	strip.size = Vector2(size.x - pad * 2.0, strip_h)
	strip.add_theme_constant_override("separation", int(8.0 * k))
	_frame.add_child(strip)
	if not menu_mode:
		for i: int in tabs.size():
			var id: String = str(tabs[i][0])
			var b: Button = UiKit.button(tr("tab." + id), k, touch, open.bind(id), touch * 2.3)
			b.name = "Tab_" + id
			b.icon = _icons[i]
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", int(touch * 0.9))
			b.custom_minimum_size.y = strip_h
			if id == current:
				b.add_theme_stylebox_override("normal", UiTheme.frame("button_sel", k))
			strip.add_child(b)
	var title: Label = UiTheme.label(_title(), UiTheme.TITLE, k)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if not menu_mode else HORIZONTAL_ALIGNMENT_LEFT
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	strip.add_child(title)
	var close_b: Button = UiKit.button("×", k, touch, close, touch * 1.2)
	close_b.name = "Close"
	close_b.custom_minimum_size = Vector2(strip_h, strip_h)
	close_b.add_theme_font_size_override("font_size", UiTheme.font(UiTheme.TITLE * 1.5, k))
	strip.add_child(close_b)
	var body: Control = Control.new()
	body.name = "Body"
	body.position = Vector2(pad, pad * 0.6 + strip_h + pad)
	body.size = Vector2(size.x - pad * 2.0, size.y - body.position.y - pad)
	_frame.add_child(body)
	_window = _make(current)
	_window.name = "Content"
	_window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.add_child(_window)
	if _window.has_method("build"):
		_window.call("build")


## Dialogue (Aşama 27): no full-screen window; a translucent framed talk panel along the bottom (the world, eased
## closer by the camera, stays visible above it). The whole screen still takes the touches (sim paused).
func _build_dialog() -> void:
	var pad: float = 18.0 * k
	var h: float = clampf(size.y * 0.31, 200.0 * k, size.y * 0.45)
	# Soft dark gradient behind the panel so the text never sits on a bright scene.
	var shade: TextureRect = TextureRect.new()
	var gt: GradientTexture2D = GradientTexture2D.new()
	var gr: Gradient = Gradient.new()
	gr.set_color(0, Color(0, 0, 0, 0))
	gr.set_color(1, Color(0, 0, 0, 0.55))
	gt.gradient = gr
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.position = Vector2(0, size.y - h * 1.6)
	shade.size = Vector2(size.x, h * 1.6)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(shade)
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "TalkPanel"
	panel.add_theme_stylebox_override("panel", UiTheme.frame("panel_glass", k, 14.0))
	var side: float = maxf(pad, size.x * 0.08)
	panel.position = Vector2(side, size.y - h - pad)
	panel.size = Vector2(size.x - side * 2.0, h)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(panel)
	_window = DialogWindow.new(self)
	_window.name = "Content"
	panel.add_child(_window)
	_window.call("build")
	# Aşama 28: the panel grows to its content (big UI size / short screens), at most half the screen.
	var need: float = panel.get_combined_minimum_size().y
	if need > h:
		h = minf(need, size.y * 0.5)
		panel.position.y = size.y - h - pad
		panel.size.y = h
		shade.position.y = size.y - h * 1.6
		shade.size.y = h * 1.6
	var close_b: Button = UiKit.button("×", k, touch, close, touch)
	close_b.name = "Close"
	close_b.custom_minimum_size = Vector2(touch, touch)
	close_b.size = Vector2(touch, touch)
	close_b.position = Vector2(panel.position.x + panel.size.x - touch * 0.75, panel.position.y - touch * 0.3)
	close_b.add_theme_font_size_override("font_size", UiTheme.font(UiTheme.TITLE * 1.3, k))
	_frame.add_child(close_b)
	# A tap anywhere finishes the typewriter text.
	_frame.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed) or (ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed):
			if _window != null and _window.has_method("finish"):
				_window.call("finish"))


func _title() -> String:
	match current:
		"pause":
			return tr("pause.title")
		"settings":
			return tr("settings.title")
		"dialog":
			return tr("npc." + npc_id)
		"craft", "trade", "master":
			return tr("win." + current)
		"saves_save":
			return tr("saves.title_save")
		"saves_load":
			return tr("saves.title_load")
		"intro":
			return tr("intro.title")
	return tr("tab." + current) if not menu_mode else ""


func _make(id: String) -> Control:
	match id:
		"bag":
			return BagWindow.new(self)
		"map":
			return MapWindow.new(self)
		"quests":
			return QuestsWindow.new(self)
		"dialog":
			return DialogWindow.new(self)
		"craft":
			return CraftWindow.new(self)
		"trade":
			return TradeWindow.new(self)
		"master":
			return MasterWindow.new(self)
		"codex":
			return CodexWindow.new(self)
		"skills":
			return SkillsWindow.new(self)
		"pause":
			return PauseWindow.new(self)
		"settings":
			return SettingsWindow.new(self)
		"saves_save":
			return SavesWindow.new(self, true)
		"saves_load":
			return SavesWindow.new(self, false)
		"intro":
			return IntroWindow.new(self)
	return Control.new()


## Codex / map discovery from sim events (render side; saved with the slot).
func on_events(events: Array[Dictionary], player_id: int) -> void:
	for ev: Dictionary in events:
		var t: String = ev["type"]
		# Codex rules (TS codex.ts): an enemy type is discovered by KILLING one; drops are what was observed falling.
		if t == "death" and int(ev.get("by", 0)) == player_id:
			var d: SimEntity = Sim.world.get_entity(int(ev["id"]))
			if d != null and d.kind == "enemy":
				var en2: Dictionary = Save.codex["enemies"]
				en2[d.def_id] = int(en2.get(d.def_id, 0)) + 1
				_last_kill = d.def_id
		elif t == "drop" and _last_kill != "":
			var dr: Dictionary = Save.codex["drops"]
			var row: Dictionary = dr.get(_last_kill, {})
			row[str(ev["material"])] = int(row.get(str(ev["material"]), 0)) + int(ev["count"])
			dr[_last_kill] = row
		elif t == "lootGain" and int(ev.get("id", 0)) == player_id:
			var lo: Dictionary = Save.codex["loot"]
			var m: String = str(ev["material"])
			lo[m] = int(lo.get(m, 0)) + int(ev["count"])


## Camps the golem has come near (map names / loot).
func discover(px: float, pz: float) -> void:
	var r: float = float(_ui_cfg.get("discoverRadius", 26.0))
	for c: SimWorld.CampState in Sim.world.camps:
		if not Save.discovered.has(c.id) and Vector2(c.x - px, c.z - pz).length() <= r:
			Save.discovered.append(c.id)
	# Gathering nodes (TS codex v2, nodes.json discoverRadius): map icon from then on; depletion is never stored.
	var nr: float = float(Sim.data.nodes.get("discoverRadius", 15.0))
	var seen: Array = Save.codex["nodes"]
	for n: Dictionary in Sim.world.nodes:
		var nid: String = str(n["id"])
		if Vector2(float(n["x"]) - px, float(n["z"]) - pz).length() <= nr and not seen.has(nid):
			seen.append(nid)


## Scene reload into the main menu, or into the game with a slot to apply ("" = new game).
static func restart(tree: SceneTree, slot: String, to_menu: bool) -> void:
	Sim.settle()
	Sim.paused = false
	Save.pending_slot = slot
	Save.menu_done = not to_menu
	tree.reload_current_scene.call_deferred()
