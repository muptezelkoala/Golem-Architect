class_name UiKit
extends RefCounted
## Small builders for the windows (Aşama 24): buttons at touch size, rows, a modal confirm box, a scroll list.


static func button(text: String, k: float, touch: float, cb: Callable, min_w: float = 0.0) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(maxf(min_w, touch * 1.6), touch)
	b.add_theme_font_size_override("font_size", UiTheme.font(UiTheme.BODY, k))
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


## List row: name on the left (colour), detail on the right; height >= ROW_DP. Tapping calls cb.
static func row(name: String, right: String, k: float, row_h: float, color: Color, cb: Callable, selected: bool = false) -> Button:
	var b: Button = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, row_h)
	b.add_theme_stylebox_override("normal", UiTheme.box(UiTheme.PANEL_HI if selected else UiTheme.PANEL, UiTheme.ACCENT if selected else Color(0, 0, 0, 0), 4.0 * k, 8.0 * k))
	b.add_theme_stylebox_override("hover", b.get_theme_stylebox("normal"))
	b.add_theme_stylebox_override("pressed", UiTheme.box(UiTheme.LINE, Color(0, 0, 0, 0), 4.0 * k, 8.0 * k))
	var h: HBoxContainer = HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10.0 * k
	h.offset_right = -10.0 * k
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: Label = UiTheme.label(name, UiTheme.BODY, k, color)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(l)
	if right != "":
		var r: Label = UiTheme.label(right, UiTheme.BODY, k, UiTheme.TEXT_DIM)
		r.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(r)
	b.add_child(h)
	if cb.is_valid():
		b.pressed.connect(cb)
	else:
		b.disabled = true
		b.add_theme_stylebox_override("disabled", b.get_theme_stylebox("normal"))
	return b


static func scroll(child: Control) -> ScrollContainer:
	var s: ScrollContainer = ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(child)
	return s


static func panel(child: Control, k: float, color: Color = UiTheme.PANEL) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiTheme.box(color, Color(0, 0, 0, 0), 6.0 * k, 12.0 * k))
	p.add_child(child)
	return p


## Modal confirm over `host` (opaque box, dimmed backdrop): Yes runs on_yes, both close it.
static func confirm(host: Control, text: String, k: float, touch: float, on_yes: Callable) -> Control:
	var back: ColorRect = ColorRect.new()
	back.name = "Confirm"
	back.color = Color(0, 0, 0, 0.72)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	var c: CenterContainer = CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.add_child(c)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", int(14.0 * k))
	var l: Label = UiTheme.label(text, UiTheme.BODY, k)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(420.0 * k, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var h: HBoxContainer = HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", int(16.0 * k))
	h.add_child(button(TranslationServer.translate("ui.no"), k, touch, func() -> void: back.queue_free(), touch * 2.4))
	var yes: Button = button(TranslationServer.translate("ui.yes"), k, touch, func() -> void:
		back.queue_free()
		on_yes.call(), touch * 2.4)
	yes.name = "Yes"
	h.add_child(yes)
	v.add_child(h)
	c.add_child(panel(v, k, UiTheme.PANEL_HI))
	host.add_child(back)
	return back
