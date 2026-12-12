extends GutTest
## UI layout: element sizes / scale (Aşama 30), editor, Bag columns, contrast, windows on 5 screens x 3 sizes.

const VIEWS: Array[Vector2] = [Vector2(1920, 1200), Vector2(1920, 1440), Vector2(2800, 1200), Vector2(2400, 1080), Vector2(1600, 720)]
const SCALES: Array[float] = [0.8, 1.0, 1.2]


## Aşama 30: one size per element from UiLayout (measurement table). On 5 screens (tablet 16:10 / 4:3 / 21:9,
## phones 2400x1080 / 1600x720 with their dp density) x player size 80 / 100 / 120 %: the effective size is the
## screen's 100 % base times the player's size (capped where the screen cannot hold it); every element (joystick,
## attack, skills, dodge, interact, tabs, HUD bars, tracker, pause, tab labels, notices, damage numbers, theme fonts)
## scales by exactly that ratio; tab buttons are the size of the skill buttons; nothing leaves the screen or overlaps.
func _sizes(v: Vector2, eff: float) -> Dictionary:
	var it: Dictionary = UiLayout.build(v, eff, 0.0, {})
	var out: Dictionary = {}
	out["joystick"] = (it["joystick"] as UiLayout.Item).circles[0].z
	out["attack"] = (it["attack"] as UiLayout.Item).circles[0].z
	out["skill"] = (it["skills"] as UiLayout.Item).circles[0].z
	out["dodge"] = (it["dodge"] as UiLayout.Item).circles[0].z
	out["interact"] = (it["interact"] as UiLayout.Item).circles[0].z
	out["tab"] = (it["tabs"] as UiLayout.Item).circles[0].z
	out["tabs_w"] = (it["tabs"] as UiLayout.Item).rect.size.x
	out["hud"] = (it["hud"] as UiLayout.Item).rect.size.y
	out["tracker"] = (it["tracker"] as UiLayout.Item).rect.size.y
	out["pause"] = (it["pause"] as UiLayout.Item).rect.size.x
	return out


func test_scale_applies_to_every_element() -> void:
	var old: float = Settings.ui_scale
	var old_l: Dictionary = Settings.layouts
	Settings.layouts = {}
	Settings.layout_rev += 1
	for sc: Array in SCREENS:
		var v: Vector2 = sc[0]
		UiTheme.dp_test = float(sc[1])
		var base: float = UiTheme.base_scale(v)
		var mx: float = UiTheme.max_user(v)
		assert_gte(base, 0.6, "base too small %s" % str(v))
		assert_lte(base, 1.0)
		Settings.ui_scale = 1.0
		var ref: Dictionary = _sizes(v, UiTheme.scale_of_view(v))
		var ref_fonts: Array[float] = [float(DamageNumbers.font_for(v)), UiTheme.BODY * v.y / 1080.0 * UiTheme.scale_of_view(v)]
		for s: float in SCALES:
			Settings.ui_scale = s
			var eff: float = UiTheme.scale_of_view(v)
			var want: float = minf(s, mx)
			var tag: String = "%dx%d @%d%% (base %d%%, max %d%%)" % [v.x, v.y, roundi(s * 100.0), roundi(base * 100.0), roundi(mx * 100.0)]
			print("UI_SCALE ", tag)
			assert_almost_eq(eff, base * want, 0.0001, tag)
			assert_true(UiLayout.fits(v, eff), "default layout does not fit " + tag)
			var got: Dictionary = _sizes(v, eff)
			for key: String in ref:
				assert_almost_eq(float(got[key]) / float(ref[key]), want, 0.002, "%s not proportional %s" % [key, tag])
			assert_almost_eq(float(got["tab"]), float(got["skill"]), 0.01, "tab button = skill button " + tag)
			assert_almost_eq(float(DamageNumbers.font_for(v)) / ref_fonts[0], want, 1.5 / ref_fonts[0], "damage font " + tag)
			# HUD bars, tracker / notice fonts and the theme (windows, dialogue, menu) through live nodes.
			var hud: Hud = Hud.new()
			hud.size = v
			hud.item_override = UiLayout.build(v, eff, 0.0, {})["hud"]
			assert_almost_eq(hud.hp_rect().size.y, UiLayout.base_u(v) * eff * 2.4, 0.01, "hp bar " + tag)
			hud.free()
			var gu: GameUi = GameUi.new()
			gu.view_override = v
			add_child_autofree(gu)
			gu._fit()
			assert_almost_eq(float(gu.theme.default_font_size) / ref_fonts[1], want, 1.0 / ref_fonts[1] + 0.01, "theme font " + tag)
			gu.queue_free()
		Settings.ui_scale = 1.0
	UiTheme.dp_test = 0.0
	Settings.ui_scale = old
	Settings.layouts = old_l
	Settings.layout_rev += 1


## Aşama 30 editor: move, refuse overlap, keep on screen, element size, store / load, reset.
func test_editor_moves_resizes_stores() -> void:
	var v: Vector2 = Vector2(1920, 1200)
	var old_l: Dictionary = Settings.layouts.duplicate(true)
	var had_file: bool = FileAccess.file_exists(Settings.LAYOUT_PATH)
	var old_file: String = FileAccess.get_file_as_string(Settings.LAYOUT_PATH) if had_file else ""
	Settings.layouts = {}
	Settings.layout_rev += 1
	var ed: UiEditor = UiEditor.new(v, 1.0, 64.0)
	add_child_autofree(ed)
	await wait_process_frames(1)
	var def_j: UiLayout.Item = ed.items["joystick"]
	var r0: float = def_j.circles[0].z
	ed.select("joystick")
	assert_true(ed.move_to("joystick", Vector2(700, 600)), "free move")
	var c: Vector2 = (ed.items["joystick"] as UiLayout.Item).center()
	assert_lt(c.distance_to(Vector2(700, 600)), UiLayout.base_u(v) * 1.01, "snapped near the target")
	var stored: Array = Settings.layout_for(v)["joystick"]["c"]
	assert_almost_eq(float(stored[0]) * v.x, c.x, 0.5)
	# Onto the attack button: refused, layout unchanged.
	var att: Vector2 = (ed.items["attack"] as UiLayout.Item).center()
	assert_false(ed.move_to("joystick", att), "overlap refused")
	assert_almost_eq((ed.items["joystick"] as UiLayout.Item).center().x, c.x, 0.5)
	# Off screen: clamped inside.
	assert_true(ed.move_to("joystick", Vector2(-400, 600)), "clamped move")
	assert_true(Rect2(Vector2.ZERO, v).grow(0.5).encloses((ed.items["joystick"] as UiLayout.Item).rect), "on screen")
	assert_true(ed.move_to("joystick", Vector2(700, 600)))
	# Element size multiplies the global size.
	assert_true(ed.set_el_scale(1.3))
	assert_almost_eq((ed.items["joystick"] as UiLayout.Item).circles[0].z, r0 * 1.3, 0.5, "element scale")
	# Growing into a neighbour is refused.
	ed.select("attack")
	ed.set_el_scale(1.5)
	for o: String in UiLayout.IDS:
		if o != "attack":
			assert_false(UiLayout.overlaps(ed.items["attack"], ed.items[o]), "attack resize overlaps " + o)
	ed.done()
	var saved: Dictionary = Settings.layouts.duplicate(true)
	Settings.layouts = {}
	Settings._load_layouts()
	assert_eq(JSON.stringify(Settings.layout_for(v)), JSON.stringify(saved[Settings.layout_key(v)]), "stored and loaded")
	var live: UiLayout.Item = UiLayout.build(v, UiTheme.scale_of_view(v), 0.0, Settings.layout_for(v))["joystick"]
	assert_almost_eq(live.circles[0].z, r0 * 1.3, 0.5, "loaded size")
	ed.reset()
	assert_true(Settings.layout_for(v).is_empty(), "reset")
	Settings.layouts = old_l
	Settings.layout_rev += 1
	if had_file:
		var f: FileAccess = FileAccess.open(Settings.LAYOUT_PATH, FileAccess.WRITE)
		f.store_string(old_file)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.LAYOUT_PATH))


func test_settings_shows_one_number() -> void:
	Sim.start_new(1, false)
	var old: float = Settings.ui_scale
	Settings.ui_scale = 1.2
	var gu: GameUi = GameUi.new()
	add_child_autofree(gu)
	gu.open("settings")
	await wait_process_frames(2)
	var row: Node = gu.window().find_child("Row_ui_size", true, false)
	assert_not_null(row)
	var shown: String = (row.get_child(2) as Button).text
	assert_false(shown.contains("("), "one number: " + shown)
	assert_eq(shown, "%d%%" % roundi(UiTheme.user_scale(gu.size) * 100.0))
	gu.close()
	Settings.ui_scale = old


func test_bag_columns_do_not_overlap() -> void:
	Sim.start_new(1, false)
	var old: float = Settings.ui_scale
	for s: float in SCALES:
		Settings.ui_scale = s
		var gu: GameUi = GameUi.new()
		add_child_autofree(gu)
		gu.open("bag")
		await wait_process_frames(3)
		var w: Control = gu.window()
		var parts: Array[Control] = []
		for n: String in ["Left", "Right", "Info"]:
			var c: Control = w.find_child(n, true, false)
			assert_not_null(c, n)
			parts.append(c)
		var stats: Control = w.find_child("Stats", true, false).get_parent()
		parts.append(stats)
		var win: Rect2 = gu.get_global_rect()
		for i: int in parts.size():
			var a: Rect2 = parts[i].get_global_rect()
			assert_true(win.grow(1.0).encloses(a), "%s outside the window @%d%%" % [parts[i].name, roundi(s * 100.0)])
			for j: int in range(i + 1, parts.size()):
				var b: Rect2 = parts[j].get_global_rect()
				assert_false(a.grow(-1.0).intersects(b.grow(-1.0)), "%s overlaps %s @%d%%" % [parts[i].name, parts[j].name, roundi(s * 100.0)])
		# Window strip (5 tabs + title + close) fits the width.
		var strip: Control = gu.find_child("Strip", true, false)
		assert_lte(strip.get_combined_minimum_size().x, win.size.x, "strip wider than the screen")
		gu.close()
	Settings.ui_scale = old


func test_text_contrast() -> void:
	for fg: Color in [UiTheme.TEXT, UiTheme.TEXT_DIM, UiTheme.ACCENT, UiTheme.GOLD, UiTheme.DANGER] + UiTheme.RARITY.values():
		for bg: Color in [UiTheme.BG, UiTheme.PANEL, UiTheme.PANEL_HI]:
			assert_gte(UiTheme.contrast(fg, bg), 4.5, "contrast %s on %s" % [fg.to_html(false), bg.to_html(false)])


## Aşama 28: every window, the dialogue panel and the pause / settings windows on 5 screens (tablet 16:10 / 4:3 /
## 21:9 and phones 2400x1080 / 1600x720, each at its device-like dp density) x UI size 80 / 100 / 120 %: no control
## leaves the screen, no container is squeezed below its minimum size (= overlapping children), fonts follow the
## effective size, and the effective size never exceeds the chosen one.
const SCREENS: Array = [[Vector2(1920, 1200), 1.43], [Vector2(1920, 1440), 1.43], [Vector2(2800, 1200), 1.43], [Vector2(2400, 1080), 2.5], [Vector2(1600, 720), 1.75]]


func _overflow(root: Control, screen: Rect2, tag: String) -> int:
	var bad: int = 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Control and (n as Control).is_visible_in_tree():
			var c: Control = n
			var r: Rect2 = c.get_global_rect()
			if r.size.x > 0.5 and r.size.y > 0.5 and not _in_scroll(c) and not screen.grow(1.5).encloses(r):
				bad += 1
				if bad <= 3:
					fail_test("%s off screen %s %s" % [c.name, str(r), tag])
			if c is Container and not (c is ScrollContainer) and not _in_scroll(c):
				var m: Vector2 = c.get_combined_minimum_size()
				if m.x > c.size.x + 1.5 or m.y > c.size.y + 1.5:
					bad += 1
					if bad <= 3:
						fail_test("%s squeezed min %s > size %s %s" % [c.get_path(), str(m), str(c.size), tag])
			if c is ScrollContainer:
				continue
		for ch: Node in n.get_children():
			stack.append(ch)
	return bad


func _in_scroll(c: Node) -> bool:
	var p: Node = c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func test_windows_fit_every_screen_and_size() -> void:
	Sim.start_new(1, false)
	var old: float = Settings.ui_scale
	var npc: String = str(Sim.data.npcs_by_id.keys()[0])
	for sc: Array in SCREENS:
		var v: Vector2 = sc[0]
		UiTheme.dp_test = float(sc[1])
		for s: float in SCALES:
			Settings.ui_scale = s
			var eff: float = UiTheme.scale_of_view(v)
			var tag: String = "%dx%d @%d%% (eff %d%%)" % [v.x, v.y, roundi(s * 100.0), roundi(eff * 100.0)]
			print("UI_FIT ", tag)
			assert_lte(eff, s * UiTheme.base_scale(v) + 0.001, tag)
			assert_gte(eff, 0.5, "effective size too small " + tag)
			var gu: GameUi = GameUi.new()
			gu.view_override = v
			add_child_autofree(gu)
			gu._fit()
			assert_almost_eq(float(gu.theme.default_font_size), UiTheme.BODY * v.y / 1080.0 * eff, 1.0, "body font proportional " + tag)
			var screen: Rect2 = Rect2(Vector2.ZERO, v)
			for id: String in ["map", "bag", "quests", "codex", "skills", "pause", "settings", "dialog"]:
				if id == "dialog":
					gu.npc_id = npc
				gu.open(id)
				await wait_process_frames(2)
				_overflow(gu, screen, id + " " + tag)
				gu.close()
			gu.queue_free()
	UiTheme.dp_test = 0.0
	Settings.ui_scale = old
