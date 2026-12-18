class_name DamageNumbers
extends Control
## Floating damage / heal / XP numbers: a fixed pool of Labels (no allocation in play), projected from the world
## position each frame, rising and fading. Reads sim events only. Pause (dt = 0) clears them (FxTimer rule).
## Aşama 29: small, one number per target (hits on the same target within MERGE s add up into the live number),
## "+XP" separate, plain and merged too, beside the golem's head (never stacked on the damage numbers).

const POOL: int = 32
const LIFE: float = 0.9
const MERGE: float = 0.45
const XP_KEY: int = -2


class Num:
	extends RefCounted
	var pos: Vector3 = Vector3.ZERO
	var t: float = 0.0
	var label: Label
	var key: int = -1
	var amount: int = 0
	var crit: bool = false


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
		l.add_theme_constant_override("outline_size", 4)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		# Görev 12: white text tinted by self_modulate per number (a theme override per hit re-themed the label)
		l.add_theme_color_override("font_color", Color.WHITE)
		add_child(l)
		_free.append(l)


## Aşama 28: font proportional to the viewport height times the effective UI size.
func _size() -> int:
	return font_for(get_viewport().get_visible_rect().size)


static func font_for(v: Vector2) -> int:
	return maxi(8, int(minf(v.y * 0.021, 32.0) * UiTheme.scale_of_view(v)))


func _refit() -> void:
	_font_size = _size()
	for l: Node in get_children():
		if l is Label:
			(l as Label).add_theme_font_size_override("font_size", _font_size)


## Adds to the live number of this key (target id / XP_KEY) when it is younger than MERGE, else spawns one.
func _merge(key: int, amount: int, crit: bool, pos: Vector3, color: Color, fmt: String) -> void:
	for n: Num in _live:
		if n.key == key and n.t < MERGE:
			n.amount += amount
			n.crit = n.crit or crit
			n.t = minf(n.t, 0.12)
			n.label.text = fmt % n.amount + ("!" if n.crit else "")
			if crit:
				n.label.self_modulate = color
				n.label.scale = Vector2.ONE * 1.2
			return
	_spawn(fmt % amount + ("!" if crit else ""), pos, color, 1.2 if crit else 1.0)
	var nn: Num = _live[_live.size() - 1]
	nn.key = key
	nn.amount = amount
	nn.crit = crit


func _spawn(text: String, pos: Vector3, color: Color, scale_k: float) -> void:
	var l: Label
	if _free.is_empty():
		var oldest: Num = _live.pop_front()
		l = oldest.label
	else:
		l = _free.pop_back()
	l.text = text
	l.self_modulate = color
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
				var col: Color = Color("#e08a80") if to_golem else (Color("#f2cf5e") if crit else Color("#ece6da"))
				_merge(int(ev["target"]), int(ev["amount"]), crit, Vector3(ev["x"], y, ev["z"]), col, "%d")
			"heal":
				_merge(-3, int(ev["amount"]), false, Vector3(ev["x"], 2.6, ev["z"]), Color("#8be08b"), "+%d")
			"xp":
				# beside the golem's head (the event sits on the dead enemy), plain, merged
				var pl: SimEntity = world.get_entity(_player_id)
				var at: Vector3 = Vector3(pl.x, pl.y + 3.1, pl.z) if pl != null else Vector3(ev["x"], 3.0, ev["z"])
				_merge(XP_KEY, int(ev["amount"]), false, at + Vector3(0.9, 0, -0.9), Color("#cdb68c"), tr("fx.xp"))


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
