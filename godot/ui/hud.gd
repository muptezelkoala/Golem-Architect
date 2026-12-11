class_name Hud
extends Control
## Top-left HUD: level badge, HP bar with the XP bar directly under it (same size, orange fill, white text),
## inventory place counter ("Slots N/100"), pending loot ("Pending: N", Aşama 23.7). Death fade + line. Drawn in one Control (_draw); fed a HudState
## snapshot by main.gd (no sim access). All text through tr().

class HudState:
	extends RefCounted
	var hp: float = 1.0
	var max_hp: float = 1.0
	var xp: float = 0.0
	var xp_next: float = 1.0
	var level: int = 1
	var slots_used: int = 0
	var slots_max: int = 100
	var gold: int = 0
	## Pending loot items (lootMode direct, Aşama 23.7); shown only when > 0.
	var pending: int = 0
	var pending_full: bool = false
	## 0..1 black death fade.
	var fade: float = 0.0


const CAPTION_FRAC: float = 0.09

var state: HudState = HudState.new()
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var r: Rect2 = get_viewport().get_visible_rect()
	position = r.position
	size = r.size
	queue_redraw()


func set_state(s: HudState) -> void:
	state = s
	queue_redraw()


## Top inset in viewport pixels: the display safe area; in window mode (window smaller than the screen) at least
## CAPTION_FRAC of the height: Samsung pop-up (freeform) windows draw their caption bar over the top ~9 % of the
## app and Godot does not see it (safe area = whole window, Aşama 23 device check). Fullscreen: safe area only.
func top_inset() -> float:
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win: Vector2i = DisplayServer.window_get_size()
	var top: float = 0.0
	if win.y > 0 and safe.size.y > 0:
		top = clampf(float(safe.position.y - DisplayServer.window_get_position().y), 0.0, float(win.y) * 0.2) * size.y / float(win.y)
	return maxf(top, size.y * CAPTION_FRAC) if is_windowed(win, DisplayServer.screen_get_size()) else top


## Window mode: the window is smaller than the screen on either axis (orientation-independent).
static func is_windowed(win: Vector2i, screen: Vector2i) -> bool:
	if win.x <= 0 or win.y <= 0 or screen.x <= 0 or screen.y <= 0:
		return false
	return maxi(win.x, win.y) < maxi(screen.x, screen.y) or mini(win.x, win.y) < mini(screen.x, screen.y)


## Bar rects in local pixels (tests / smoke).
func hp_rect() -> Rect2:
	var u: float = _unit()
	return Rect2(Vector2(u * 6.2, top_inset() + u * 1.4), Vector2(u * 26.0, u * 2.4))


func xp_rect() -> Rect2:
	var r: Rect2 = hp_rect()
	return Rect2(r.position + Vector2(0, r.size.y), r.size)


## Baseline of the "Pending: N" line (under the slots line); the loot toast starts below it.
func pending_pos() -> Vector2:
	var u: float = _unit()
	return Vector2(hp_rect().position.x, xp_rect().end.y + u * 3.5)


func _unit() -> float:
	return clampf(size.y / 100.0, 8.0, 16.0)


func _draw() -> void:
	var u: float = _unit()
	var line: Color = Color(0.18, 0.24, 0.3, 0.7)
	var hp: Rect2 = hp_rect()
	var xr: Rect2 = xp_rect()
	var fs: int = int(hp.size.y * 0.72)
	# HP
	draw_rect(hp, Color(0.16, 0.18, 0.22, 0.75))
	var hf: float = clampf(state.hp / maxf(1.0, state.max_hp), 0.0, 1.0)
	draw_rect(Rect2(hp.position, Vector2(hp.size.x * hf, hp.size.y)), Color("#d9534f"))
	_text_center(hp, tr("hud.hp") % [int(state.hp), int(state.max_hp)], fs)
	# XP: directly under the HP bar, same size, orange fill, white text.
	draw_rect(xr, Color(0.16, 0.18, 0.22, 0.75))
	var xf: float = 0.0 if is_inf(state.xp_next) else clampf(state.xp / maxf(1.0, state.xp_next), 0.0, 1.0)
	draw_rect(Rect2(xr.position, Vector2(xr.size.x * xf, xr.size.y)), Color("#f0932b"))
	var xt: String = tr("hud.xp_max") if is_inf(state.xp_next) else tr("hud.xp") % [int(state.xp), int(state.xp_next)]
	_text_center(xr, xt, fs)
	draw_rect(Rect2(hp.position, Vector2(hp.size.x, hp.size.y * 2.0)), line, false, 2.0)
	# Level badge, left of the bars.
	var c: Vector2 = Vector2(u * 3.2, hp.position.y + hp.size.y)
	draw_circle(c, u * 2.6, Color("#3c4652"))
	draw_arc(c, u * 2.6, 0.0, TAU, 32, Color(1, 1, 1, 0.9), 2.5, true)
	var lv: String = str(state.level)
	var lfs: int = int(u * 2.2)
	var lw: float = _font.get_string_size(lv, HORIZONTAL_ALIGNMENT_CENTER, -1, lfs).x
	draw_string(_font, c + Vector2(-lw * 0.5, lfs * 0.36), lv, HORIZONTAL_ALIGNMENT_CENTER, -1, lfs, Color.WHITE)
	var tag: String = tr("hud.level_tag")
	var tfs: int = int(u * 0.95)
	var tw: float = _font.get_string_size(tag, HORIZONTAL_ALIGNMENT_CENTER, -1, tfs).x
	draw_string(_font, c + Vector2(-tw * 0.5, -u * 1.25), tag, HORIZONTAL_ALIGNMENT_CENTER, -1, tfs, Color(1, 1, 1, 0.85))
	# Inventory places under the bars.
	# Gold is not on the HUD (Aşama 23.8; shown in the bag from Aşama 24).
	var info: String = tr("hud.slots") % [state.slots_used, state.slots_max]
	# Light text + dark outline: readable on the dark S3 lighting sets (was dark grey for the bright TS meadow).
	draw_string_outline(_font, Vector2(hp.position.x, xr.end.y + u * 1.6), info, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 1.6), 4, Color(0, 0, 0, 0.55))
	draw_string(_font, Vector2(hp.position.x, xr.end.y + u * 1.6), info, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 1.6), Color("#d2d6dc"))
	if state.pending > 0:
		var pc: Color = Color("#e0504a") if state.pending_full else Color("#d8a040")
		draw_string_outline(_font, pending_pos(), tr("hud.pending") % state.pending, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 1.5), 4, Color(0, 0, 0, 0.5))
		draw_string(_font, pending_pos(), tr("hud.pending") % state.pending, HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 1.5), pc)
	if state.fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, state.fade))
		if state.fade > 0.6:
			var msg: String = tr("death.text")
			var mfs: int = int(u * 2.0)
			var mw: float = _font.get_string_size(msg, HORIZONTAL_ALIGNMENT_CENTER, -1, mfs).x
			draw_string(_font, Vector2((size.x - mw) * 0.5, size.y * 0.5), msg, HORIZONTAL_ALIGNMENT_CENTER, -1, mfs, Color(1, 1, 1, (state.fade - 0.6) / 0.4))


func _text_center(r: Rect2, s: String, fs: int) -> void:
	var w: float = _font.get_string_size(s, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
	draw_string_outline(_font, r.position + Vector2((r.size.x - w) * 0.5, r.size.y * 0.5 + fs * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0, 0, 0, 0.45))
	draw_string(_font, r.position + Vector2((r.size.x - w) * 0.5, r.size.y * 0.5 + fs * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
