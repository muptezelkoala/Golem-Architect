class_name PauseWindow
extends CenterContainer
## Pause (Aşama 24): Resume, Save, Load, Settings, Main Menu (confirm: progress since the last save is lost).

var ui: GameUi


func _init(p_ui: GameUi) -> void:
	ui = p_ui


func build() -> void:
	var k: float = ui.k
	var t: float = ui.touch
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", int(12.0 * k))
	for it: Array in [["resume", ui.close], ["save", ui.open.bind("saves_save")], ["load", ui.open.bind("saves_load")], ["settings", ui.open.bind("settings")], ["main_menu", _menu]]:
		var b: Button = UiKit.button(tr("pause." + str(it[0])), k, t, it[1], 320.0 * k)
		b.name = str(it[0])
		v.add_child(b)
	add_child(v)


func _menu() -> void:
	UiKit.confirm(self, tr("pause.menu_confirm"), ui.k, ui.touch, func() -> void: GameUi.restart(get_tree(), "", true))
