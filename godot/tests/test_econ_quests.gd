extends GutTest
## Aşama 25 items 3-4: economy against the TS golden (docs/golden/economy.json), trade / rank / craft rules,
## quest chain through dialog actions, rewards that do not fit, repeatable cooldown, dialog routing, NPC markers.


func _w() -> SimWorld:
	var w: SimWorld = SimFixture.world(9)
	w.camp_sleep = false
	VillageSys.setup(w, {}, true)
	return w


func _at_npc(w: SimWorld, g: SimEntity, npc: String) -> void:
	var n: Dictionary = w.data.npcs_by_id[npc]
	var vd: Dictionary = VillageSys.def_of(w, str(n["village"]))
	var sp: Dictionary = VillageSys.npc_spot(n, w.village_state)
	g.x = float(vd["x"]) + float(sp["x"])
	g.z = float(vd["z"]) + float(sp["z"])


func _act(w: SimWorld, g: SimEntity, npc: String, a: Dictionary) -> void:
	_at_npc(w, g, npc)
	w._apply({"type": "Dialog", "entity": g.id, "npc": npc, "action": a})


# --- economy golden ---

func test_economy_matches_ts_golden() -> void:
	var gold: Dictionary = GoldenIO.json("docs/golden/economy.json")
	assert_false(gold.is_empty(), "golden file readable")
	var w: SimWorld = _w()
	var mats: Array[String] = EconOps.trade_materials(w)
	assert_eq(mats.size(), (gold["sell"] as Dictionary).size())
	for m: String in mats:
		assert_eq(EconOps.sell_price(w, m), int(gold["sell"][m]), "sell " + m)
		assert_eq(EconOps.buy_price(w, m), int(gold["buy"][m]), "buy " + m)
	var ge: Dictionary = gold["economy"]
	assert_eq(int(w.data.economy["goldCap"]), int(ge["goldCap"]))
	assert_eq(float(w.data.economy["buyMult"]), float(ge["buyMult"]))
	assert_eq(int(w.data.economy["restockSec"]), int(ge["restockSec"]))
	assert_eq(w.data.economy["stock"], ge["stock"])
	for s: Dictionary in w.data.skills:
		var want: Array = gold["rankCosts"][s["id"]]
		var ranks: Array = s["ranks"]
		assert_eq(ranks.size(), want.size(), "ranks " + str(s["id"]))
		for i: int in ranks.size():
			assert_eq(int(ranks[i]["unlock"]["level"]), int(want[i]["unlock"]["level"]))
			var c: Variant = ranks[i].get("cost")
			var wc: Variant = want[i]["cost"]
			assert_eq(int((c as Dictionary).get("gold", 0)) if c != null else 0, int((wc as Dictionary).get("gold", 0)) if wc != null else 0)


# --- trade ---

func test_trade_rules_and_restock() -> void:
	var w: SimWorld = _w()
	VillageSys.force_state(w, "start", "repaired")
	var g: SimEntity = SimFixture.golem(w, 17.0, -17.0)
	_at_npc(w, g, "trader")
	g.gold = 100
	w._apply({"type": "Trade", "entity": g.id, "npc": "trader", "material": "iron", "count": 2, "buy": true})
	assert_eq(int(g.materials.get("iron", 0)), 2)
	assert_eq(g.gold, 100 - 2 * EconOps.buy_price(w, "iron"))
	assert_eq(int(EconOps.shop_of(w, "trader")["stock"]["iron"]), 8 - 2)
	w._apply({"type": "Trade", "entity": g.id, "npc": "trader", "material": "iron", "count": 1, "buy": false})
	assert_eq(int(g.materials["iron"]), 1)
	assert_eq(g.gold, 100 - 2 * EconOps.buy_price(w, "iron") + EconOps.sell_price(w, "iron"))
	# Not enough gold / stock: nothing changes.
	g.gold = 1
	assert_eq(EconOps.trade(w, g, "trader", "iron", 1, true), "gold")
	g.gold = 99999
	assert_eq(EconOps.trade(w, g, "trader", "iron", 50, true), "stock")
	assert_eq(EconOps.trade(w, g, "trader", "wood", 1, false), "materials")
	# Out of reach: the command does nothing.
	g.x += 30.0
	var before: int = g.gold
	w._apply({"type": "Trade", "entity": g.id, "npc": "trader", "material": "wood", "count": 1, "buy": true})
	assert_eq(g.gold, before)
	# Stock refills after restockSec.
	w.tick += 300 * 30 + 1
	assert_eq(int(EconOps.shop_of(w, "trader")["stock"]["iron"]), 8)


func test_sell_respects_gold_cap() -> void:
	var w: SimWorld = _w()
	var g: SimEntity = SimFixture.golem(w, 0.0, 0.0)
	g.materials = {"iron": 5}
	g.gold = w.data.gold_cap - 3
	assert_eq(EconOps.trade(w, g, "trader", "iron", 1, false), "goldCap")
	assert_eq(int(g.materials["iron"]), 5)


# --- rank up ---

func test_rank_up_costs_gold_and_level() -> void:
	var w: SimWorld = _w()
	VillageSys.force_state(w, "start", "repaired")
	var g: SimEntity = SimFixture.golem(w, 17.0, -17.0, 1)
	_at_npc(w, g, "master")
	var sk: String = str(w.data.skills[0]["id"])
	var nx: Dictionary = EconOps.next_rank(w, g, sk)
	assert_false(nx.is_empty())
	assert_ne(EconOps.rank_up_check(w, g, sk), "ok")
	g.level = maxi(g.level, int(nx["level"]))
	g.gold = int(nx["gold"])
	for m: String in nx["materials"]:
		g.materials[m] = int(nx["materials"][m])
	w._apply({"type": "RankUp", "entity": g.id, "npc": "master", "skill": sk})
	assert_eq(int(g.skill_ranks[sk]), 2)
	assert_eq(g.gold, 0)


# --- quests ---

func test_q1_chain_and_repair_start() -> void:
	var w: SimWorld = _w()
	var g: SimEntity = SimFixture.golem(w, 17.0, -17.0)
	_at_npc(w, g, "elder")
	_act(w, g, "elder", {"startQuest": "clear_raiders"})
	assert_eq(QuestSys.status(w, g, "clear_raiders"), "active")
	# Wrong giver: refused.
	assert_eq(QuestSys.apply_action(w, g, "smith", {"startQuest": "gather_wood"}), "notGiver")
	for e: SimEntity in w.entities.values():
		if e.kind == "enemy" and e.camp_id == "raid_start":
			w.kill(e.id)
	SimFixture.step(w, 4)
	assert_eq(w.village_state, "cleared")
	assert_eq(QuestSys.status(w, g, "clear_raiders"), "ready")
	assert_eq(QuestSys.marker(w, g, "elder"), "?")
	var xp0: float = g.xp
	_act(w, g, "elder", {"completeQuest": "clear_raiders"})
	assert_eq(QuestSys.status(w, g, "clear_raiders"), "done")
	assert_gt(g.xp + float(g.level), xp0 + 1.0)
	assert_eq(int(g.materials.get("wood", 0)), 4)
	_act(w, g, "elder", {"startQuest": "return_goods"})
	g.materials = {"wood": 10, "stone": 8, "iron": 5}
	assert_true(QuestSys.can_deliver(w, g, "return_goods"))
	_act(w, g, "elder", {"deliver": "return_goods"})
	assert_eq(QuestSys.status(w, g, "return_goods"), "ready")
	_act(w, g, "elder", {"completeQuest": "return_goods"})
	assert_eq(w.village_state, "repairing")
	assert_true(g.materials.is_empty())


func test_reward_that_does_not_fit_waits_in_pending_queue() -> void:
	var w: SimWorld = _w()
	var g: SimEntity = SimFixture.golem(w, 17.0, -17.0)
	_at_npc(w, g, "elder")
	# Fill every place with other materials: the quest's wood / stone reward cannot be stored.
	var fillers: Array[String] = []
	for m: String in w.data.materials:
		if m != "wood" and m != "stone":
			fillers.append(m)
	var slots: int = int(w.data.loot["inventorySlots"])
	for i: int in slots:
		g.inventory.append("head_rare")
	_act(w, g, "elder", {"startQuest": "clear_raiders"})
	for e: SimEntity in w.entities.values():
		if e.kind == "enemy" and e.camp_id == "raid_start":
			w.kill(e.id)
	SimFixture.step(w, 4)
	_act(w, g, "elder", {"completeQuest": "clear_raiders"})
	assert_eq(int(g.materials.get("wood", 0)), 0)
	var pend: int = 0
	for q: Dictionary in g.pending_loot:
		pend += int(q["n"])
	assert_eq(pend, 6, "wood 4 + stone 2 wait in the queue")
	# A place frees up: the queue moves in.
	g.inventory.clear()
	Loot.take_pending(w, g)
	assert_eq(int(g.materials.get("wood", 0)), 4)


func test_repeatable_quest_cooldown_and_gold() -> void:
	var w: SimWorld = _w()
	VillageSys.force_state(w, "start", "repaired")
	var g: SimEntity = SimFixture.golem(w, 17.0, -17.0)
	_at_npc(w, g, "gatherer")
	_act(w, g, "gatherer", {"startQuest": "gather_wood"})
	g.materials = {"wood": 12}
	_act(w, g, "gatherer", {"deliver": "gather_wood"})
	_act(w, g, "gatherer", {"completeQuest": "gather_wood"})
	assert_eq(g.gold, 25)
	assert_eq(QuestSys.status(w, g, "gather_wood"), "done")
	assert_almost_eq(QuestSys.cooldown_sec(g, "gather_wood"), 240.0, 0.1)
	for i: int in 240 * 30 + 2:
		QuestSys.quest_system(w)
	assert_eq(QuestSys.status(w, g, "gather_wood"), "none")


func test_kill_and_craft_objectives_count() -> void:
	var w: SimWorld = _w()
	var g: SimEntity = SimFixture.golem(w, 5.0, 5.0)
	g.quests = {"q": {"k": {"s": "active", "p": [0]}}, "flags": [], "cd": {}}
	w.data.quests_by_id["k"] = {"id": "k", "giver": null, "turnIn": null, "objectives": [{"type": "kill", "enemy": null, "count": 2}], "rewards": {"xp": 5}}
	var e1: SimEntity = w.spawn_enemy("minion", 6.0, 5.0)
	var e2: SimEntity = w.spawn_enemy("minion", 6.0, 6.0)
	w.kill(e1.id)
	w.kill(e2.id)
	QuestSys.quest_system(w)
	assert_eq(QuestSys.status(w, g, "k"), "done", "no turn-in NPC: completes itself")
	w.data.quests_by_id.erase("k")


# --- dialog ---

func test_dialog_routing_follows_state() -> void:
	var w: SimWorld = _w()
	var g: SimEntity = SimFixture.golem(w, 17.0, -17.0)
	var d: Dictionary = w.data.dialogs["elder"]
	assert_eq(str(DialogOps.resolve(w, g, d, "root")["id"]), "intro")
	QuestSys.add_flag(g, "escort_pending")
	assert_eq(str(DialogOps.resolve(w, g, d, "root")["id"]), "escort_intro")
	QuestSys.add_flag(g, "escort_go")
	assert_eq(str(DialogOps.resolve(w, g, d, "root")["id"]), "escort_walk")
	QuestSys.add_flag(g, "escort_done")
	assert_eq(str(DialogOps.resolve(w, g, d, "root")["id"]), "intro")
	VillageSys.force_state(w, "start", "cleared")
	assert_eq(str(DialogOps.resolve(w, g, d, "root")["id"]), "intro_cleared")


func test_every_dialog_text_has_a_key() -> void:
	for id: String in Sim_data().dialogs:
		var d: Dictionary = Sim_data().dialogs[id]
		for nid: String in d["nodes"]:
			var n: Dictionary = d["nodes"][nid]
			if n.has("text"):
				assert_ne(tr("dlg.%s.%s" % [id, nid]), "dlg.%s.%s" % [id, nid])
			for i: int in (n.get("choices", []) as Array).size():
				assert_ne(tr("dlg.%s.%s.c%d" % [id, nid, i]), "dlg.%s.%s.c%d" % [id, nid, i])


func Sim_data() -> SimData:
	return SimFixture.data()


func test_direct_npcs_skip_dialog() -> void:
	var w: SimWorld = _w()
	for id: String in ["smith", "trader", "master"]:
		assert_true(VillageSys.npc_direct(w, w.data.npcs_by_id[id]), id)
	for id2: String in ["elder", "gatherer"]:
		assert_false(VillageSys.npc_direct(w, w.data.npcs_by_id[id2]), id2)
