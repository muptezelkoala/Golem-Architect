extends GutTest
## Touch controls (Stage 22.1 bug: under a CanvasLayer the anchors never resolved, size stayed 0, so the
## joystick/dodge were drawn off screen and touches were never claimed). Size, on-screen rects, multi-touch.

var _layer: CanvasLayer
var _c: TouchControls


func before_each() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	_c = TouchControls.new()
	_layer.add_child(_c)


func after_each() -> void:
	_layer.free()


func _touch(index: int, pos: Vector2, pressed: bool) -> void:
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	_c._input(e)


func _drag(index: int, pos: Vector2) -> void:
	var e: InputEventScreenDrag = InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	_c._input(e)


func test_fills_viewport_and_rects_on_screen() -> void:
	var vp: Rect2 = _c.get_viewport().get_visible_rect()
	assert_gt(vp.size.x, 0.0)
	assert_eq(_c.size, vp.size, "controls cover the viewport")
	for r: Rect2 in [_c.joystick_rect(), _c.dodge_rect()]:
		assert_gt(r.size.x, 40.0, "touch target size")
		assert_true(vp.encloses(r), "rect on screen: %s in %s" % [r, vp])
	assert_lt(_c.joystick_rect().get_center().x, vp.size.x * 0.5, "joystick left")
	assert_gt(_c.dodge_rect().get_center().x, vp.size.x * 0.5, "dodge right")
	assert_gt(_c.joystick_rect().get_center().y, vp.size.y * 0.5, "bottom")


func test_multitouch_stick_and_dodge() -> void:
	watch_signals(_c)
	var j: Vector2 = _c.joystick_rect().get_center()
	_touch(0, j, true)
	_drag(0, j + Vector2(_c.joystick_rect().size.x * 0.5, 0.0))
	assert_almost_eq(_c.stick.x, 1.0, 0.01, "full right")
	_touch(1, _c.dodge_rect().get_center(), true)
	assert_signal_emit_count(_c, "dodge_pressed", 1)
	_drag(0, j + Vector2(0.0, -_c.joystick_rect().size.y * 0.5))
	assert_almost_eq(_c.stick.y, 1.0, 0.01, "stick still follows finger 0 while dodge is held")
	_touch(1, _c.dodge_rect().get_center(), false)
	assert_almost_eq(_c.stick.y, 1.0, 0.01, "releasing dodge keeps the stick")
	_touch(0, j, false)
	assert_eq(_c.stick, Vector2.ZERO, "release recenters")


func test_joystick_attack_and_skill_together() -> void:
	watch_signals(_c)
	var vp: Rect2 = _c.get_viewport().get_visible_rect()
	var rects: Array[Rect2] = [_c.attack_rect(), _c.dodge_rect()]
	for i: int in 4:
		rects.append(_c.skill_rect(i))
	for a: int in rects.size():
		assert_true(vp.encloses(rects[a]), "button %d on screen" % a)
		for b: int in range(a + 1, rects.size()):
			var ca: Vector2 = rects[a].get_center()
			var cb: Vector2 = rects[b].get_center()
			assert_gt(ca.distance_to(cb), (rects[a].size.x + rects[b].size.x) * 0.5, "buttons %d/%d do not overlap" % [a, b])
	var j: Vector2 = _c.joystick_rect().get_center()
	_touch(0, j, true)
	_drag(0, j + Vector2(_c.joystick_rect().size.x * 0.5, 0.0))
	_touch(1, _c.attack_rect().get_center(), true)
	_touch(2, _c.skill_rect(0).get_center(), true)
	assert_signal_emit_count(_c, "attack_pressed", 1)
	assert_signal_emitted_with_parameters(_c, "skill_pressed", [0])
	assert_true(_c.attack_held, "attack held")
	assert_almost_eq(_c.stick.x, 1.0, 0.01, "stick still active")
	_touch(1, _c.attack_rect().get_center(), false)
	assert_false(_c.attack_held)
	_touch(2, _c.skill_rect(0).get_center(), false)
	_touch(0, j, false)
	# Gather appears only when a node is in reach.
	var st: TouchControls.ControlsState = TouchControls.ControlsState.new()
	st.skill_cd = PackedFloat32Array([0, 0, 0, 0])
	st.skill_unlock = PackedInt32Array([1, 5, 10, 15])
	_c.set_state(st)
	var g: Vector2 = _c.button_rect(TouchControls.B_GATHER).get_center()
	_touch(3, g, true)
	assert_signal_emit_count(_c, "gather_pressed", 0, "hidden: no gather")
	_touch(3, g, false)
	st.gather = true
	_touch(3, g, true)
	assert_signal_emit_count(_c, "gather_pressed", 1)
	_touch(3, g, false)


func test_hud_caption_inset_only_in_window_mode() -> void:
	assert_false(Hud.is_windowed(Vector2i(2304, 1440), Vector2i(2304, 1440)), "fullscreen")
	assert_false(Hud.is_windowed(Vector2i(1440, 2304), Vector2i(2304, 1440)), "fullscreen, other orientation")
	assert_true(Hud.is_windowed(Vector2i(1246, 935), Vector2i(2304, 1440)), "pop-up window")
	assert_true(Hud.is_windowed(Vector2i(2304, 1300), Vector2i(2304, 1440)), "shorter window")
