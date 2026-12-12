class_name DialogWindow
extends HBoxContainer
## Dialogue (Aşama 25; Aşama 27: in-world talk panel at the bottom of the screen, GameUi._build_dialog): speaker
## name and the text on the left (typewriter, CHARS_PER_S; a tap finishes it), choices as touch-size buttons on the
## right (dialogs.json, texts from the loc table dlg.<dialog>.<node>[.c<i>]). Choices run their actions as sim
## commands (quests, flags); "open" actions switch to the NPC's window (forge / trade / training, full screen). The
## current node lives in GameUi (rebuilds).

const CHARS_PER_S: float = 55.0

var ui: GameUi
var _text: Label
var _shown: float = 0.0


func _init(p_ui: GameUi) -> void:
	ui = p_ui


func build() -> void:
	var k: float = ui.k
	var p: SimEntity = Sim.player()
	var w: SimWorld = Sim.world
	var n: Dictionary = w.data.npcs_by_id.get(ui.npc_id, {})
	var d: Dictionary = w.data.dialogs.get(str(n.get("dialog", "")), {})
	if d.is_empty():
		ui.close()
		return
	var res: Dictionary = DialogOps.resolve(w, p, d, ui.dlg_node if ui.dlg_node != "" else str(d["start"]))
	if res.is_empty():
		ui.close()
		return
	var node: Dictionary = res["node"]
	var nid: String = str(res["id"])
	ui.dlg_node = nid
	add_theme_constant_override("separation", int(18.0 * k))
	var col: VBoxContainer = VBoxContainer.new()
	col.name = "Dialog"
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_stretch_ratio = 1.7
	col.add_theme_constant_override("separation", int(8.0 * k))
	var name_l: Label = UiTheme.label(tr("npc." + ui.npc_id), UiTheme.TITLE * 1.35, k, UiTheme.ACCENT)
	name_l.name = "Speaker"
	col.add_child(name_l)
	var rule: ColorRect = ColorRect.new()
	rule.color = Color(UiTheme.COPPER, 0.55)
	rule.custom_minimum_size = Vector2(0, maxf(1.0, 2.0 * k))
	col.add_child(rule)
	var scroll: ScrollContainer = UiKit.scroll(VBoxContainer.new())
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var inner: VBoxContainer = scroll.get_child(0)
	var text: Label = UiTheme.label(tr("dlg.%s.%s" % [d["id"], nid]), UiTheme.BODY * 1.5, k)
	text.name = "Text"
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	text.visible_ratio = 0.0
	_text = text
	_shown = 0.0
	inner.add_child(text)
	if node.has("missing"):
		inner.add_child(_missing(str(node["missing"]["quest"]), k, p))
	col.add_child(scroll)
	add_child(col)
	var right: VBoxContainer = VBoxContainer.new()
	right.name = "Choices"
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", int(8.0 * k))
	for vc: Dictionary in DialogOps.visible_choices(w, p, node):
		var i: int = int(vc["index"])
		var b: Button = UiKit.button(tr("dlg.%s.%s.c%d" % [d["id"], nid, i]), k, ui.touch, _pick.bind(node, i), 0.0)
		b.name = "Choice%d" % i
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", UiTheme.font(UiTheme.BODY * 1.35, k))
		right.add_child(b)
	add_child(right)


## Typewriter: characters appear at CHARS_PER_S (real time; the sim is paused).
func _process(delta: float) -> void:
	if _text == null or _text.visible_ratio >= 1.0:
		return
	_shown += delta * CHARS_PER_S
	var n: int = _text.get_total_character_count()
	if n <= 0 or _shown >= float(n):
		_text.visible_ratio = 1.0
	else:
		_text.visible_characters = int(_shown)


## Show the whole text at once (a tap on the screen).
func finish() -> void:
	if _text != null:
		_text.visible_ratio = 1.0


func typing() -> bool:
	return _text != null and _text.visible_ratio < 1.0


## Remaining delivery of a quest: "Wood 7/10" lines.
func _missing(quest: String, k: float, p: SimEntity) -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	var def: Dictionary = Sim.data.quests_by_id.get(quest, {})
	v.add_child(UiTheme.label(tr("dlg.missing"), UiTheme.LABEL, k, UiTheme.TEXT_DIM))
	for o: Dictionary in def.get("objectives", []):
		if o["type"] != "deliver":
			continue
		for m: String in o["materials"]:
			var have: int = mini(int(p.materials.get(m, 0)), int(o["materials"][m]))
			v.add_child(UiTheme.label("%s  %d/%d" % [tr("material." + m), have, int(o["materials"][m])], UiTheme.BODY, k, UiTheme.TEXT if have >= int(o["materials"][m]) else UiTheme.GOLD))
			# Where it comes from (TS hints sourceLine, Aşama 26).
			if have < int(o["materials"][m]):
				var src: Label = UiTheme.label("   " + Hints.source_line(Sim.data, m), UiTheme.LABEL, k, UiTheme.TEXT_DIM)
				src.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				v.add_child(src)
	return v


func _pick(node: Dictionary, i: int) -> void:
	var c: Dictionary = (node["choices"] as Array)[i]
	var open: String = ""
	for a: Dictionary in c.get("actions", []):
		if a.has("open"):
			open = str(a["open"])
		else:
			Sim.command_now({"type": "Dialog", "entity": Sim.player_id, "npc": ui.npc_id, "action": a})
	if open != "":
		ui.open_npc_window(open)
		return
	if c.get("goto") == null:
		ui.close()
		return
	ui.dlg_node = str(c["goto"])
	ui.refresh()
