class_name SettingsWindow
extends VBoxContainer
## Settings (Aşama 24): UI size 80–120 %, quality Low / Medium / High (a change in game reloads the world through a
## hidden slot), camera shake, language, FPS display, About / Credits.

const RELOAD_SLOT: String = "_reload"

var ui: GameUi
var _about: bool = false
## Görev 09: detailed graphics list open; last in-game apply problem (shown until the next change).
var _details: bool = false
var _gfx_warn: String = ""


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
	_graphics(col)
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


func _row(label: String, opts: Array, id: String, min_w: float = 150.0) -> Control:
	var k: float = ui.k
	var h: HBoxContainer = HBoxContainer.new()
	h.name = "Row_" + id
	var l: Label = UiTheme.label(label, UiTheme.BODY, k)
	l.custom_minimum_size = Vector2(260.0 * k, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	for o: Array in opts:
		var b: Button = UiKit.button(str(o[0]), k, ui.touch, o[1], min_w * k)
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


## Görev 09 graphics: five presets + Custom, the detailed list (live keys apply at once; ↻ keys rebuild the world:
## pending until "Apply (reload)"), the applied values checked against the stored ones.
func _graphics(col: VBoxContainer) -> void:
	var k: float = ui.k
	var opts: Array = []
	for i: int in Graphics.TIERS.size():
		opts.append([tr("tier." + Graphics.TIERS[i]), _tier.bind(i), Settings.quality == i and not Settings.gfx_custom])
	opts.append([tr("tier.custom"), Callable(), Settings.gfx_custom])
	col.add_child(_row(tr("settings.quality"), opts, "quality", 112.0))
	var in_game: bool = not ui.menu_mode and Sim.player() != null and ArtDirector.current != null
	if in_game:
		var pend: PackedStringArray = Graphics.needs_reload(ArtDirector.applied, Settings.graphics(), ArtDirector.tier, Settings.quality)
		if not pend.is_empty():
			var names: PackedStringArray = []
			for key: String in pend:
				names.append(tr("gfx." + key))
			col.add_child(UiTheme.label(tr("settings.gfx_pending") % ", ".join(names), UiTheme.LABEL, k, UiTheme.TEXT_DIM))
			var ap: Button = UiKit.button(tr("gfx.apply_reload"), k, ui.touch, _reload_now, 320.0 * k)
			ap.name = "GfxApply"
			ap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			col.add_child(ap)
		elif ArtDirector.applied != Settings.graphics():
			_gfx_warn = tr("settings.gfx_mismatch")
	if _gfx_warn != "":
		col.add_child(UiTheme.label(_gfx_warn, UiTheme.LABEL, k, UiTheme.ACCENT))
	var db: Button = UiKit.button(tr("settings.gfx_details") + (" ▲" if _details else " ▼"), k, ui.touch, func() -> void:
		_details = not _details
		build(), 320.0 * k)
	db.name = "GfxDetails"
	db.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(db)
	if not _details:
		return
	var e: Dictionary = Settings.graphics()
	for d: Dictionary in Graphics.keys():
		var key: String = str(d["key"])
		var label: String = tr("gfx." + key) + ("" if bool(d.get("live", false)) else " ↻")
		var cur: Variant = e[key]
		var row: Array = []
		match str(d["type"]):
			"bool":
				row = [[tr("settings.on"), _gfx.bind(key, true), bool(cur)], [tr("settings.off"), _gfx.bind(key, false), not bool(cur)]]
			"slider":
				var st: float = float(d["step"])
				var lo: float = float(d["min"])
				var hi: float = float(d["max"])
				var v: float = float(cur)
				row = [["−", _gfx.bind(key, snappedf(maxf(lo, v - st), st * 0.01)) if v > lo + 0.0001 else Callable(), false],
					[_fmt(key, v), Callable(), true],
					["+", _gfx.bind(key, snappedf(minf(hi, v + st), st * 0.01)) if v < hi - 0.0001 else Callable(), false]]
			_:
				var vals: Array = Graphics.fps_caps() if key == "fpsCap" else d["values"]
				for val: Variant in vals:
					row.append([_fmt(key, val), _gfx.bind(key, val), str(val) == str(cur) or (val is float and absf(float(val) - float(cur)) < 0.001)])
		col.add_child(_row(label, row, "gfx_" + key, 96.0))


## Value label of a graphics setting.
func _fmt(key: String, v: Variant) -> String:
	if v is String:
		return tr("gfx.v." + str(v))
	match key:
		"scale", "decorDensity", "particles":
			return "%d%%" % roundi(float(v) * 100.0)
		"viewDistance":
			return "%d m" % roundi(float(v))
		"aniso":
			return tr("settings.off") if int(v) <= 1 else "%dx" % int(v)
		"shadowLights":
			return "%d" % int(v)
	return "%d" % int(v) if absf(float(v) - roundf(float(v))) < 0.001 else str(v)


## A preset: in game it rebuilds the world when it changes anything the live path cannot (scale, shadows ... apply
## at once otherwise).
func _tier(t: int) -> void:
	if t == Settings.quality and not Settings.gfx_custom and (ui.menu_mode or Sim.player() == null or t == ArtDirector.tier):
		return
	var tree: SceneTree = get_tree()
	Settings.set_tier(t)
	_after_change(true, tree)


func _gfx(key: String, v: Variant) -> void:
	var tree: SceneTree = get_tree()
	Settings.set_gfx(key, v)
	_after_change(false, tree)


## After a change: live keys apply now (checked against the stored values), then the settings are saved (Settings.apply
## rebuilds the open window with the final state); the rest is pending (detail keys) or reloaded at once (a preset).
func _after_change(reload_now: bool, tree: SceneTree) -> void:
	_gfx_warn = ""
	var re: PackedStringArray = []
	if not ui.menu_mode and Sim.player() != null and ArtDirector.current != null:
		re = ArtDirector.current.apply_live(Settings.graphics(), Settings.quality)
		if re.is_empty() and (ArtDirector.applied != Settings.graphics() or ArtDirector.tier != Settings.quality):
			_gfx_warn = tr("settings.gfx_mismatch")
			push_error("graphics: applied values differ from the stored ones")
	Settings.apply()
	if not re.is_empty() and reload_now:
		_reload_now(tree)
		return
	_rebuild()


func _reload_now(tree: SceneTree = null) -> void:
	var err: Error = reload_world(tree if tree != null else get_tree())
	if err != OK:
		_gfx_warn = tr("settings.quality_failed") % err
		_rebuild()


## Settings.apply() may have rebuilt this window already (changed signal): build only while in the tree.
func _rebuild() -> void:
	if is_inside_tree():
		build()


## Görev 08 (H1) / 09: rebuild the world at the stored graphics settings = hidden slot + scene reload; main.gd starts
## the reloaded world at Settings.quality / Settings.graphics(). A failed slot write is reported (push_error + the
## returned error, shown in the window), never silent; the settings are kept and apply at the next start.
static func reload_world(tree: SceneTree) -> Error:
	if Sim.player() == null:
		return OK
	var err: Error = Save.write(RELOAD_SLOT)
	if err != OK:
		push_error("graphics change: reload slot write failed (%d)" % err)
		return err
	GameUi.restart(tree, RELOAD_SLOT, false)
	return OK


## Old entry (tests, Görev 08): store tier q and rebuild.
static func switch_quality(tree: SceneTree, q: int) -> Error:
	Settings.set_tier(q)
	Settings.apply()
	return reload_world(tree)
