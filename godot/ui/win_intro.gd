class_name IntroWindow
extends VBoxContainer
## Opening story (TS R11 intro, Aşama 26 parity): data/intro.json pages shown in order on the first new game
## (Settings.intro_seen), replayed from Settings. Texts from the loc table intro.<n>.title / .text (English; the
## placeholders of intro.json until the real story text comes). Next / Skip; the last page starts the game.

var ui: GameUi
var page: int = 0


func _init(p_ui: GameUi) -> void:
	ui = p_ui


func build() -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	var k: float = ui.k
	var n: int = (Data.json("intro").get("pages", []) as Array).size()
	add_theme_constant_override("separation", int(16.0 * k))
	var top: Control = Control.new()
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(top)
	var title: Label = UiTheme.label(tr("intro.%d.title" % (page + 1)), UiTheme.TITLE * 1.3, k, UiTheme.ACCENT)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var text: Label = UiTheme.label(tr("intro.%d.text" % (page + 1)), UiTheme.BODY * 1.15, k)
	text.name = "Text"
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.custom_minimum_size = Vector2(minf(ui.size.x * 0.7, 1100.0 * k), 0)
	text.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(text)
	var dots: Label = UiTheme.label("● ".repeat(page + 1) + "○ ".repeat(maxi(0, n - page - 1)), UiTheme.LABEL, k, UiTheme.TEXT_DIM)
	dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(dots)
	var bottom: Control = Control.new()
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(bottom)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(24.0 * k))
	var skip: Button = UiKit.button(tr("intro.skip"), k, ui.touch, _finish, 220.0 * k)
	skip.name = "Skip"
	row.add_child(skip)
	var last: bool = page >= n - 1
	var nxt: Button = UiKit.button(tr("intro.start") if last else tr("intro.next"), k, ui.touch, _next, 220.0 * k)
	nxt.name = "Next"
	row.add_child(nxt)
	add_child(row)


func _next() -> void:
	var n: int = (Data.json("intro").get("pages", []) as Array).size()
	if page >= n - 1:
		_finish()
		return
	page += 1
	build()


func _finish() -> void:
	if not Settings.intro_seen:
		Settings.intro_seen = true
		Settings.save_file()
	ui.close()
