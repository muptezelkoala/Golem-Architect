class_name Notice
extends Control
## Village / quest announcements (Aşama 25): one centered line at a time (queued, 3 s each), plus the small quest
## tracker (two lines, top right under the pause button). Fed sim events by main.gd; texts through tr().

const LIFE: float = 3.0
const FADE: float = 0.6

var _label: Label
var _tracker: Array[Label] = []
var _queue: Array[String] = []
var _t: float = 0.0
## Last line shown (tests).
var last_text: String = ""
var _tracker_key: String = ""
var _scale: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 24)
	_label.add_theme_color_override("font_color", Color("#f0e6c8"))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_label.add_theme_constant_override("outline_size", 6)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.visible = false
	add_child(_label)
	for i: int in 2:
		var l: Label = Label.new()
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_color_override("font_color", Color("#e8e4dc"))
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("outline_size", 4)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(l)
		_tracker.append(l)


## Lays out the line and the tracker (Aşama 30: tracker = UiLayout element "tracker", sizes from the table).
func place(view: Vector2) -> void:
	var it: UiLayout.Item = UiLayout.item(view, "tracker")
	var su: float = UiLayout.base_u(view) * UiTheme.scale_of_view(view)
	var lf: float = UiLayout._f("tracker.font", 1.4) * it.unit()
	var nf: float = UiLayout._f("notice.font", 2.2) * su
	var key: float = lf * 1000.0 + nf
	if not is_equal_approx(key, _scale):
		_scale = key
		_label.add_theme_font_size_override("font_size", int(roundf(nf)))
		for l: Label in _tracker:
			l.add_theme_font_size_override("font_size", int(roundf(lf)))
	_label.size = Vector2(view.x, nf * 1.7)
	_label.position = Vector2(0, view.y * UiLayout._f("notice.y", 0.16))
	var lh: float = it.rect.size.y / float(maxi(1, _tracker.size()))
	var right: bool = it.center().x > view.x * 0.5
	for i: int in _tracker.size():
		_tracker[i].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
		_tracker[i].size = Vector2(it.rect.size.x, lh)
		_tracker[i].position = Vector2(it.rect.position.x, it.rect.position.y + lh * float(i))


## Tracker label font size (tests).
func tracker_font() -> int:
	return _tracker[0].get_theme_font_size("font_size")


## Announcement font size (tests).
func notice_font() -> int:
	return _label.get_theme_font_size("font_size")


func push(text: String) -> void:
	if text != "" and not _queue.has(text):
		_queue.append(text)


func tick(dt: float) -> void:
	if _label.visible:
		_t += dt
		_label.modulate.a = clampf((LIFE - _t) / FADE, 0.0, 1.0)
		if _t >= LIFE:
			_label.visible = false
	if not _label.visible and not _queue.is_empty():
		last_text = _queue.pop_front()
		_label.text = last_text
		_label.modulate.a = 1.0
		_label.visible = true
		_t = 0.0


## Quest tracker: up to two active quests, "Name · objective have/need" or "Name · talk to NPC".
func set_quests(w: SimWorld, p: SimEntity) -> void:
	var lines: PackedStringArray = PackedStringArray()
	var cols: Array[Color] = []
	var lst: Dictionary = QuestSys.list(w, p)
	for q: Dictionary in lst["active"]:
		if lines.size() >= 2:
			break
		var id: String = str(q["id"])
		if q["status"] == "ready":
			var who: Variant = q["turn_in"]
			lines.append("%s · %s" % [tr("quest." + id), tr("quests.hand_to") % tr("npc." + str(who))])
			cols.append(Color("#9fd8ff"))
			continue
		var o: Dictionary = {}
		for ob: Dictionary in q["objectives"]:
			if not bool(ob["done"]):
				o = ob
				break
		var txt: String = tr("quest." + id)
		if not o.is_empty():
			var name: String = tr(str(o["key"])) if not o.has("mat") else tr("obj.deliver") % tr("material." + str(o["mat"]))
			txt += " · %s %d/%d" % [name, int(o["have"]), int(o["need"])]
		lines.append(txt)
		cols.append(Color("#e8e4dc"))
	var key: String = "|".join(lines)
	if key == _tracker_key:
		return
	_tracker_key = key
	for i: int in _tracker.size():
		_tracker[i].text = lines[i] if i < lines.size() else ""
		_tracker[i].add_theme_color_override("font_color", cols[i] if i < cols.size() else Color.WHITE)
