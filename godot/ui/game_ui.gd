class_name GameUi
extends Control
## Windows (Aşama 24, TS-approved UI): bottom tab bar between the joystick and the skill buttons (Map, Bag, Quests,
## Codex, Skills; icon + small label), pause button top right. A window is full screen and opaque, with the same
## tab strip at its top; while one is open the sim is paused, the HUD / controls are hidden and the 3D world is not
## drawn. Menu mode (main menu): no bar, no sim; only Settings / Load windows.
## Window ids: map, bag, quests, codex, skills (tabs), pause, settings, saves_save, saves_load.

signal window_changed(id: String)

var menu_mode: bool = false
## Görev 20i: a restart is waiting for the loading screen to be drawn (a second tap does nothing).
static var _restarting: bool = false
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
## Tab buttons (Aşama 30): round, the size of the skill / dodge buttons, label under each.
var _tab_circles: Array[Vector3] = []
var _tab_unit: float = 1.0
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
	Settings.layout_changed.connect(_fit)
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
		var items: Dictionary = UiLayout.build(size, sc, UiLayout.top_inset(size), Settings.layout_for(size)) if view_override.x > 0.0 else UiLayout.current(size)
		var tb: UiLayout.Item = items["tabs"]
		_bar = tb.rects.duplicate()
		_tab_circles = tb.circles.duplicate()
		_tab_unit = tb.unit()
		_pause_rect = (items["pause"] as UiLayout.Item).rect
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


func bar() -> Array[Rect2]:
	return _bar


func pause_button() -> Rect2:
	return _pause_rect


func is_open() -> bool:
	return current != ""


func _process(delta: float) -> void:
	if scene != null:
		scene.update(delta)
	if menu_mode or current != "" or scene != null:
		return
	if Settings.show_fps:
		_fps_t -= delta
		if _fps_t <= 0.0:
			_fps_t = 0.5
			_fps_text = tr("hud.fps") % int(Engine.get_frames_per_second())
			queue_redraw()


func _draw() -> void:
	if menu_mode or current != "" or scene != null:
		return
	var fs: int = maxi(8, int(roundf(UiLayout._f("tab.label", 1.35) * _tab_unit)))
	var ring: Texture2D = UiTheme.tex("ring")
	for i: int in _bar.size():
		var c3: Vector3 = _tab_circles[i]
		var c: Vector2 = Vector2(c3.x, c3.y)
		var rr: Rect2 = Rect2(c - Vector2(c3.z, c3.z), Vector2(c3.z, c3.z) * 2.0)
		if ring != null:
			draw_texture_rect(ring, rr, false)
		else:
			draw_circle(c, c3.z, Color(0.1, 0.1, 0.11, 0.6))
		var ir: float = c3.z * 0.56
		if _icons[i] != null:
			draw_texture_rect(_icons[i], Rect2(c - Vector2(ir, ir), Vector2(ir, ir) * 2.0), false)
		var t: String = tr("tab." + str(tabs[i][0]))
		var tw: float = _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tp: Vector2 = Vector2(c.x - tw * 0.5, rr.end.y + fs * 1.0)
		draw_string_outline(_font, tp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0, 0, 0, 0.75))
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
		# Görev 09: twice the label size (grows with the UI size k), on a dark plate left of the pause button, top-aligned
		# with it (inside the safe area the pause button already respects; the HP / XP block is top-left)
		fs = UiTheme.font(UiTheme.LABEL, k) * 2
		var ts: Vector2 = _font.get_string_size(_fps_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var pad: Vector2 = Vector2(10.0, 4.0) * k
		var plate: Rect2 = Rect2(Vector2(p.position.x - 14.0 * k - ts.x - pad.x * 2.0, p.position.y), ts + pad * 2.0)
		draw_style_box(_fps_plate(k), plate)
		var base: Vector2 = Vector2(plate.position.x + pad.x, plate.position.y + pad.y + fs * 0.8)
		draw_string_outline(_font, base, _fps_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(4.0 * k), Color(0, 0, 0, 0.7))
		draw_string(_font, base, _fps_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.TEXT)


func _input(event: InputEvent) -> void:
	if menu_mode or current != "" or editor != null or scene != null or not is_visible_in_tree():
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
		if scene != null:
			# Görev 32a: a scene under the window keeps the HUD / controls hidden (the world comes back).
			for n3s: Node3D in world_nodes:
				n3s.visible = true
			queue_redraw()
			window_changed.emit("")
			return
		if controls != null:
			controls.visible = true
		for n: CanvasItem in hide_nodes:
			n.visible = true
		for n3: Node3D in world_nodes:
			n3.visible = true
	queue_redraw()
	window_changed.emit("")


## Görev 32a scripted scene (ScenePlayer): a layer over the game, not a window. The sim keeps running (not paused,
## no command from the scene); HUD, tab bar and controls are hidden, so the stick sends nothing (main.gd also holds
## the move direction at zero). Skip / the last step / Android back end it.
var scene: ScenePlayer = null
var _scene_view: ScenePlayer.View = null


func play_scene(scene_id: String) -> bool:
	if menu_mode or scene != null:
		return false
	var sp: ScenePlayer = ScenePlayer.new()
	if not sp.start(scene_id):
		return false
	scene = sp
	sp.finished.connect(_end_scene)
	visible = true
	if controls != null:
		controls.release_all()
		controls.visible = false
	for n: CanvasItem in hide_nodes:
		n.visible = false
	_scene_view = ScenePlayer.View.new(self, sp)
	add_child(_scene_view)
	_scene_view.build()
	queue_redraw()
	return true


func scene_playing() -> bool:
	return scene != null and scene.is_playing()


func _end_scene() -> void:
	if _scene_view != null:
		_scene_view.queue_free()
		_scene_view = null
	scene = null
	if current == "" and editor == null and not menu_mode:
		if controls != null:
			controls.visible = true
		for n: CanvasItem in hide_nodes:
			n.visible = true
	queue_redraw()


## Aşama 30: UI editor (Settings -> Edit layout). The window closes, the sim stays paused, HUD and controls are
## shown (controls take no input) under the editor overlay; Done / back returns to the game.
var editor: UiEditor = null


func edit_layout() -> void:
	if menu_mode or editor != null:
		return
	close()
	Sim.settle()
	Sim.paused = true
	if controls != null:
		controls.release_all()
		controls.set_process_input(false)
	editor = UiEditor.new(size, k, touch)
	editor.name = "UiEditor"
	editor.finished.connect(_end_edit)
	add_child(editor)
	queue_redraw()


func _end_edit() -> void:
	if editor == null:
		return
	editor.queue_free()
	editor = null
	if controls != null:
		controls.set_process_input(true)
	Sim.paused = false
	_fit()


## Android back: close a confirm box, step back to Pause, close, or open Pause.
func back() -> void:
	if scene_playing():
		scene.skip()
		return
	if editor != null:
		editor.done()
		return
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
	var panel: PanelContainer = talk_panel(_frame)
	_window = DialogWindow.new(self)
	_window.name = "Content"
	panel.add_child(_window)
	_window.call("build")
	fit_talk(panel)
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


## Bottom talk panel (dialogue, Görev 32a scenes): a soft dark gradient ("TalkShade") and the translucent framed
## "TalkPanel" along the bottom of `parent`; content goes into the returned panel, then fit_talk.
func talk_panel(parent: Control) -> PanelContainer:
	var pad: float = 18.0 * k
	var h: float = clampf(size.y * 0.31, 200.0 * k, size.y * 0.45)
	# Soft dark gradient behind the panel so the text never sits on a bright scene.
	var shade: TextureRect = TextureRect.new()
	shade.name = "TalkShade"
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
	parent.add_child(shade)
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "TalkPanel"
	panel.add_theme_stylebox_override("panel", UiTheme.frame("panel_glass", k, 14.0))
	var side: float = maxf(pad, size.x * 0.08)
	panel.position = Vector2(side, size.y - h - pad)
	panel.size = Vector2(size.x - side * 2.0, h)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_meta("talk_h", h)
	panel.set_meta("shade", shade)
	parent.add_child(panel)
	return panel


## Aşama 28: the talk panel grows to its content (big UI size / short screens), at most half the screen.
func fit_talk(panel: PanelContainer) -> void:
	var pad: float = 18.0 * k
	var h: float = float(panel.get_meta("talk_h", panel.size.y))
	var need: float = panel.get_combined_minimum_size().y
	if need > h:
		h = minf(need, size.y * 0.5)
	# (a scene refits per line: the panel also shrinks back to its base height)
	panel.position.y = size.y - h - pad
	panel.size.y = h
	var shade: TextureRect = panel.get_meta("shade") as TextureRect
	if shade != null:
		shade.position.y = size.y - h * 1.6
		shade.size.y = h * 1.6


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
		if n.is_empty():  # Görev 14: freed region slot
			continue
		var nid: String = str(n["id"])
		if Vector2(float(n["x"]) - px, float(n["z"]) - pz).length() <= nr and not seen.has(nid):
			seen.append(nid)


## Scene reload into the main menu, or into the game with a slot to apply ("" = new game).
static func restart(tree: SceneTree, slot: String, to_menu: bool) -> void:
	Sim.settle()
	Sim.paused = false
	Save.pending_slot = slot
	Save.menu_done = not to_menu
	if to_menu:
		tree.reload_current_scene.call_deferred()
		return
	# Görev 20i: the loading screen is on screen the frame after the tap; the reload (and every heavy step) waits
	# until it was drawn once (two process frames: added at the end of this frame, drawn, then reload).
	if _restarting:
		return
	_restarting = true
	LoadScreen.open(tree)
	Sim.paused = true
	await tree.process_frame
	await tree.process_frame
	Sim.paused = false
	_restarting = false
	tree.reload_current_scene()


## Görev 09: FPS read-out plate (dark, rounded, scaled with the UI size).
func _fps_plate(k: float) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.06, 0.55)
	sb.set_corner_radius_all(int(6.0 * k))
	return sb
