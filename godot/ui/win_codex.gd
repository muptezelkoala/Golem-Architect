class_name CodexWindow
extends HBoxContainer
## Codex (Aşama 24): enemies met (kills, what they drop) and loot found (count, where it comes from). Records are
## kept from sim events by GameUi.on_events and saved with the slot (Save.codex).

var ui: GameUi


func _init(p_ui: GameUi) -> void:
	ui = p_ui


func build() -> void:
	var k: float = ui.k
	add_theme_constant_override("separation", int(14.0 * k))
	var en: Dictionary = Save.codex["enemies"]
	var lo: Dictionary = Save.codex["loot"]
	var left: VBoxContainer = WinLists.column(k)
	left.name = "Enemies"
	left.add_child(UiTheme.label(tr("codex.enemies"), UiTheme.TITLE, k))
	for e: String in Data.json("enemies"):
		if e.begins_with("_"):
			continue
		if not en.has(e):
			left.add_child(WinLists.card(k, [[tr("enemy." + e), UiTheme.TEXT_DIM], [tr("codex.unknown"), UiTheme.TEXT_DIM, UiTheme.LABEL]]))
			continue
		if int(en[e]) <= 0:
			left.add_child(WinLists.card(k, [[tr("enemy." + e), UiTheme.TEXT_DIM], [tr("codex.unknown"), UiTheme.TEXT_DIM, UiTheme.LABEL]]))
			continue
		var names: PackedStringArray = PackedStringArray()
		for m: String in (Save.codex["drops"].get(e, {}) as Dictionary):
			names.append("%s ×%d" % [tr("material." + m) if Sim.data.materials.has(m) else tr("limb." + m), int(Save.codex["drops"][e][m])])
		var lvl: int = int(Sim.data.enemies.get(e, {}).get("level", 1))
		left.add_child(WinLists.card(k, [[tr("enemy." + e) + "  " + tr("ui.level_short") % lvl, UiTheme.TEXT], [tr("codex.kills") % int(en[e]), UiTheme.TEXT_DIM, UiTheme.LABEL], [tr("codex.drops") % (", ".join(names) if not names.is_empty() else "?"), UiTheme.TEXT_DIM, UiTheme.LABEL]]))
	var right: VBoxContainer = WinLists.column(k)
	right.name = "Loot"
	right.add_child(UiTheme.label(tr("codex.loot"), UiTheme.TITLE, k))
	var nodes: Dictionary = Data.json("nodes")
	var ids: Array = Array(Sim.data.materials.keys())
	for id: String in lo:
		if not ids.has(id):
			ids.append(id)
	for id: Variant in ids:
		var sid: String = str(id)
		var nm: String = tr("limb." + sid) if Sim.data.limbs_by_id.has(sid) else tr("material." + sid)
		if not lo.has(sid):
			right.add_child(WinLists.card(k, [[nm, UiTheme.TEXT_DIM], [tr("codex.not_found"), UiTheme.TEXT_DIM, UiTheme.LABEL]]))
			continue
		var src: Dictionary = BagModel.sources(sid, Sim.data, nodes)
		var names2: PackedStringArray = PackedStringArray()
		for e2: Variant in src["enemies"]:
			names2.append(tr("enemy." + str(e2)))
		for n: Variant in src["nodes"]:
			names2.append(tr("node." + str(n)))
		var lines: Array = [[nm, UiTheme.TEXT], [tr("codex.got") % int(lo[sid]), UiTheme.TEXT_DIM, UiTheme.LABEL]]
		if not names2.is_empty():
			lines.append([tr("codex.from") % ", ".join(names2), UiTheme.TEXT_DIM, UiTheme.LABEL])
		right.add_child(WinLists.card(k, lines))
	add_child(UiKit.scroll(left))
	add_child(UiKit.scroll(right))
