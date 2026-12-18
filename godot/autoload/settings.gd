extends Node
## Settings autoload (Aşama 24): UI size, quality, camera shake, language, FPS display. Stored in
## user://settings.json (not in save slots). Changes emit `changed`; quality applies on the next world load.

signal changed
## Aşama 30: the player's UI layout changed (editor); UI nodes re-place their elements.
signal layout_changed

const PATH: String = "user://settings.json"
const UI_SCALES: Array[float] = [0.8, 0.85, 0.9, 0.95, 1.0, 1.05, 1.1, 1.15, 1.2]
## Aşama 30: UI editor layouts, per view size ("WxH" -> {element id: {"c": [fx, fy], "s": scale}}); device only.
const LAYOUT_PATH: String = "user://ui_layout.json"

var ui_scale: float = 1.0
## Debug runs (--ui-scale): the size used now; the file keeps the player's own value (< 0 = no override).
var _saved_ui_scale: float = -1.0
## Görev 09: graphics tier 0 Minimum, 1 Low, 2 Medium, 3 High, 4 Ultra (Graphics.TIERS); gfx_custom = Custom (the tier
## plus gfx overrides). Old files (quality 0/1/2 Low/Medium/High) map to 1/2/3; no file = Graphics.auto_tier().
var quality: int = 2
var gfx_custom: bool = false
var gfx: Dictionary = {}
var shake: bool = true
var lang: String = "en"
var show_fps: bool = false
## Opening story seen once (TS save introSeen; Aşama 26): a new game shows it until then, Settings replays it.
var intro_seen: bool = false
var layouts: Dictionary = {}
## Bumped on every layout change (UiLayout cache key).
var layout_rev: int = 0


func _ready() -> void:
	load_file()
	apply()


func load_file() -> void:
	_load_layouts()
	if not FileAccess.file_exists(PATH):
		quality = Graphics.auto_tier()
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not d is Dictionary:
		quality = Graphics.auto_tier()
		return
	from_dict(d)


## Görev 09: settings from a file dictionary (old files: quality 0/1/2 -> tiers 1/2/3; graphics tier + Custom).
func from_dict(s: Dictionary) -> void:
	ui_scale = clampf(float(s.get("uiScale", ui_scale)), 0.8, 1.2)
	if s.has("tier"):
		quality = clampi(int(s["tier"]), 0, Graphics.TIERS.size() - 1)
	elif s.has("quality"):
		quality = Graphics.from_legacy(int(s["quality"]))
	else:
		quality = Graphics.auto_tier()
	gfx_custom = bool(s.get("gfxCustom", false))
	gfx = {}
	var g: Variant = s.get("gfx", {})
	if g is Dictionary and gfx_custom:
		var base: Dictionary = Graphics.preset(quality)
		for k: String in g:
			if base.has(k):
				gfx[k] = g[k]
	gfx_custom = not gfx.is_empty()
	shake = bool(s.get("shake", shake))
	lang = str(s.get("lang", lang))
	show_fps = bool(s.get("showFps", show_fps))
	intro_seen = bool(s.get("introSeen", intro_seen))


func to_dict() -> Dictionary:
	return {"uiScale": _saved_ui_scale if _saved_ui_scale > 0.0 else ui_scale, "tier": quality, "gfxCustom": gfx_custom,
		"gfx": gfx if gfx_custom else {}, "shake": shake, "lang": lang, "showFps": show_fps, "introSeen": intro_seen}


## Görev 09: the player-facing graphics values now stored (tier preset + Custom overrides).
func graphics() -> Dictionary:
	return Graphics.effective(quality, gfx if gfx_custom else {})


## A preset: tier values, no overrides.
func set_tier(t: int) -> void:
	quality = clampi(t, 0, Graphics.TIERS.size() - 1)
	gfx_custom = false
	gfx = {}


## One setting by hand: the tier stays the base, the setting becomes an override (Custom); back to the preset value
## drops the override (Custom ends when none is left).
func set_gfx(key: String, v: Variant) -> void:
	var base: Dictionary = Graphics.preset(quality)
	if base.get(key) == v:
		gfx.erase(key)
	else:
		gfx[key] = v
	gfx_custom = not gfx.is_empty()


## Debug: use UI size s for this run without writing it to the settings file.
func override_ui_scale(s: float) -> void:
	if _saved_ui_scale < 0.0:
		_saved_ui_scale = ui_scale
	ui_scale = clampf(s, 0.8, 1.2)


func save_file() -> void:
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_error("settings: cannot write %s (%d)" % [PATH, FileAccess.get_open_error()])
		return
	f.store_string(JSON.stringify(to_dict()))
	f.close()


## Push the values to the systems that read them, store and tell listeners.
func apply() -> void:
	Loc.set_lang(lang)
	CombatFeel.shake_on = shake
	save_file()
	changed.emit()


func _load_layouts() -> void:
	if not FileAccess.file_exists(LAYOUT_PATH):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_PATH))
	if d is Dictionary:
		layouts = d
		layout_rev += 1


static func layout_key(view: Vector2) -> String:
	return "%dx%d" % [roundi(view.x), roundi(view.y)]


## The player's element overrides for a view size ({} = default layout).
func layout_for(view: Vector2) -> Dictionary:
	return layouts.get(layout_key(view), {})


## Replace the layout of a view size; store = write the file (the editor stores on Done / Reset).
func set_layout(view: Vector2, d: Dictionary, store: bool) -> void:
	if d.is_empty():
		layouts.erase(layout_key(view))
	else:
		layouts[layout_key(view)] = d.duplicate(true)
	layout_rev += 1
	if store:
		save_layouts()
	layout_changed.emit()


func save_layouts() -> void:
	var f: FileAccess = FileAccess.open(LAYOUT_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(layouts))
	f.close()
