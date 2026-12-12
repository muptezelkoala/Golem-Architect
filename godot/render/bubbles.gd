class_name Bubbles
extends Node3D
## Speech bubbles (Aşama 25, data/bubbles.json; English lines bubble.<kind>.<i>). One bubble at a time. First sight:
## each speaker (villager or NPC) says one line per village state the first time the golem comes within the state's
## radius (invaded: help from helpRadius, later states: thanks / repairing / repaired from thanksRadius); the flags
## are saved. Ambient: rare, global cooldown (>= 240 s), only near a person (<= radius u), never while a window
## is open. Render only: reads the sim, owns no state beyond the saved flags (Save.bubbles).

const KINDS: Dictionary = {"invaded": "help", "cleared": "thanks", "repairing": "repairing", "repaired": "repaired"}

var _label: Label3D
var _life: float = 0.0
var _ambient_t: float = 0.0
var _queue: Array[Dictionary] = []
var _anchor: Vector3 = Vector3.ZERO
## Text shown last (tests).
var last_text: String = ""
var shown_count: int = 0


func _ready() -> void:
	_label = Label3D.new()
	_label.font_size = 46
	_label.pixel_size = 0.0052
	_label.outline_size = 16
	_label.modulate = Color("#f4ecd6")
	_label.outline_modulate = Color(0.05, 0.04, 0.03, 0.95)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.width = 520.0
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.visible = false
	add_child(_label)


static func line_index(seed_v: int, n: int) -> int:
	var h: int = (seed_v * 73856093) ^ 0x2c1b3c6d
	h = (h ^ (h >> 15)) & 0x7fffffff
	return h % maxi(1, n)


## Speaker anchors: villagers (their house door while they are indoors) and the NPCs present.
func _speakers(w: SimWorld, vv: VillageView) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var vd: Dictionary = w.data.village
	for f: VillageView.Fig in vv.figs:
		if f.npc == "":
			var e: Dictionary = vd["villagers"]["list"][f.index]
			var pos: Vector3 = f.pos
			if not f.shown:
				var door: Vector2 = vv._door(vd, int(e["house"]))
				pos = Vector3(float(vd["x"]) + door.x, 0.0, float(vd["z"]) + door.y)
			out.append({"id": "v%d" % f.index, "pos": pos, "shown": f.shown, "idx": f.index})
		elif f.shown:
			out.append({"id": f.npc, "pos": f.pos, "shown": true, "idx": 20 + out.size()})
	return out


func sync(w: SimWorld, dt: float, vv: VillageView, player: SimEntity, window_open: bool) -> void:
	if window_open or w.villages.is_empty():
		_label.visible = false
		return
	var cfg: Dictionary = w.data.bubbles
	if _label.visible:
		_life -= dt
		if _life <= 0.0:
			_label.visible = false
		else:
			_label.global_position = _anchor + Vector3(0, 2.4, 0)
			_label.modulate.a = clampf(_life / 0.5, 0.0, 1.0)
	_ambient_t += dt
	if _label.visible:
		return
	var state: String = w.villages[0].state
	var kind: String = str(KINDS[state])
	var radius: float = float(cfg["helpRadius"]) if state == "invaded" else float(cfg["thanksRadius"])
	var sp: Array[Dictionary] = _speakers(w, vv)
	var lines: Array = cfg["lines"][kind]
	# First sight (one per state and speaker).
	for s: Dictionary in sp:
		var key: String = "%s:%s" % [s["id"], state]
		if Save.bubbles.has(key):
			continue
		if state == "invaded" and not str(s["id"]).begins_with("v"):
			continue # indoors the villagers call for help; the elder waits at the gate
		var pos: Vector3 = s["pos"]
		if Vector2(pos.x - player.x, pos.z - player.z).length() > radius:
			continue
		Save.bubbles[key] = true
		_say("bubble.%s.%d" % [kind, line_index(int(s["idx"]) * 7 + VillageSys.idx(state), lines.size())], pos, float(cfg["showSec"]))
		return
	# Ambient (rare).
	var amb: Dictionary = cfg["ambient"]
	if _ambient_t < float(amb["cooldownSec"]) or state == "invaded":
		return
	var best: Dictionary = {}
	var bd: float = float(amb["radius"])
	for s: Dictionary in sp:
		if not bool(s["shown"]):
			continue
		var p2: Vector3 = s["pos"]
		var d: float = Vector2(p2.x - player.x, p2.z - player.z).length()
		if d <= bd:
			bd = d
			best = s
	if not best.is_empty():
		_ambient_t = 0.0
		var al: Array = cfg["lines"]["ambient"]
		_say("bubble.ambient.%d" % line_index(w.tick / 30 + int(best["idx"]), al.size()), best["pos"], float(amb["showSec"]))


func _say(key: String, at: Vector3, sec: float) -> void:
	last_text = tr(key)
	shown_count += 1
	_label.text = last_text
	_anchor = at
	_anchor.y = Sim.gen.terrain.height_at(at.x, at.z)
	_label.global_position = _anchor + Vector3(0, 2.4, 0)
	_label.modulate.a = 1.0
	_life = sec
	_label.visible = true
