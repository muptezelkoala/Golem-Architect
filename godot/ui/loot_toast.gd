class_name LootToast
extends Control
## Loot notification (Aşama 23.7, lootMode direct): small, short-lived text lines, no icon: "+2 Bone"; a limb shows
## its name in its rarity color; queued loot "(pending)", a full queue "lost" in red. Lines for the same item
## merge (count adds up, timer restarts). Fixed pool of Labels, fed sim events by main.gd (no sim access).

const LINES: int = 5
const LIFE: float = 2.2
const FADE: float = 0.5

class Line:
	extends RefCounted
	var key: String = ""
	var count: int = 0
	var t: float = 0.0
	var label: Label


var shown: int = 0
var last_text: String = ""
var _lines: Array[Line] = []
var _names: Dictionary = {}
var _colors: Dictionary = {}
var _rarity: Dictionary = {}
var _rarity_color: Dictionary = {}
var _base: Color = Color("#e8e4dc")
var _smoke: bool = Engine.has_meta("golem_args") and "--smoke" in (Engine.get_meta("golem_args") as PackedStringArray)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cfg: Dictionary = Data.json("art/view").get("lootToast", {})
	_rarity_color = cfg.get("rarity", {})
	for l: Dictionary in Data.json("limbs")["items"]:
		_names[l["id"]] = "limb." + str(l["id"])
		_rarity[l["id"]] = str(l["rarity"])
	for i: int in LINES:
		var ln: Line = Line.new()
		ln.label = Label.new()
		ln.label.add_theme_font_size_override("font_size", int(cfg.get("fontSize", 22)))
		ln.label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		ln.label.add_theme_constant_override("outline_size", 5)
		ln.label.add_theme_color_override("font_color", Color.WHITE)
		ln.label.visible = false
		add_child(ln.label)
		_lines.append(ln)


var _fs: int = -1


## Position: under the HUD info line (left), lines stack downward.
func place(at: Vector2, line_h: float) -> void:
	# Aşama 28: font follows the HUD line height (screen height x effective UI size).
	var fs: int = maxi(9, int(roundf(line_h * 0.64)))
	for i: int in _lines.size():
		_lines[i].label.position = at + Vector2(0, line_h * float(i))
		if fs != _fs:
			_lines[i].label.add_theme_font_size_override("font_size", fs)
	_fs = fs


func on_events(events: Array[Dictionary], player_id: int) -> void:
	for ev: Dictionary in events:
		var t: String = ev["type"]
		if (t == "lootGain" or t == "lootPending" or t == "lootLost") and int(ev["id"]) == player_id:
			# Moving queued loot in is not news (it was announced when it dropped).
			if t == "lootGain" and str(ev.get("from", "")) == "pending":
				continue
			_add(t, str(ev["material"]), int(ev["count"]))


func _add(kind: String, id: String, n: int) -> void:
	var key: String = kind + ":" + id
	var ln: Line = null
	for l: Line in _lines:
		if l.key == key and l.t < LIFE:
			ln = l
	if ln == null:
		ln = _lines[0]
		for l: Line in _lines:
			if l.t >= LIFE or l.key == "":
				ln = l
				break
			if l.t > ln.t:
				ln = l
		ln.key = key
		ln.count = 0
	ln.count += n
	ln.t = 0.0
	var name: String = tr(_names[id]) if _names.has(id) else tr("material." + id)
	var text: String = tr("loot.gain_line") % [ln.count, name]
	var col: Color = _base
	if _rarity.has(id):
		col = Color(str(_rarity_color.get(_rarity[id], "#e8e4dc")))
	if kind == "lootPending":
		text = tr("loot.pending_line") % [ln.count, name]
		col = col.darkened(0.25)
	elif kind == "lootLost":
		text = tr("loot.lost_line") % [ln.count, name]
		col = Color("#e0504a")
	ln.label.text = text
	ln.label.self_modulate = col  # Görev 12: tint, not a theme override per line
	ln.label.visible = true
	shown += 1
	last_text = text
	# Görev 12: the log line only for the device smoke probe (a logcat write per loot line, in the mass-kill frame)
	if OS.is_debug_build() and _smoke:
		print("GOLEM_LOOT ", text)


## Render dt (0 while paused keeps lines as they are).
func tick(dt: float) -> void:
	for l: Line in _lines:
		if not l.label.visible:
			continue
		l.t += dt
		if l.t >= LIFE:
			l.label.visible = false
			l.key = ""
			continue
		l.label.modulate.a = clampf((LIFE - l.t) / FADE, 0.0, 1.0)
