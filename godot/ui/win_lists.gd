class_name WinLists
extends RefCounted
## Shared layout for the text windows (Quests, Codex, Skills): a scrolling column of cards.


static func card(k: float, lines: Array) -> PanelContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", int(3.0 * k))
	for i: int in lines.size():
		var ln: Array = lines[i]
		var l: Label = UiTheme.label(str(ln[0]), float(ln[2]) if ln.size() > 2 else UiTheme.BODY, k, ln[1])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	return UiKit.panel(v, k)


static func column(k: float) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", int(10.0 * k))
	return v
