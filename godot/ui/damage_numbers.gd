class_name DamageNumbers
extends Control
## Floating damage / heal / XP numbers: a fixed pool of Labels (no allocation in play), projected from the world
## position each frame, rising and fading. Reads sim events only. Pause (dt = 0) clears them (FxTimer rule).

const POOL: int = 32
const LIFE: float = 0.9


class Num:
	extends RefCounted
	var pos: Vector3 = Vector3.ZERO
	var t: float = 0.0
	var label: Label


var _cam: Camera3D
var _free: Array[Label] = []
var _live: Array[Num] = []
var _player_id: int = 0
var _font_size: int = 30


func setup(cam: Camera3D, player_id: int) -> void:
	_cam = cam
	_player_id = player_id


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font_size = _size()
	Settings.changed.connect(_refit)
	get_viewport().size_changed.connect(_refit)
	for i: int in POOL:
		var l: Label = Label.new()
		l.visible = false
		l.add_theme_font_size_override("font_size", _font_size)
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
		add_child(l)
		_free.append(l)


## Aşama 28: font proportional to the viewport height times the effective UI size.
func _size() -> int:
	var v: Vector2 = get_viewport().get_visible_rect().size
	return maxi(10, int(minf(v.y * 0.028, 44.0) * UiTheme.scale_of_view(v)))


func _refit() -> void:
	_font_size = _size()
	for l: Node in get_children():
		if l is Label:
			(l as Label).add_theme_font_size_override("font_size", _font_size)


func _spawn(text: String, pos: Vector3, color: Color, scale_k: float) -> void:
	var l: Label
	if _free.is_empty():
		var oldest: Num = _live.pop_front()
		l = oldest.label
	else:
		l = _free.pop_back()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.scale = Vector2.ONE * scale_k
	l.visible = true
	var n: Num = Num.new()
	n.pos = pos
	n.label = l
	_live.append(n)


func on_events(events: Array[Dictionary], world: SimWorld) -> void:
	for ev: Dictionary in events:
		match str(ev["type"]):
			"damage":
				var tgt: SimEntity = world.get_entity(int(ev["target"]))
				var y: float = (tgt.y if tgt != null else 0.0) + 2.2
				var to_golem: bool = int(ev["target"]) == _player_id
				var crit: bool = ev["crit"]
				var col: Color = Color("#ff8a80") if to_golem else (Color("#ffd54a") if crit else Color.WHITE)
				_spawn(str(int(ev["amount"])) + ("!" if crit else ""), Vector3(ev["x"], y, ev["z"]), col, 1.35 if crit else 1.0)
			"heal":
				_spawn("+" + str(int(ev["amount"])), Vector3(ev["x"], 2.6, ev["z"]), Color("#8be08b"), 1.0)
			"xp":
				_spawn(tr("fx.xp") % int(ev["amount"]), Vector3(ev["x"], 3.0, ev["z"]), Color("#f0b04a"), 0.85)


func sync(dt: float) -> void:
	if dt <= 0.0:
		for n: Num in _live:
			n.label.visible = false
			_free.append(n.label)
		_live.clear()
		return
	var i: int = 0
	while i < _live.size():
		var n: Num = _live[i]
		n.t += dt
		if n.t >= LIFE or _cam == null:
			n.label.visible = false
			_free.append(n.label)
			_live.remove_at(i)
			continue
		var p: Vector3 = n.pos + Vector3(0, n.t * 1.4, 0)
		var sp: Vector2 = _cam.unproject_position(p)
		n.label.position = sp - n.label.size * 0.5 * n.label.scale
		n.label.modulate.a = 1.0 - maxf(0.0, (n.t - LIFE * 0.5) / (LIFE * 0.5))
		i += 1
