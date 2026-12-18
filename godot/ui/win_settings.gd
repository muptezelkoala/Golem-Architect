class_name SettingsWindow
extends VBoxContainer
## Settings (Aşama 24): UI size 80–120 %, quality Low / Medium / High (a change in game reloads the world through a
## hidden slot), camera shake, language, FPS display, About / Credits.

const RELOAD_SLOT: String = "_reload"

var ui: GameUi
var _about: bool = false


func _init(p_ui: GameUi) -> void:
	ui = p_ui


func build() -> void:
	for c: Node in get_children():
		c.free()
	var k: float = ui.k
	var t: float = ui.touch
	add_theme_constant_override("separation", int(12.0 * k))
	var col: VBoxContainer = WinLists.column(k)
	# Aşama 30: one number: the player's size relative to this screen's default layout (100 %); + stops at the
	# largest size the screen holds (UiTheme.max_user), − at 80 %.
	var view: Vector2 = get_viewport().get_visible_rect().size if is_inside_tree() else ui.size
	var us: float = UiTheme.user_scale(view)
	var shown: String = "%d%%" % roundi(us * 100.0)
	var row: Control = _row(tr("settings.ui_size"), [["−", _scale.bind(-1), false], [shown, Callable(), true], ["+", _scale.bind(1), false]], "ui_size")
	(row.get_child(1) as Button).disabled = us <= 0.801
	(row.get_child(3) as Button).disabled = us >= UiTheme.max_user(view) - 0.001
	col.add_child(row)
	if not ui.menu_mode:
		var eb: Button = UiKit.button(tr("settings.edit_ui"), k, t, func() -> void: ui.edit_layout(), 320.0 * k)
		eb.name = "EditUi"
		eb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(eb)
	col.add_child(_row(tr("settings.quality"), [[tr("q.low"), _quality.bind(0), Settings.quality == 0], [tr("q.medium"), _quality.bind(1), Settings.quality == 1], [tr("q.high"), _quality.bind(2), Settings.quality == 2]], "quality"))
	col.add_child(_row(tr("settings.shake"), [[tr("settings.on"), _put.bind("shake", true), Settings.shake], [tr("settings.off"), _put.bind("shake", false), not Settings.shake]], "shake"))
	col.add_child(_row(tr("settings.language"), [[tr("lang.en"), _put.bind("lang", "en"), Settings.lang == "en"], [tr("lang.tr"), _put.bind("lang", "tr"), Settings.lang == "tr"]], "lang"))
	col.add_child(_row(tr("settings.fps"), [[tr("settings.on"), _put.bind("show_fps", true), Settings.show_fps], [tr("settings.off"), _put.bind("show_fps", false), not Settings.show_fps]], "fps"))
	var ab: Button = UiKit.button(tr("settings.about"), k, t, func() -> void:
		_about = not _about
		build(), 320.0 * k)
	ab.name = "About"
	var ib: Button = UiKit.button(tr("settings.intro"), k, t, func() -> void: ui.open("intro"), 320.0 * k)
	ib.name = "Intro"
	ib.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(ib)
	ab.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(ab)
	if _about:
		var lines: Array = []
		for i: int in 4:
			lines.append([tr("about.%d" % (i + 1)), UiTheme.TEXT if i == 0 else UiTheme.TEXT_DIM])
		col.add_child(WinLists.card(k, lines))
	col.add_child(UiTheme.label(tr("settings.quality_note"), UiTheme.LABEL, k, UiTheme.TEXT_DIM))
	add_child(UiKit.scroll(col))


func _row(label: String, opts: Array, id: String) -> Control:
	var k: float = ui.k
	var h: HBoxContainer = HBoxContainer.new()
	h.name = "Row_" + id
	var l: Label = UiTheme.label(label, UiTheme.BODY, k)
	l.custom_minimum_size = Vector2(260.0 * k, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	for o: Array in opts:
		var b: Button = UiKit.button(str(o[0]), k, ui.touch, o[1], 150.0 * k)
		if bool(o[2]):
			b.add_theme_stylebox_override("normal", UiTheme.frame("button_sel", k))
		if not (o[1] as Callable).is_valid():
			b.disabled = true
			b.add_theme_color_override("font_disabled_color", UiTheme.TEXT)
		h.add_child(b)
	return h


func _scale(d: int) -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var cur: float = UiTheme.user_scale(view)
	var i: int = Settings.UI_SCALES.find(snappedf(cur, 0.05))
	i = clampi((i if i >= 0 else 4) + d, 0, Settings.UI_SCALES.size() - 1)
	Settings.ui_scale = minf(Settings.UI_SCALES[i], UiTheme.max_user(view))
	Settings.apply()


func _put(key: String, v: Variant) -> void:
	Settings.set(key, v)
	Settings.apply()


func _quality(q: int) -> void:
	# Görev 08 (H1): in game the applied quality counts too (stored and applied can differ after a failed reload)
	if q == Settings.quality and (ui.menu_mode or Sim.player() == null or q == ArtDirector.quality):
		return
	if ui.menu_mode or Sim.player() == null:
		Settings.quality = q
		Settings.apply()
		return
	# Rebuild the world at the new quality where the golem stands.
	var err: Error = switch_quality(get_tree(), q)
	if err != OK:
		add_child(UiTheme.label(tr("settings.quality_failed") % err, UiTheme.LABEL, 1.0, UiTheme.TEXT_DIM))


## Görev 08 (H1): in-game quality change = stored setting + hidden slot + scene reload; main.gd starts the reloaded
## world at Settings.quality (start_quality). A failed slot write is reported (push_error + the returned error, shown
## in the window), never silent; the setting is kept and applies at the next start.
static func switch_quality(tree: SceneTree, q: int) -> Error:
	Settings.quality = q
	Settings.apply()
	if Sim.player() == null:
		return OK
	var err: Error = Save.write(RELOAD_SLOT)
	if err != OK:
		push_error("quality change: reload slot write failed (%d)" % err)
		return err
	GameUi.restart(tree, RELOAD_SLOT, false)
	return OK
