extends GutTest
## Aşama 24 layout: the bottom tab bar sits between the joystick and the right-hand buttons without overlapping
## them, tabs and the pause button are at least the touch size, nothing leaves the screen, the pause button stays
## clear of the HUD bars; checked for 3 aspect ratios (16:10, 4:3, 21:9 viewports) × UI size 80 / 100 / 120 %.
## The open Bag window's columns and info strip do not overlap either.

const VIEWS: Array[Vector2] = [Vector2(1920, 1200), Vector2(1920, 1440), Vector2(2800, 1200)]
const SCALES: Array[float] = [0.8, 1.0, 1.2]


func _controls(v: Vector2, s: float = 1.0) -> TouchControls:
	var c: TouchControls = TouchControls.new()
	c.ui_scale = s
	c.size = v
	c._layout()
	return c


func _tap(c: TouchControls, b: int) -> Rect2:
	var r: Rect2 = c.button_rect(b)
	return r.grow(r.size.x * 0.075)


func test_bar_between_joystick_and_buttons() -> void:
	for v: Vector2 in VIEWS:
		for s: float in SCALES:
			var c: TouchControls = _controls(v, s)
			var k: float = UiTheme.k_for(v.y, s)
			# Device-like touch size: 48 dp at the Tab S10 FE density (~1.3 viewport px per dp at 100 %).
			var touch: float = 48.0 * maxf(k, 1.3 * s)
			var bar: Array[Rect2] = GameUi.bar_rects(v, c.joystick_rect(), GameUi._buttons_left(c), k, touch, 5)
			var tag: String = "%dx%d @%d%%" % [v.x, v.y, roundi(s * 100.0)]
			assert_eq(bar.size(), 5, tag)
			var others: Array[Rect2] = [c.joystick_rect(), _tap(c, TouchControls.B_ATTACK), _tap(c, TouchControls.B_DODGE)]
			for i: int in 4:
				others.append(_tap(c, TouchControls.B_SKILL0 + i))
			var screen: Rect2 = Rect2(Vector2.ZERO, v)
			# Aşama 26: joystick and every right-hand button (with its tap margin) stay on the screen, none overlap.
			var ctl: Array[Rect2] = [c.joystick_rect()]
			for b: int in [TouchControls.B_ATTACK, TouchControls.B_DODGE, TouchControls.B_GATHER, TouchControls.B_SKILL0, TouchControls.B_SKILL0 + 1, TouchControls.B_SKILL0 + 2, TouchControls.B_SKILL0 + 3]:
				ctl.append(c.button_rect(b))
			for i0: int in ctl.size():
				assert_true(screen.encloses(ctl[i0]), "control %d off screen %s" % [i0, tag])
				for j0: int in range(i0 + 1, ctl.size()):
					# Round controls: circles (centre distance >= sum of radii), not their bounding boxes.
					var d0: float = ctl[i0].get_center().distance_to(ctl[j0].get_center())
					assert_gte(d0 + 0.01, (ctl[i0].size.x + ctl[j0].size.x) * 0.5, "controls %d / %d overlap %s" % [i0, j0, tag])
			for i: int in bar.size():
				var r: Rect2 = bar[i]
				assert_true(screen.encloses(r), "tab off screen " + tag)
				assert_gte(r.size.x + 0.01, touch, "tab narrower than touch size " + tag)
				assert_gte(r.size.y + 0.01, touch, "tab lower than touch size " + tag)
				for o: Rect2 in others:
					assert_false(r.intersects(o), "tab %d overlaps a control %s" % [i, tag])
				for j: int in range(i + 1, bar.size()):
					assert_false(r.intersects(bar[j]), "tabs overlap " + tag)
			var pr: Rect2 = GameUi.pause_rect(v, k, touch)
			assert_true(screen.encloses(pr), "pause off screen " + tag)
			assert_gte(pr.size.x + 0.01, touch)
			var hud: Hud = Hud.new()
			hud.size = v
			var hp: Rect2 = Rect2(hud.hp_rect().position, Vector2(hud.hp_rect().size.x, hud.hp_rect().size.y * 2.0))
			assert_false(pr.intersects(hp), "pause over the HUD bars " + tag)
			for o2: Rect2 in others:
				assert_false(pr.intersects(o2), "pause overlaps a control " + tag)
			hud.free()
			c.free()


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
