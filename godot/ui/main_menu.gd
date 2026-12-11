class_name MainMenu
extends Control
## Main menu (Aşama 24): the golem on a dark stage in the background (drag to turn), Continue (newest slot), New Game
## (asks when a save exists), Load, Settings. No world is built behind it; a choice reloads the scene into the game
## (GameUi.restart: the loading pre-warm runs, a slot is applied before the views are built).

var gui: GameUi
var _col: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pv: GolemPreview = GolemPreview.new()
	pv.name = "Preview"
	pv.auto_turn = 0.18
	pv.cam_dist = 7.4
	pv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(pv)
	gui = GameUi.new()
	gui.menu_mode = true
	add_child(gui)
	gui.window_changed.connect(func(_id: String) -> void: _build())
	Settings.changed.connect(_build)
	_build()


func _build() -> void:
	if _col != null:
		_col.free()
	var k: float = gui.k
	var t: float = gui.touch
	theme = UiTheme.make_theme(k)
	_col = VBoxContainer.new()
	_col.name = "Menu"
	_col.add_theme_constant_override("separation", int(14.0 * k))
	_col.position = Vector2(size.x * 0.07, size.y * 0.22)
	add_child(_col)
	move_child(_col, 1)
	_col.add_child(UiTheme.label(tr("app.title"), UiTheme.TITLE * 2.0, k))
	_col.add_child(UiTheme.label(tr("menu.hint"), UiTheme.LABEL, k, UiTheme.TEXT_DIM))
	var latest: String = Save.latest()
	var cont: Button = UiKit.button(tr("menu.continue"), k, t, _continue, 340.0 * k)
	cont.name = "Continue"
	cont.disabled = latest == ""
	_col.add_child(cont)
	if latest != "":
		_col.add_child(UiTheme.label(SavesWindow.describe(Save.summary(latest)), UiTheme.LABEL, k, UiTheme.TEXT_DIM))
	for it: Array in [["New", tr("menu.new"), _new], ["Load", tr("menu.load"), gui.open.bind("saves_load")], ["Settings", tr("menu.settings"), gui.open.bind("settings")]]:
		var b: Button = UiKit.button(str(it[1]), k, t, it[2], 340.0 * k)
		b.name = str(it[0])
		if it[0] == "Load":
			b.disabled = latest == ""
		_col.add_child(b)
	_col.visible = gui.current == ""


func _continue() -> void:
	var s: String = Save.latest()
	if s != "":
		GameUi.restart(get_tree(), s, false)


func _new() -> void:
	if Save.has_any():
		UiKit.confirm(self, tr("menu.new_confirm"), gui.k, gui.touch, func() -> void: GameUi.restart(get_tree(), "", false))
	else:
		GameUi.restart(get_tree(), "", false)
