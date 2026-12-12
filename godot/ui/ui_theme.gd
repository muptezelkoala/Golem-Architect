class_name UiTheme
extends RefCounted
## Window visual language (Aşama 24, TS-approved UI): dark minimal opaque panels, small readable type (body 13,
## label 11, title 16 px at a 1080 px reference height, times the UI size setting), text contrast >= 4.5:1,
## Procedural tab icons (assets/icons, tools/art/make_icons.gd), touch targets >= 48 dp. One Theme for every window (make_theme).

const BG: Color = Color("#101216")
const PANEL: Color = Color("#181b21")
const PANEL_HI: Color = Color("#222630")
const LINE: Color = Color("#2c313c")
const TEXT: Color = Color("#dfe3ea")
const TEXT_DIM: Color = Color("#9aa3b1")
const ACCENT: Color = Color("#7fb2ff")
const DANGER: Color = Color("#ff8a7a")
const GOLD: Color = Color("#e8c45a")
const RARITY: Dictionary = {"common": Color("#c9ced6"), "rare": Color("#6fb0ff"), "epic": Color("#c48cff"), "legendary": Color("#f0b450")}
## Type sizes and touch minimum at the 1080 px reference height.
const BODY: float = 13.0
const LABEL: float = 11.0
const TITLE: float = 16.0
const TOUCH_DP: float = 48.0
const ROW_DP: float = 40.0

static var _theme: Theme
static var _theme_k: float = -1.0


## Scale for a viewport height and UI size: 1 at 1080 px and 100 %.
static func k_for(view_h: float, ui_scale: float) -> float:
	return view_h / 1080.0 * ui_scale


## Viewport pixels per dp (Android density; 1.5 when the screen reports nothing), at least the reference scale.
static func dp_px(view_h: float, window_h: float, ui_scale: float) -> float:
	var dpi: float = float(DisplayServer.screen_get_dpi()) if DisplayServer.get_name() != "headless" else 240.0
	var density: float = (dpi if dpi > 0.0 else 240.0) / 160.0
	var wh: float = window_h if window_h > 1.0 and DisplayServer.get_name() != "headless" else view_h
	return maxf(density * view_h / wh, view_h / 1080.0) * ui_scale


## Current scale of a control's viewport (Settings.ui_scale).
static func k_of(c: Control) -> float:
	return k_for(c.get_viewport().get_visible_rect().size.y, Settings.ui_scale)


static func touch_of(c: Control) -> float:
	var vh: float = c.get_viewport().get_visible_rect().size.y
	return TOUCH_DP * dp_px(vh, float(DisplayServer.window_get_size().y), Settings.ui_scale)


static func font(size: float, k: float) -> int:
	return int(roundf(size * k))


## WCAG contrast ratio of two colours (tests: every text / panel pair >= 4.5).
static func contrast(a: Color, b: Color) -> float:
	var la: float = _lum(a)
	var lb: float = _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _lum(c: Color) -> float:
	var f: Callable = func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * f.call(c.r) + 0.7152 * f.call(c.g) + 0.0722 * f.call(c.b)


static func box(color: Color, border: Color = Color(0, 0, 0, 0), radius: float = 6.0, pad: float = 8.0) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(int(radius))
	s.set_content_margin_all(pad)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(1)
	return s


## Theme for scale k (cached per k).
static func make_theme(k: float) -> Theme:
	if _theme != null and is_equal_approx(_theme_k, k):
		return _theme
	var t: Theme = Theme.new()
	t.default_font_size = font(BODY, k)
	t.set_color("font_color", "Label", TEXT)
	t.set_font_size("font_size", "Label", font(BODY, k))
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var c: Color = PANEL_HI
		if st == "pressed":
			c = LINE
		elif st == "disabled":
			c = PANEL
		var b: StyleBoxFlat = box(c, LINE if st != "focus" else Color(0, 0, 0, 0), 6.0 * k, 10.0 * k)
		if st == "focus":
			b.draw_center = false
		t.set_stylebox(st, "Button", b)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", TEXT)
	t.set_color("font_pressed_color", "Button", TEXT)
	t.set_color("font_focus_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", TEXT_DIM)
	t.set_color("icon_normal_color", "Button", TEXT)
	t.set_font_size("font_size", "Button", font(BODY, k))
	t.set_stylebox("panel", "Panel", box(PANEL))
	t.set_stylebox("panel", "PanelContainer", box(PANEL, Color(0, 0, 0, 0), 6.0 * k, 10.0 * k))
	t.set_constant("separation", "VBoxContainer", int(6.0 * k))
	t.set_constant("separation", "HBoxContainer", int(8.0 * k))
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	var sb: StyleBoxFlat = box(LINE, Color(0, 0, 0, 0), 3.0, 0.0)
	t.set_stylebox("grabber", "VScrollBar", sb)
	t.set_stylebox("grabber_highlight", "VScrollBar", sb)
	t.set_stylebox("grabber_pressed", "VScrollBar", sb)
	t.set_stylebox("scroll", "VScrollBar", box(PANEL, Color(0, 0, 0, 0), 3.0, 2.0))
	_theme = t
	_theme_k = k
	return t


## Label helper: text, size (BODY / LABEL / TITLE), colour.
static func label(text: String, size: float, k: float, color: Color = TEXT) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font(size, k))
	l.add_theme_color_override("font_color", color)
	return l


static func icon(name: String) -> Texture2D:
	var p: String = "res://assets/icons/%s.png" % name
	return load(p) as Texture2D if ResourceLoader.exists(p) else null
