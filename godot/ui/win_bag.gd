class_name BagWindow
extends VBoxContainer
## Bag (Aşama 24, TS-approved): left a large golem preview (drag to turn) with the 6 limb slots and a narrow stat
## column; right a text list (limbs in rarity colour, then materials; rows >= 40 dp), Gold + "Slots N/100" above,
## the pending loot queue + "Take all" below it; a fixed info strip at the bottom (limb stats + Equip / Unequip,
## material name / count / source). Actions go to the sim as commands (Sim.command_now; the sim is paused).

var ui: GameUi
## Selected: {} | {kind: "limb", index} (inventory) | {kind: "slot", slot} | {kind: "material", id}
var sel: Dictionary = {}
var message: String = ""
var _cfg: Dictionary = {}
var _nodes: Dictionary = {}


func _init(p_ui: GameUi) -> void:
	ui = p_ui


func build() -> void:
	for c: Node in get_children():
		c.free()
	_cfg = Data.json("port/ui")
	_nodes = Data.json("nodes")
	var k: float = ui.k
	var touch: float = ui.touch
	var p: SimEntity = Sim.player()
	add_theme_constant_override("separation", int(10.0 * k))
	var main: HBoxContainer = HBoxContainer.new()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", int(12.0 * k))
	add_child(main)
	# Left: slots | preview | slots.
	var left: HBoxContainer = HBoxContainer.new()
	left.name = "Left"
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.15
	main.add_child(left)
	var col_l: VBoxContainer = VBoxContainer.new()
	var col_r: VBoxContainer = VBoxContainer.new()
	for col: VBoxContainer in [col_l, col_r]:
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", int(10.0 * k))
	left.add_child(col_l)
	var pv: GolemPreview = GolemPreview.new()
	pv.name = "Preview"
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.custom_minimum_size = Vector2(200.0 * k, 0)
	left.add_child(pv)
	left.add_child(col_r)
	for slot: String in GolemStats.SLOTS:
		var id: String = str(p.loadout.get(slot, ""))
		var limb: Dictionary = Sim.data.limbs_by_id.get(id, {})
		var name: String = tr("limb." + id) if id != "" else tr("bag.empty_slot")
		var b: Button = UiKit.button("%s\n%s" % [tr("slot." + slot), name], k, touch, _select.bind({"kind": "slot", "slot": slot}), 150.0 * k)
		b.name = "Slot_" + slot
		b.custom_minimum_size.y = maxf(touch * 1.25, 64.0 * k)
		b.add_theme_font_size_override("font_size", UiTheme.font(UiTheme.LABEL, k))
		b.add_theme_color_override("font_color", UiTheme.RARITY.get(limb.get("rarity", ""), UiTheme.TEXT_DIM))
		if sel.get("slot", "") == slot:
			b.add_theme_stylebox_override("normal", UiTheme.box(UiTheme.PANEL_HI, UiTheme.ACCENT, 6.0 * k, 10.0 * k))
		(col_l if slot in ["head", "arm_l", "leg_l"] else col_r).add_child(b)
	# Narrow stat column.
	var stats: VBoxContainer = VBoxContainer.new()
	stats.name = "Stats"
	stats.custom_minimum_size = Vector2(150.0 * k, 0)
	stats.add_child(UiTheme.label(tr("bag.stats"), UiTheme.LABEL, k, UiTheme.TEXT_DIM))
	var s: Dictionary = Sim.data.compute_stats(p.loadout, p.level)
	for key: Variant in _cfg.get("statOrder", []):
		var h: HBoxContainer = HBoxContainer.new()
		var l: Label = UiTheme.label(tr("stat." + str(key)), UiTheme.LABEL, k, UiTheme.TEXT_DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(UiTheme.label(BagModel.fmt(str(key), float(s.get(key, 0.0))), UiTheme.LABEL, k))
		stats.add_child(h)
	main.add_child(UiKit.panel(stats, k))
	# Right: header, list, pending.
	var right: VBoxContainer = VBoxContainer.new()
	right.name = "Right"
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_child(right)
	var head: HBoxContainer = HBoxContainer.new()
	var gold: Label = UiTheme.label(tr("bag.gold") % p.gold, UiTheme.BODY, k, UiTheme.GOLD)
	gold.name = "Gold"
	gold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gold)
	var slots: Label = UiTheme.label(tr("bag.slots") % [Loot.slots_used(p.inventory, p.materials), int(Sim.data.loot["inventorySlots"])], UiTheme.BODY, k)
	slots.name = "Slots"
	head.add_child(slots)
	right.add_child(head)
	var list: VBoxContainer = VBoxContainer.new()
	list.name = "List"
	list.add_theme_constant_override("separation", int(4.0 * k))
	var row_h: float = maxf(UiTheme.ROW_DP * ui.touch / UiTheme.TOUCH_DP, 40.0 * k)
	var rows: Array[Dictionary] = BagModel.rows(p.inventory, p.materials, Sim.data)
	for r: Dictionary in rows:
		if r["kind"] == "limb":
			var picked: bool = sel.get("kind", "") == "limb" and int(sel["index"]) == int(r["index"])
			var lr: Button = UiKit.row(tr("limb." + str(r["id"])), "×1", k, row_h, UiTheme.RARITY.get(r["rarity"], UiTheme.TEXT), _select.bind({"kind": "limb", "index": r["index"]}), picked)
			lr.name = "Limb_%d" % int(r["index"])
			list.add_child(lr)
		else:
			var picked2: bool = sel.get("kind", "") == "material" and sel["id"] == r["id"]
			var mr: Button = UiKit.row(tr("material." + str(r["id"])), "×%d" % int(r["count"]), k, row_h, UiTheme.TEXT, _select.bind({"kind": "material", "id": r["id"]}), picked2)
			mr.name = "Mat_" + str(r["id"])
			list.add_child(mr)
	if rows.is_empty():
		list.add_child(UiTheme.label(tr("bag.no_items"), UiTheme.BODY, k, UiTheme.TEXT_DIM))
	right.add_child(UiKit.scroll(list))
	if not p.pending_loot.is_empty():
		var pend: VBoxContainer = VBoxContainer.new()
		pend.name = "Pending"
		var ph: HBoxContainer = HBoxContainer.new()
		var pl: Label = UiTheme.label(tr("bag.pending"), UiTheme.BODY, k, Color("#e0b060"))
		pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ph.add_child(pl)
		var take: Button = UiKit.button(tr("bag.take_all"), k, touch, _take_all)
		take.name = "TakeAll"
		ph.add_child(take)
		pend.add_child(ph)
		var shown: int = 0
		for q: Dictionary in p.pending_loot:
			if shown >= 4:
				break
			var qid: String = str(q["id"])
			var nm: String = tr("limb." + qid) if Sim.data.limbs_by_id.has(qid) else tr("material." + qid)
			pend.add_child(UiKit.row(nm, "×%d" % int(q["n"]), k, row_h * 0.85, UiTheme.TEXT_DIM, Callable()))
			shown += 1
		right.add_child(UiKit.panel(pend, k))
	# Fixed info strip.
	add_child(_info(k, touch, p))


func _info(k: float, touch: float, p: SimEntity) -> Control:
	var h: HBoxContainer = HBoxContainer.new()
	h.name = "Info"
	h.custom_minimum_size = Vector2(0, touch * 1.9)
	var text: VBoxContainer = VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", int(2.0 * k))
	h.add_child(text)
	var d: Dictionary = detail(sel, p)
	for i: int in (d["lines"] as Array).size():
		var ln: Array = d["lines"][i]
		var l: Label = UiTheme.label(str(ln[0]), UiTheme.TITLE if i == 0 else UiTheme.BODY, k, ln[1])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(l)
	if message != "":
		text.add_child(UiTheme.label(message, UiTheme.BODY, k, UiTheme.DANGER))
	if d["action"] != "":
		var b: Button = UiKit.button(tr("bag." + str(d["action"])), k, touch, _act.bind(str(d["action"])), touch * 2.6)
		b.name = "Action"
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
	return UiKit.panel(h, k)


## Info strip contents for a selection: {lines: [[text, colour]], action: "" | "equip" | "unequip"}.
func detail(s: Dictionary, p: SimEntity) -> Dictionary:
	var lines: Array = []
	var action: String = ""
	var order: Array = Data.json("port/ui").get("statOrder", [])
	var kind: String = str(s.get("kind", ""))
	var limb_id: String = ""
	if kind == "limb" and int(s["index"]) < p.inventory.size():
		limb_id = p.inventory[int(s["index"])]
		action = "equip"
	elif kind == "slot":
		limb_id = str(p.loadout.get(s["slot"], ""))
		if limb_id == "":
			lines.append([tr("slot." + str(s["slot"])), UiTheme.TEXT])
			lines.append([tr("bag.empty_slot"), UiTheme.TEXT_DIM])
			return {"lines": lines, "action": ""}
		action = "unequip"
	if limb_id != "":
		var l: Dictionary = Sim.data.limbs_by_id[limb_id]
		lines.append([tr("limb." + limb_id), UiTheme.RARITY.get(l["rarity"], UiTheme.TEXT)])
		var sub: String = tr("bag.limb_line") % [tr("slot." + str(l["slot"])), tr("rarity." + str(l["rarity"]))]
		if kind == "slot":
			sub = tr("bag.equipped") % sub
		lines.append([sub, UiTheme.TEXT_DIM])
		var parts: PackedStringArray = PackedStringArray()
		var diff: Dictionary = BagModel.equip_diff(Sim.data, p.loadout, p.level, limb_id) if kind == "limb" else {}
		for st: Array in BagModel.limb_stats(l, order):
			var txt: String = "%s %s" % [tr("stat." + str(st[0])), BagModel.fmt(str(st[0]), float(st[1]), true)]
			parts.append(txt)
		if not parts.is_empty():
			lines.append(["  ·  ".join(parts), UiTheme.TEXT])
		var dparts: PackedStringArray = PackedStringArray()
		for key: Variant in order:
			if diff.has(key):
				dparts.append("%s %s" % [tr("stat." + str(key)), BagModel.fmt(str(key), float(diff[key]), true)])
		if not dparts.is_empty():
			lines.append(["→ " + "  ·  ".join(dparts), UiTheme.ACCENT])
		return {"lines": lines, "action": action}
	if kind == "material":
		var id: String = str(s["id"])
		lines.append([tr("material." + id), UiTheme.TEXT])
		lines.append([tr("bag.count") % int(p.materials.get(id, 0)), UiTheme.TEXT])
		var src: Dictionary = BagModel.sources(id, Sim.data, _nodes if not _nodes.is_empty() else Data.json("nodes"))
		var names: PackedStringArray = PackedStringArray()
		for e: Variant in src["enemies"]:
			names.append(tr("enemy." + str(e)))
		for n: Variant in src["nodes"]:
			names.append(tr("node." + str(n)))
		if not names.is_empty():
			lines.append([tr("bag.source") % ", ".join(names), UiTheme.TEXT_DIM])
		return {"lines": lines, "action": ""}
	lines.append([tr("tab.bag"), UiTheme.TEXT])
	lines.append([tr("bag.hint"), UiTheme.TEXT_DIM])
	return {"lines": lines, "action": ""}


func _select(s: Dictionary) -> void:
	sel = s
	message = ""
	build()


func _act(action: String) -> void:
	var p: SimEntity = Sim.player()
	message = ""
	if action == "equip":
		var id: String = p.inventory[int(sel["index"])] if int(sel["index"]) < p.inventory.size() else ""
		Sim.command_now({"type": "Equip", "entity": Sim.player_id, "index": int(sel["index"])})
		# Show the limb now in its slot.
		sel = {"kind": "slot", "slot": str(Sim.data.limbs_by_id[id]["slot"])} if id != "" else {}
	elif action == "unequip":
		var slot2: String = str(sel["slot"])
		Sim.command_now({"type": "Unequip", "entity": Sim.player_id, "slot": slot2})
		if str(p.loadout.get(slot2, "")) != "":
			message = tr("bag.full")
	build()


func _take_all() -> void:
	Sim.command_now({"type": "TakePending", "entity": Sim.player_id})
	build()
