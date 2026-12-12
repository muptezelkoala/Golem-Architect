class_name DialogWindow
extends VBoxContainer
## Dialogue (Aşama 25): full screen opaque, speaker, text, choices as touch-size buttons (dialogs.json, texts from
## the loc table dlg.<dialog>.<node>[.c<i>]). Choices run their actions as sim commands (quests, flags); "open"
## actions switch to the NPC's window (forge / trade / training). The current node lives in GameUi (rebuilds).

var ui: GameUi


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
	var col: VBoxContainer = VBoxContainer.new()
	col.name = "Dialog"
	col.add_theme_constant_override("separation", int(14.0 * k))
	col.add_child(UiTheme.label(tr("npc." + ui.npc_id), UiTheme.TITLE, k, UiTheme.ACCENT))
	var text: Label = UiTheme.label(tr("dlg.%s.%s" % [d["id"], nid]), UiTheme.BODY, k)
	text.name = "Text"
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(text)
	if node.has("missing"):
		col.add_child(_missing(str(node["missing"]["quest"]), k, p))
	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	for vc: Dictionary in DialogOps.visible_choices(w, p, node):
		var i: int = int(vc["index"])
		var b: Button = UiKit.button(tr("dlg.%s.%s.c%d" % [d["id"], nid, i]), k, ui.touch, _pick.bind(node, i), 0.0)
		b.name = "Choice%d" % i
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(b)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(col)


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
