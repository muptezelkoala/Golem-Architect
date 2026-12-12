class_name CraftWindow
extends VBoxContainer
## Forge (Aşama 25): every recipe (recipes.json) as a list row, name left and cost right, rarity colour; the
## recipes you cannot afford are dim. Tap selects, the bottom bar shows what you have and the Craft button.
## Crafting only here (not in the pause menu); the sim checks the smith is in reach.

var ui: GameUi
var _sel: String = ""


func _init(p_ui: GameUi) -> void:
	ui = p_ui
	_sel = ui.sel


func build() -> void:
	var k: float = ui.k
	var p: SimEntity = Sim.player()
	var w: SimWorld = Sim.world
	var col: VBoxContainer = WinLists.column(k)
	col.name = "List"
	col.add_theme_constant_override("separation", int(4.0 * k))
	for limb: String in w.data.recipes_by_limb:
		var r: Dictionary = w.data.recipes_by_limb[limb]
		var ok: bool = EconOps.missing_for(p.materials, r).is_empty()
		var rarity: String = str(w.data.limbs_by_id.get(limb, {}).get("rarity", "common"))
		var color: Color = UiTheme.RARITY.get(rarity, UiTheme.TEXT)
		var b: Button = UiKit.row(tr("limb." + limb), _cost_text(r), k, ui.touch * 0.85, color if ok else color.darkened(0.45), _select.bind(limb), limb == _sel)
		b.name = "Recipe_" + limb
		col.add_child(b)
	add_child(UiKit.scroll(col))
	add_child(_bar(k, p, w))


func _cost_text(r: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for m: String in r["cost"]:
		parts.append("%s ×%d" % [tr("material." + m), int(r["cost"][m])])
	return ", ".join(parts)


func _bar(k: float, p: SimEntity, w: SimWorld) -> Control:
	var h: HBoxContainer = HBoxContainer.new()
	h.name = "Bar"
	var info: Label = UiTheme.label("", UiTheme.BODY, k, UiTheme.TEXT_DIM)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(info)
	if _sel == "":
		info.text = tr("craft.have") % tr("hud.slots") % [Loot.slots_used(p.inventory, p.materials), int(w.data.loot["inventorySlots"])]
		return h
	var r: Dictionary = w.data.recipes_by_limb[_sel]
	var parts: PackedStringArray = PackedStringArray()
	for m: String in r["cost"]:
		parts.append("%s %d/%d" % [tr("material." + m), int(p.materials.get(m, 0)), int(r["cost"][m])])
	var res: String = EconOps.can_craft(w, p, _sel)
	info.text = tr("craft.line") % [tr("limb." + _sel), ", ".join(parts), ("  ·  " + tr("craft.inv_full")) if res == "inventoryFull" else ""]
	var b: Button = UiKit.button(tr("craft.make"), k, ui.touch, _craft, ui.touch * 2.4)
	b.name = "Make"
	b.disabled = res != "ok"
	h.add_child(b)
	return h


func _select(limb: String) -> void:
	ui.sel = limb
	ui.refresh()


func _craft() -> void:
	Sim.command_now({"type": "Craft", "entity": Sim.player_id, "limb": ui.sel})
	ui.refresh()
