class_name SkillsWindow
extends VBoxContainer
## Skills (Aşama 24): the four skills with rank, unlock level, cooldown at the current rank and a short text.
## Raising a rank is done by the Master in the village (Aşama 25).

var ui: GameUi


func _init(p_ui: GameUi) -> void:
	ui = p_ui


func build() -> void:
	var k: float = ui.k
	var p: SimEntity = Sim.player()
	var col: VBoxContainer = WinLists.column(k)
	col.name = "List"
	for d: Dictionary in Sim.data.skills:
		var id: String = str(d["id"])
		var ranks: Array = d.get("ranks", [])
		var rank: int = int(p.skill_ranks.get(id, 1))
		var r: Dictionary = SimData.skill_rank(d, rank)
		var unlock: int = int(d["unlockLevel"])
		var locked: bool = p.level < unlock
		var cd: float = float(d["cooldown"]) * float(r.get("cooldown", 1.0))
		var lines: Array = [[tr("skill." + id), UiTheme.TEXT_DIM if locked else UiTheme.TEXT, UiTheme.TITLE]]
		lines.append([("%s · " % tr("skills.locked") if locked else "") + tr("skills.unlock") % unlock, UiTheme.DANGER if locked else UiTheme.TEXT_DIM, UiTheme.LABEL])
		lines.append(["%s · %s" % [tr("skills.rank") % [rank, maxi(1, ranks.size())], tr("skills.cooldown") % cd], UiTheme.TEXT, UiTheme.LABEL])
		lines.append([tr("skill." + id + ".desc"), UiTheme.TEXT_DIM])
		col.add_child(WinLists.card(k, lines))
	add_child(UiKit.scroll(col))
	add_child(UiTheme.label(tr("skills.note"), UiTheme.BODY, k, UiTheme.TEXT_DIM))
