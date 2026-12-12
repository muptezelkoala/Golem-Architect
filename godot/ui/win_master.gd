class_name MasterWindow
extends VBoxContainer
## Training (Aşama 25): the four skills as rows (name left; next rank, cost right). Select a skill, the bottom bar
## shows what is missing and the Upgrade button. Costs and level needs come from skills.json ranks[].cost / unlock.

var ui: GameUi


func _init(p_ui: GameUi) -> void:
	ui = p_ui


func build() -> void:
	var k: float = ui.k
	var p: SimEntity = Sim.player()
	var w: SimWorld = Sim.world
	var col: VBoxContainer = WinLists.column(k)
	col.name = "List"
	col.add_theme_constant_override("separation", int(4.0 * k))
	for d: Dictionary in w.data.skills:
		var id: String = str(d["id"])
		var rank: int = int(p.skill_ranks.get(id, 1))
		var nx: Dictionary = EconOps.next_rank(w, p, id)
		var right: String = tr("master.max") if nx.is_empty() else "%s · %s" % [tr("master.rank") % [rank, rank + 1], _cost(nx)]
		var why: String = EconOps.rank_up_check(w, p, id)
		var b: Button = UiKit.row(tr("skill." + id), right, k, ui.touch * 0.85, UiTheme.TEXT if why == "ok" else UiTheme.TEXT_DIM, _select.bind(id), id == ui.sel)
		b.name = "Skill_" + id
		col.add_child(b)
	add_child(UiKit.scroll(col))
	var h: HBoxContainer = HBoxContainer.new()
	h.name = "Bar"
	var info: Label = UiTheme.label("", UiTheme.BODY, k, UiTheme.TEXT_DIM)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(info)
	if ui.sel != "" and w.data.skills_by_id.has(ui.sel):
		var why2: String = EconOps.rank_up_check(w, p, ui.sel)
		info.text = tr("skill." + ui.sel + ".desc") if why2 == "ok" else _why(why2, EconOps.next_rank(w, p, ui.sel))
		var up: Button = UiKit.button(tr("master.upgrade"), k, ui.touch, _upgrade, ui.touch * 2.4)
		up.name = "Upgrade"
		up.disabled = why2 != "ok"
		h.add_child(up)
	else:
		info.text = tr("trade.gold") % p.gold
	add_child(h)


func _cost(nx: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if int(nx["gold"]) > 0:
		parts.append("%d g" % int(nx["gold"]))
	for m: String in nx["materials"]:
		parts.append("%s ×%d" % [tr("material." + m), int(nx["materials"][m])])
	return ", ".join(parts)


func _why(why: String, nx: Dictionary) -> String:
	match why:
		"level":
			return tr("master.need_level") % int(nx["level"])
		"gold":
			return tr("master.need_gold")
		"materials":
			return tr("master.need_mats")
		"max":
			return tr("master.max")
	return tr("master.locked")


func _select(id: String) -> void:
	ui.sel = id
	ui.refresh()


func _upgrade() -> void:
	Sim.command_now({"type": "RankUp", "entity": Sim.player_id, "npc": ui.npc_id, "skill": ui.sel})
	ui.refresh()
