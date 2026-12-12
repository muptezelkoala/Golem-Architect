class_name UiTheme
extends RefCounted
## Window visual language (Aşama 24, TS-approved UI): dark minimal opaque panels, small readable type (body 13,
## label 11, title 16 px at a 1080 px reference height, times the UI size setting), text contrast >= 4.5:1,
## Procedural tab icons (assets/icons, tools/art/make_icons.gd), touch targets >= 48 dp. One Theme for every window (make_theme).
## Aşama 27 skin: dark stone / wrought-iron 9-slice frames with engraved edges and copper corner ornaments
## (assets/gen/ui, tools/art/make_ui.gd); copper and blood red are the only accents.

const BG: Color = Color("#121113")
const PANEL: Color = Color("#1c1b1e")
const PANEL_HI: Color = Color("#29272a")
const LINE: Color = Color("#3a3634")
const TEXT: Color = Color("#e6e0d6")
const TEXT_DIM: Color = Color("#a59d92")
const ACCENT: Color = Color("#d9a06a")
## Blood red (Legion / danger accents, HP).
const RED: Color = Color("#b3352b")
const COPPER: Color = Color("#a5653d")
const SKIN: String = "res://assets/gen/ui/"
## 9-slice margins (texture px) per skin frame.
const SKIN_MARGIN: Dictionary = {"panel": 44, "panel_glass": 44, "button": 24, "button_down": 24, "button_sel": 36, "bar": 12}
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
static var _tex: Dictionary = {}


## Skin texture (cached; null when missing).
static func tex(name: String) -> Texture2D:
	if not _tex.has(name):
		var p: String = SKIN + name + ".png"
		_tex[name] = load(p) as Texture2D if ResourceLoader.exists(p) else null
	return _tex[name]


## 9-slice frame stylebox: name (SKIN_MARGIN), scale k (border drawn at k * margin), content padding.
static func frame(name: String, k: float, pad: float = 10.0) -> StyleBox:
	var t: Texture2D = tex(name)
	if t == null:
		return box(PANEL, LINE, 6.0 * k, pad * k)
	var s: StyleBoxTexture = StyleBoxTexture.new()
	s.texture = t
	# The corners keep their texture size (1 texel = 1 px); the content clears the iron rim.
	var m: float = float(SKIN_MARGIN.get(name, 12))
	s.set_texture_margin_all(m)
	s.set_content_margin_all(pad * k + m * 0.3)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return s


## Scale for a viewport height and UI size: 1 at 1080 px and 100 %.
static func k_for(view_h: float, ui_scale: float) -> float:
	return view_h / 1080.0 * ui_scale


## Tests: viewport pixels per dp at 100 % (> 0 replaces the screen density; simulates phones / tablets).
static var dp_test: float = 0.0


## Viewport pixels per dp (Android density; 1.5 when the screen reports nothing), at least the reference scale.
static func dp_px(view_h: float, window_h: float, ui_scale: float) -> float:
	if dp_test > 0.0:
		return maxf(dp_test, view_h / 1080.0) * ui_scale
	var dpi: float = float(DisplayServer.screen_get_dpi()) if DisplayServer.get_name() != "headless" else 240.0
	var density: float = (dpi if dpi > 0.0 else 240.0) / 160.0
	var wh: float = window_h if window_h > 1.0 and DisplayServer.get_name() != "headless" else view_h
	return maxf(density * view_h / wh, view_h / 1080.0) * ui_scale


static func _window_h(view_h: float) -> float:
	return float(DisplayServer.window_get_size().y) if DisplayServer.get_name() != "headless" else view_h


## Touch size (px) for a viewport and a UI size.
static func touch_for(view: Vector2, ui_scale: float) -> float:
	return TOUCH_DP * dp_px(view.y, _window_h(view.y), ui_scale)


## Aşama 30 scale model: 100 % = the default layout that fits this screen. base_scale(view) is the largest size
## <= 1 (2.5 % steps) at which the window strip, the tallest window, the dialogue panel and the default in-game
## layout (UiLayout.fits: on screen, no overlaps) fit; the player's 80-120 % multiplies it, capped at max_user(view)
## (the largest step that still fits; the slider stops there). Every UI part (theme fonts, windows, dialogue panel,
## HUD, joystick / buttons / tabs, tracker, notices, damage numbers, loot lines, main menu) reads scale_of_view.
static func fit_scale(view: Vector2, ui_scale: float) -> float:
	var s: float = ui_scale
	while s > 0.4:
		if _fits(view, s):
			return s
		s -= 0.025
	return s


static func _fits(view: Vector2, s: float) -> bool:
	var k: float = k_for(view.y, s)
	var t: float = touch_for(view, s)
	var strip_w: float = 5.0 * t * 2.3 + t * 1.2 + 6.0 * 8.0 * k + 150.0 * k + 28.0 * k
	if strip_w > view.x or t * 1.2 > view.y * 0.16:
		return false
	# Tallest window (Bag: slot buttons + list + info strip; minimum height ~ 5.6 touch + 110 k, measured by
	# test_ui_layout) under the strip, and the dialogue panel content (~ 2 touch) within half the height.
	if 6.8 * t + 150.0 * k > view.y or 1.95 * t + 42.0 * k + 27.0 > view.y * 0.45:
		return false
	return UiLayout.fits(view, s)


static var _fit_cache: Dictionary = {}


static func _cached(key: String, f: Callable) -> float:
	if not _fit_cache.has(key):
		_fit_cache[key] = f.call()
	return _fit_cache[key]


## 100 % size of a screen (the default layout fits).
static func base_scale(view: Vector2) -> float:
	return _cached("b%d:%d:%.2f" % [view.x, view.y, dp_test], func() -> float: return fit_scale(view, 1.0))


## Largest player size step (<= 120 %) that fits this screen (>= 100 %).
static func max_user(view: Vector2) -> float:
	return _cached("m%d:%d:%.2f" % [view.x, view.y, dp_test], func() -> float:
		var b: float = base_scale(view)
		var best: float = 1.0
		for u: float in Settings.UI_SCALES:
			if u > 1.0 and _fits(view, b * u):
				best = u
		return best)


## The player's size for this screen (Settings.ui_scale within 80 % .. max_user): the one number Settings shows.
static func user_scale(view: Vector2) -> float:
	return clampf(Settings.ui_scale, 0.8, max_user(view))


## Effective UI size for a viewport: base_scale × user_scale.
static func scale_of_view(view: Vector2) -> float:
	return base_scale(view) * user_scale(view)


static func scale_of(c: Node) -> float:
	return scale_of_view(c.get_viewport().get_visible_rect().size)


## Current scale of a control's viewport (effective UI size).
static func k_of(c: Control) -> float:
	var v: Vector2 = c.get_viewport().get_visible_rect().size
	return k_for(v.y, scale_of_view(v))


static func touch_of(c: Control) -> float:
	var v: Vector2 = c.get_viewport().get_visible_rect().size
	return touch_for(v, scale_of_view(v))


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
		if st == "focus":
			t.set_stylebox(st, "Button", StyleBoxEmpty.new())
			continue
		var b: StyleBox = frame({"pressed": "button_down", "hover": "button", "disabled": "button_down"}.get(st, "button"), k, 10.0)
		if st == "disabled":
			b.modulate_color = Color(1, 1, 1, 0.6)
		t.set_stylebox(st, "Button", b)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", TEXT)
	t.set_color("font_pressed_color", "Button", TEXT)
	t.set_color("font_focus_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", TEXT_DIM)
	t.set_color("icon_normal_color", "Button", TEXT)
	t.set_font_size("font_size", "Button", font(BODY, k))
	t.set_stylebox("panel", "Panel", frame("panel", k, 10.0))
	t.set_stylebox("panel", "PanelContainer", frame("panel", k, 10.0))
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
