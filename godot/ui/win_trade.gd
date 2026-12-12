class_name TradeWindow
extends VBoxContainer
## Trade (Aşama 25): Buy / Sell toggle, one row per trade material (name left; price, stock or carried right), a
## bottom bar with the amount (1 / 5 / 10 / all) and the confirm button. Prices and stock come from the sim
## (economy.json: you sell for the base price, buy at ×2.5; stock refills every 300 s).

var ui: GameUi


func _init(p_ui: GameUi) -> void:
	ui = p_ui


func build() -> void:
	var k: float = ui.k
	var p: SimEntity = Sim.player()
	var w: SimWorld = Sim.world
	var top: HBoxContainer = HBoxContainer.new()
	for mode: String in ["buy", "sell"]:
		var b: Button = UiKit.button(tr("trade." + mode), k, ui.touch, _mode.bind(mode == "buy"), ui.touch * 2.0)
		b.name = "Mode_" + mode
		if (mode == "buy") == ui.trade_buy:
			b.add_theme_stylebox_override("normal", UiTheme.box(UiTheme.PANEL_HI, UiTheme.ACCENT, 6.0 * k, 10.0 * k))
		top.add_child(b)
	var gold: Label = UiTheme.label(tr("trade.gold") % p.gold, UiTheme.BODY, k, UiTheme.GOLD)
	gold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gold.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gold.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(gold)
	add_child(top)
	var shop: Dictionary = EconOps.shop_of(w, ui.npc_id)
	var col: VBoxContainer = WinLists.column(k)
	col.name = "List"
	col.add_theme_constant_override("separation", int(4.0 * k))
	for m: String in EconOps.trade_materials(w):
		var have: int = int(p.materials.get(m, 0))
		var stock: int = int(shop["stock"].get(m, 0))
		var right: String = ""
		var dim: bool = false
		if ui.trade_buy:
			right = "%s · %s" % [tr("trade.price") % EconOps.buy_price(w, m), tr("trade.sold_out") if stock <= 0 else tr("trade.stock") % stock]
			dim = stock <= 0
		else:
			right = "%s · %s" % [tr("trade.price") % EconOps.sell_price(w, m), tr("trade.you_have") % have]
			dim = have <= 0
		var b2: Button = UiKit.row(tr("material." + m), right, k, ui.touch * 0.85, UiTheme.TEXT_DIM if dim else UiTheme.TEXT, _select.bind(m), m == ui.sel)
		b2.name = "Item_" + m
		col.add_child(b2)
	add_child(UiKit.scroll(col))
	add_child(_bar(k, p, w, shop))


func _qty(p: SimEntity, m: String, stock: int) -> int:
	var cap: int = stock if ui.trade_buy else int(p.materials.get(m, 0))
	return maxi(1, cap) if ui.trade_qty == 0 else ui.trade_qty


func _bar(k: float, p: SimEntity, w: SimWorld, shop: Dictionary) -> Control:
	var h: HBoxContainer = HBoxContainer.new()
	h.name = "Bar"
	var info: Label = UiTheme.label("", UiTheme.BODY, k, UiTheme.TEXT_DIM)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)
	if ui.trade_buy:
		info.text = tr("trade.restock") % int(EconOps.restock_in(w, ui.npc_id))
	if ui.sel == "" or not w.data.materials.has(ui.sel):
		return h
	for q: int in [1, 5, 10, 0]:
		var qb: Button = UiKit.button("×%d" % q if q > 0 else "∞", k, ui.touch, _set_qty.bind(q), ui.touch * 0.9)
		qb.name = "Qty%d" % q
		if q == ui.trade_qty:
			qb.add_theme_stylebox_override("normal", UiTheme.box(UiTheme.PANEL_HI, UiTheme.ACCENT, 6.0 * k, 10.0 * k))
		h.add_child(qb)
	var n: int = _qty(p, ui.sel, int(shop["stock"].get(ui.sel, 0)))
	var unit: int = EconOps.buy_price(w, ui.sel) if ui.trade_buy else EconOps.sell_price(w, ui.sel)
	var go: Button = UiKit.button("%s  %d g" % [tr("trade.buy" if ui.trade_buy else "trade.sell"), unit * n], k, ui.touch, _confirm.bind(n), ui.touch * 3.0)
	go.name = "Confirm"
	var can: bool = (ui.trade_buy and int(shop["stock"].get(ui.sel, 0)) >= n and p.gold >= unit * n) or (not ui.trade_buy and int(p.materials.get(ui.sel, 0)) >= n)
	go.disabled = not can
	h.add_child(go)
	return h


func _mode(buy: bool) -> void:
	ui.trade_buy = buy
	ui.refresh()


func _select(m: String) -> void:
	ui.sel = m
	ui.refresh()


func _set_qty(q: int) -> void:
	ui.trade_qty = q
	ui.refresh()


func _confirm(n: int) -> void:
	Sim.command_now({"type": "Trade", "entity": Sim.player_id, "npc": ui.npc_id, "material": ui.sel, "count": n, "buy": ui.trade_buy})
	ui.refresh()
