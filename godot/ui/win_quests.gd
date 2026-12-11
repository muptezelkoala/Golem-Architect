class_name QuestsWindow
extends VBoxContainer
## Quests (Aşama 24): every quest of data/quests.json with giver, objectives, rewards and state. Taking / turning in
## quests is the village's job (Aşama 25); until then every quest is "Not started".

var ui: GameUi


func _init(p_ui: GameUi) -> void:
	ui = p_ui


func build() -> void:
	var k: float = ui.k
	add_child(UiTheme.label(tr("quests.note"), UiTheme.BODY, k, UiTheme.TEXT_DIM))
	var col: VBoxContainer = WinLists.column(k)
	col.name = "List"
	for q: Dictionary in Data.json("quests")["quests"]:
		var id: String = str(q["id"])
		var lines: Array = [[tr("quest." + id), UiTheme.TEXT, UiTheme.TITLE], [tr("quest." + id + ".desc"), UiTheme.TEXT_DIM]]
		for o: Dictionary in q.get("objectives", []):
			lines.append(["• " + objective(o), UiTheme.TEXT])
		lines.append([tr("quests.giver") % tr("npc." + str(q.get("giver", "elder"))), UiTheme.TEXT_DIM, UiTheme.LABEL])
		lines.append([tr("quests.rewards") % rewards(q.get("rewards", {})), UiTheme.GOLD, UiTheme.LABEL])
		lines.append([tr("quests.state"), UiTheme.TEXT_DIM, UiTheme.LABEL])
		col.add_child(WinLists.card(k, lines))
	add_child(UiKit.scroll(col))


func objective(o: Dictionary) -> String:
	match str(o.get("type", "")):
		"clear":
			return tr("obj.clear")
		"deliver":
			return tr("obj.deliver") % _mats(o.get("materials", {}))
	return str(o.get("type", ""))


func rewards(r: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if r.has("xp"):
		parts.append(tr("reward.xp") % int(r["xp"]))
	if r.has("gold"):
		parts.append(tr("bag.gold") % int(r["gold"]))
	if r.has("materials"):
		parts.append(_mats(r["materials"]))
	if r.has("village"):
		parts.append(tr("reward.repair"))
	return ", ".join(parts)


func _mats(m: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for id: String in m:
		parts.append("%s ×%d" % [tr("material." + id), int(m[id])])
	return ", ".join(parts)
