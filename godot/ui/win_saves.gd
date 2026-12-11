class_name SavesWindow
extends VBoxContainer
## Save / Load (Aşama 24): the automatic slot + 5 manual slots with a summary (level, play time, date, village
## state). Save writes a manual slot (overwrite asks), Load reloads the world from a slot, Delete asks first.

var ui: GameUi
var saving: bool = true
var note: String = ""


func _init(p_ui: GameUi, p_saving: bool) -> void:
	ui = p_ui
	saving = p_saving


func build() -> void:
	for c: Node in get_children():
		c.free()
	var k: float = ui.k
	var t: float = ui.touch
	var col: VBoxContainer = WinLists.column(k)
	col.name = "List"
	for slot: String in Save.slots():
		var m: Dictionary = Save.summary(slot)
		var h: HBoxContainer = HBoxContainer.new()
		h.name = "Slot_" + slot
		var v: VBoxContainer = VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title: String = tr("saves.auto") if slot == Save.AUTO else tr("saves.slot") % slot.substr(4).to_int()
		v.add_child(UiTheme.label(title, UiTheme.BODY, k))
		v.add_child(UiTheme.label(describe(m), UiTheme.LABEL, k, UiTheme.TEXT_DIM))
		h.add_child(v)
		var exists: bool = bool(m["exists"])
		if saving and slot != Save.AUTO:
			var sb: Button = UiKit.button(tr("saves.save_btn"), k, t, _save.bind(slot, exists), 150.0 * k)
			sb.name = "Save"
			h.add_child(sb)
		if not saving and exists:
			var lb: Button = UiKit.button(tr("saves.load_btn"), k, t, _load.bind(slot), 150.0 * k)
			lb.name = "Load"
			h.add_child(lb)
		if exists:
			var db: Button = UiKit.button(tr("saves.delete"), k, t, _delete.bind(slot), 120.0 * k)
			db.name = "Delete"
			db.add_theme_color_override("font_color", UiTheme.DANGER)
			h.add_child(db)
		col.add_child(UiKit.panel(h, k))
	if note != "":
		add_child(UiTheme.label(note, UiTheme.BODY, k, UiTheme.ACCENT))
	add_child(UiKit.scroll(col))


## "Level 3 · 1:02:15 · 2026-12-11 22:40 · village occupied" or "Empty".
static func describe(m: Dictionary) -> String:
	if not bool(m.get("exists", false)):
		return TranslationServer.translate("saves.empty")
	var s: int = int(float(m["playSec"]))
	var pt: String = "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	var date: String = str(m["date"]).replace("T", " ").substr(0, 16)
	return TranslationServer.translate("saves.summary") % [int(m["level"]), pt, date] + " · " + TranslationServer.translate("saves.village." + str(m["villageState"]))


func _save(slot: String, exists: bool) -> void:
	var go: Callable = func() -> void:
		note = tr("saves.saved") if Save.write(slot) == OK else tr("saves.failed")
		build()
	if exists:
		UiKit.confirm(self, tr("saves.overwrite_confirm"), ui.k, ui.touch, go)
	else:
		go.call()


func _load(slot: String) -> void:
	GameUi.restart(get_tree(), slot, false)


func _delete(slot: String) -> void:
	UiKit.confirm(self, tr("saves.delete_confirm"), ui.k, ui.touch, func() -> void:
		Save.delete(slot)
		build())
