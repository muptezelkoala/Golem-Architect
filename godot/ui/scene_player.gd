class_name ScenePlayer
extends RefCounted
## Görev 32a scripted scene (data/scenes/<id>.json): { "id", "steps": [ { "type": "line" | "thought" | "camera" | "wait", ... } ] }.
##   line:    "speaker" (loc key), "text" (loc key); waits for a tap (typewriter, DialogWindow.CHARS_PER_S).
##   thought: inner voice, "text" only (no speaker; italic / dim panel style).
##   camera:  "target" ("golem" | "npc:<id>" | [x, z] world units), "zoom" (1 = normal, < 1 closer), "duration" s;
##            eases in/out from the current camera point, so consecutive camera steps make a path.
##   wait:    "duration" s.
## A broken step (unknown type / missing key) is reported (push_error) and dropped; the scene still plays.
## Render only: the scene never pauses the sim, sends no sim command and writes no sim state; NPC positions are read
## from the sim (Sim.world.interactables). The camera override is applied by main.gd (_follow_camera). The UI node is
## ScenePlayer.View (GameUi.play_scene builds it on the shared talk panel style).

signal finished
## A new line / thought step began (the panel rebuilds its text).
signal step_changed

const TYPES: PackedStringArray = ["line", "thought", "camera", "wait"]
const DIR: String = "scenes/"

var id: String = ""
var steps: Array[Dictionary] = []
var index: int = -1
## Characters of the current line shown so far (typewriter).
var shown: float = 0.0
## Camera override (render): active once a camera step began, until the scene ends.
var cam_active: bool = false
var cam_point: Vector2 = Vector2.ZERO
var cam_zoom: float = 1.0
## Target spec -> world x / z (tests swap it; default reads the sim).
var resolver: Callable

var _playing: bool = false
var _t: float = 0.0
var _text: String = ""
var _cam_from: Vector2 = Vector2.ZERO
var _cam_from_zoom: float = 1.0
var _cam_to: Variant = "golem"
var _cam_to_zoom: float = 1.0
var _cam_dur: float = 0.0
var _cam_t: float = 0.0


func _init() -> void:
	resolver = resolve_target


## Steps of data/scenes/<scene_id>.json, validated (empty = missing / no valid step).
static func load_steps(scene_id: String) -> Array[Dictionary]:
	if not FileAccess.file_exists(DataStore.DIR + DIR + scene_id + ".json"):
		push_error("scene: no data/scenes/%s.json" % scene_id)
		return [] as Array[Dictionary]
	return validate(Data.json(DIR + scene_id))


## Valid steps of a scene dictionary; each broken step is reported and skipped (no crash).
static func validate(raw: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var sid: String = str(raw.get("id", "?"))
	var list: Variant = raw.get("steps", null)
	if not list is Array:
		push_error("scene %s: no steps array" % sid)
		return out
	for i: int in (list as Array).size():
		var s: Variant = (list as Array)[i]
		var why: String = _invalid(s)
		if why != "":
			push_error("scene %s step %d skipped: %s" % [sid, i, why])
			continue
		out.append(s as Dictionary)
	return out


## Why a step is broken ("" = valid).
static func _invalid(s: Variant) -> String:
	if not s is Dictionary:
		return "not an object"
	var d: Dictionary = s
	var t: String = str(d.get("type", ""))
	if not t in TYPES:
		return "unknown type '%s'" % t
	match t:
		"line":
			if not d.get("speaker") is String or not d.get("text") is String:
				return "line needs speaker and text"
		"thought":
			if not d.get("text") is String:
				return "thought needs text"
		"camera":
			if not _target_ok(d.get("target")):
				return "camera target must be golem, npc:<id> or [x, z]"
			if not _num(d.get("duration")) or float(d["duration"]) < 0.0:
				return "camera needs duration"
			if d.has("zoom") and (not _num(d["zoom"]) or float(d["zoom"]) <= 0.0):
				return "camera zoom must be > 0"
		"wait":
			if not _num(d.get("duration")) or float(d["duration"]) < 0.0:
				return "wait needs duration"
	return ""


static func _num(v: Variant) -> bool:
	return v is float or v is int


static func _target_ok(v: Variant) -> bool:
	if v is String:
		return v == "golem" or (str(v).begins_with("npc:") and str(v).length() > 4)
	return v is Array and (v as Array).size() == 2 and _num((v as Array)[0]) and _num((v as Array)[1])


## Target spec -> world x / z, read from the sim (golem position, the NPC's spot; an absent NPC = the golem).
static func resolve_target(spec: Variant) -> Vector2:
	if spec is Array:
		return Vector2(float(spec[0]), float(spec[1]))
	var p: SimEntity = Sim.player()
	var golem: Vector2 = Vector2(p.x, p.z) if p != null else Vector2.ZERO
	var s: String = str(spec)
	if s.begins_with("npc:") and Sim.has_world():
		var nid: String = s.substr(4)
		for it: Dictionary in Sim.world.interactables:
			if str(it.get("npc", "")) == nid:
				return Vector2(float(it["wx"]), float(it["wz"]))
	return golem


## Every loc key a scene shows (speakers and texts).
static func text_keys(list: Array[Dictionary]) -> PackedStringArray:
	var out: PackedStringArray = []
	for s: Dictionary in list:
		if s.has("speaker"):
			out.append(str(s["speaker"]))
		if s.has("text"):
			out.append(str(s["text"]))
	return out


## Start a scene by id (false = nothing to play).
func start(scene_id: String) -> bool:
	return start_steps(scene_id, load_steps(scene_id))


func start_steps(scene_id: String, list: Array[Dictionary]) -> bool:
	id = scene_id
	steps = list
	index = -1
	cam_active = false
	cam_zoom = 1.0
	_playing = not steps.is_empty()
	if _playing:
		_next()
	return _playing


func is_playing() -> bool:
	return _playing


func step() -> Dictionary:
	return steps[index] if _playing and index >= 0 and index < steps.size() else {}


func step_type() -> String:
	return str(step().get("type", ""))


## Translated text of the current line / thought.
func text() -> String:
	return _text


func speaker() -> String:
	var s: Dictionary = step()
	return tr(str(s["speaker"])) if s.has("speaker") else ""


## The typewriter is still running.
func typing() -> bool:
	return _playing and step_type() in ["line", "thought"] and shown < float(_text.length())


## Real-time step (the scene runs while the sim keeps ticking).
func update(delta: float) -> void:
	if not _playing:
		return
	if cam_active:
		_cam_t = minf(_cam_t + delta, _cam_dur)
		_apply_cam()
	match step_type():
		"line", "thought":
			shown = minf(shown + delta * DialogWindow.CHARS_PER_S, float(_text.length()))
		"camera", "wait":
			_t += delta
			if _t >= float(step()["duration"]):
				_next()


## A tap: finish the typewriter, else go to the next step (a camera move / wait ends at once).
func advance() -> void:
	if not _playing:
		return
	if typing():
		shown = float(_text.length())
		return
	if step_type() == "camera":
		_cam_t = _cam_dur
		_apply_cam()
	_next()


## End the whole scene now; the camera goes back to the golem.
func skip() -> void:
	if not _playing:
		return
	index = steps.size()
	_finish()


func _next() -> void:
	index += 1
	_t = 0.0
	if index >= steps.size():
		_finish()
		return
	var s: Dictionary = steps[index]
	match str(s["type"]):
		"line", "thought":
			_text = tr(str(s["text"]))
			shown = 0.0
			step_changed.emit()
		"camera":
			_cam_from = cam_point if cam_active else resolver.call("golem")
			_cam_from_zoom = cam_zoom if cam_active else 1.0
			_cam_to = s["target"]
			_cam_to_zoom = float(s.get("zoom", 1.0))
			_cam_dur = float(s["duration"])
			_cam_t = 0.0
			cam_active = true
			_apply_cam()
			if _cam_dur <= 0.0:
				_next()


func _apply_cam() -> void:
	var u: float = 1.0 if _cam_dur <= 0.0 else clampf(_cam_t / _cam_dur, 0.0, 1.0)
	var e: float = u * u * (3.0 - 2.0 * u)
	cam_point = _cam_from.lerp(resolver.call(_cam_to), e)
	cam_zoom = lerpf(_cam_from_zoom, _cam_to_zoom, e)


func _finish() -> void:
	_playing = false
	cam_active = false
	cam_zoom = 1.0
	_text = ""
	finished.emit()


## Scene UI: the line / thought inside the shared bottom talk panel (GameUi.talk_panel), "Skip" top right; a tap
## anywhere advances. Reads the player each frame (typewriter).
class View:
	extends Control

	var player: ScenePlayer
	var ui: GameUi
	var _speaker: Label
	var _text: Label
	var _talk: PanelContainer
	var _font_plain: FontVariation
	var _font_thought: FontVariation

	func _init(p_ui: GameUi, p_player: ScenePlayer) -> void:
		ui = p_ui
		player = p_player
		name = "ScenePanel"
		mouse_filter = Control.MOUSE_FILTER_STOP

	func build() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var k: float = ui.k
		var touch: float = ui.touch
		_talk = ui.talk_panel(self)
		var col: VBoxContainer = VBoxContainer.new()
		col.name = "Scene"
		col.add_theme_constant_override("separation", int(8.0 * k))
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_speaker = UiTheme.label("", UiTheme.TITLE * 1.35, k, UiTheme.ACCENT)
		_speaker.name = "Speaker"
		col.add_child(_speaker)
		_text = UiTheme.label("", UiTheme.BODY * 1.5, k)
		_text.name = "Text"
		_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		col.add_child(_text)
		var base: Font = _text.get_theme_font("font")
		_font_plain = FontVariation.new()
		_font_plain.base_font = base
		# Inner voice: slanted (italic) text.
		_font_thought = FontVariation.new()
		_font_thought.base_font = base
		_font_thought.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.2, 1), Vector2.ZERO)
		_talk.add_child(col)
		var skip_b: Button = UiKit.button(tr("scene.skip"), k, touch, player.skip, touch * 2.0)
		skip_b.name = "Skip"
		skip_b.custom_minimum_size = Vector2(maxf(touch * 2.0, skip_b.custom_minimum_size.x), touch)
		skip_b.size = skip_b.custom_minimum_size
		var pad: float = 14.0 * k
		skip_b.position = Vector2(size.x - skip_b.size.x - pad, UiLayout.top_inset(size) + pad)
		add_child(skip_b)
		player.step_changed.connect(_refresh)
		_refresh()

	func _refresh() -> void:
		var st: String = player.step_type()
		var thought: bool = st == "thought"
		_talk.visible = st in ["line", "thought"]
		_speaker.visible = not thought
		_speaker.text = player.speaker()
		_text.text = player.text()
		# Inner voice: dim, italic (slanted) text, no speaker.
		_text.add_theme_color_override("font_color", UiTheme.TEXT_DIM if thought else UiTheme.TEXT)
		_text.add_theme_font_override("font", _font_thought if thought else _font_plain)
		ui.fit_talk(_talk)
		_sync_text()

	func _process(_delta: float) -> void:
		if player.is_playing():
			if _talk.visible != (player.step_type() in ["line", "thought"]):
				_refresh()
			_sync_text()

	func _sync_text() -> void:
		var n: int = player.text().length()
		if n <= 0 or player.shown >= float(n):
			_text.visible_ratio = 1.0
		else:
			_text.visible_characters = int(player.shown)

	func _gui_input(ev: InputEvent) -> void:
		if (ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed) or (ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed):
			accept_event()
			player.advance()
