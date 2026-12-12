class_name QuestsWindow
extends VBoxContainer
## Quests (Aşama 25): active (objectives with progress, ready ones say who takes the hand-in), available (the giver
## and the rewards: taken by talking to the NPC), completed. The log lives on the golem (QuestSys); a repeatable
## quest shows its cooldown. Taking and handing in happen in the dialogue with the NPC.

var ui: GameUi


func _init(p_ui: GameUi) -> void:
	ui = p_ui


func build() -> void:
	var k: float = ui.k
	var w: SimWorld = Sim.world
	var p: SimEntity = Sim.player()
	var lst: Dictionary = QuestSys.list(w, p)
	var col: VBoxContainer = WinLists.column(k)
	col.name = "List"
	var any: bool = false
	if not (lst["active"] as Array).is_empty():
		any = true
		col.add_child(UiTheme.label(tr("quests.active"), UiTheme.TITLE, k))
		for q: Dictionary in lst["active"]:
			col.add_child(_card(q, k, w, p))
	var avail: Array[Dictionary] = []
	for d: Dictionary in w.data.quests:
		var giver: Dictionary = w.data.npcs_by_id.get(str(d["giver"]), {})
		var vs: SimWorld.VillageSim = VillageSys.village_sim(w, str(giver.get("village", "")))
		if not giver.is_empty() and vs != null and VillageSys.npc_unlocked(w, giver, vs) and QuestSys.available(w, p, str(d["id"])):
			avail.append(d)
	if not avail.is_empty():
		any = true
		col.add_child(UiTheme.label(tr("quests.available"), UiTheme.TITLE, k))
		for d2: Dictionary in avail:
			var id: String = str(d2["id"])
			var lines: Array = [[tr("quest." + id), UiTheme.TEXT, UiTheme.TITLE], [tr("quest." + id + ".desc"), UiTheme.TEXT_DIM]]
			lines.append([tr("quests.giver") % tr("npc." + str(d2["giver"])), UiTheme.TEXT_DIM, UiTheme.LABEL])
			lines.append([tr("quests.rewards") % rewards(d2.get("rewards", {})), UiTheme.GOLD, UiTheme.LABEL])
			col.add_child(WinLists.card(k, lines))
	if not (lst["done"] as Array).is_empty():
		any = true
		col.add_child(UiTheme.label(tr("quests.done"), UiTheme.TITLE, k))
		for q2: Dictionary in lst["done"]:
			col.add_child(_card(q2, k, w, p))
	if not any:
		col.add_child(UiTheme.label(tr("quests.empty"), UiTheme.BODY, k, UiTheme.TEXT_DIM))
	add_child(UiKit.scroll(col))


func _card(q: Dictionary, k: float, w: SimWorld, p: SimEntity) -> Control:
	var id: String = str(q["id"])
	var def: Dictionary = w.data.quests_by_id[id]
	var lines: Array = [[tr("quest." + id), UiTheme.TEXT if q["status"] != "done" else UiTheme.TEXT_DIM, UiTheme.TITLE], [tr("quest." + id + ".desc"), UiTheme.TEXT_DIM]]
	for o: Dictionary in q["objectives"]:
		var name: String = tr("material." + str(o["mat"])) if o.has("mat") else tr(str(o["key"]))
		var mark: String = "✓ " if bool(o["done"]) else "• "
		lines.append(["%s%s  %d/%d" % [mark, name, int(o["have"]), int(o["need"])], UiTheme.TEXT if not bool(o["done"]) else UiTheme.TEXT_DIM])
		if o.has("mat") and not bool(o["done"]) and q["status"] == "active":
			lines.append(["   " + Hints.source_line(w.data, str(o["mat"])), UiTheme.TEXT_DIM, UiTheme.LABEL])
	if q["status"] == "ready":
		lines.append([tr("quests.hand_to") % tr("npc." + str(q["turn_in"])), Color("#9fd8ff"), UiTheme.LABEL])
	if q["status"] == "done" and def.get("repeatable") == true:
		lines.append([tr("quests.cooldown") % int(QuestSys.cooldown_sec(p, id)), UiTheme.TEXT_DIM, UiTheme.LABEL])
	lines.append([tr("quests.rewards") % rewards(def.get("rewards", {})), UiTheme.GOLD, UiTheme.LABEL])
	return WinLists.card(k, lines)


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
