class_name EconOps
extends RefCounted
## Economy (port of src/sim/economy.ts + craft.ts; economy.json, skills.json ranks[].cost, recipes.json). Prices
## (gold per unit): the golem sells for `sell`, buys for ceil(sell x buyMult). Trader stock is sim state (w.shops):
## full on first use, refilled every restockSec. Trades, rank upgrades and crafting are commands checked here.

static func sell_price(w: SimWorld, mat: String) -> int:
	return int((w.data.economy["sell"] as Dictionary).get(mat, 0))


static func buy_price(w: SimWorld, mat: String) -> int:
	return int(ceil(float(sell_price(w, mat)) * float(w.data.economy["buyMult"]) - 1e-9))


static func trade_materials(w: SimWorld) -> Array[String]:
	var out: Array[String] = []
	for m: String in w.data.economy["sell"]:
		if w.data.materials.has(m):
			out.append(m)
	return out


static func shop_of(w: SimWorld, npc: String) -> Dictionary:
	var s: Dictionary = w.shops.get(npc, {})
	if s.is_empty() or w.tick >= int(s["restockAt"]):
		s = {"stock": (w.data.economy["stock"] as Dictionary).duplicate(),
			"restockAt": w.tick + maxi(1, int(I32.js_round(float(w.data.economy["restockSec"]) * float(SimWorld.TICK_RATE))))}
		w.shops[npc] = s
	return s


static func restock_in(w: SimWorld, npc: String) -> float:
	return maxf(0.0, float(int(shop_of(w, npc)["restockAt"]) - w.tick) / float(SimWorld.TICK_RATE))


## One trade with trader npc (reach checked by the caller). All or nothing.
## "ok" | "unknown" | "count" | "gold" | "stock" | "full" | "materials" | "goldCap".
static func trade(w: SimWorld, e: SimEntity, npc: String, mat: String, count: int, buy: bool) -> String:
	if not w.data.materials.has(mat) or not (w.data.economy["sell"] as Dictionary).has(mat):
		return "unknown"
	var n: int = count
	if n <= 0 or n > 999:
		return "count"
	if buy:
		var shop: Dictionary = shop_of(w, npc)
		var cost: int = buy_price(w, mat) * n
		if int(shop["stock"].get(mat, 0)) < n:
			return "stock"
		if e.gold < cost:
			return "gold"
		if not Loot.can_take_material(w, e.inventory, e.materials, mat):
			return "full"
		e.gold -= cost
		e.materials[mat] = int(e.materials.get(mat, 0)) + n
		shop["stock"][mat] = int(shop["stock"][mat]) - n
		w.events.append({"type": "trade", "id": e.id, "npc": npc, "material": mat, "count": n, "buy": true, "gold": -cost})
		return "ok"
	if int(e.materials.get(mat, 0)) < n:
		return "materials"
	var pay: int = sell_price(w, mat) * n
	if e.gold + pay > w.data.gold_cap:
		return "goldCap"
	var left: int = int(e.materials[mat]) - n
	if left > 0:
		e.materials[mat] = left
	else:
		e.materials.erase(mat)
	Loot.add_gold(w, e, pay)
	w.events.append({"type": "trade", "id": e.id, "npc": npc, "material": mat, "count": n, "buy": false, "gold": pay})
	return "ok"


## Next rank of a skill for golem e: {rank, level, gold, materials} or {} at the top.
static func next_rank(w: SimWorld, e: SimEntity, skill: String) -> Dictionary:
	var def: Dictionary = w.data.skills_by_id.get(skill, {})
	if def.is_empty():
		return {}
	var cur: int = int(e.skill_ranks.get(skill, 1))
	var ranks: Array = def["ranks"]
	if cur >= ranks.size():
		return {}
	var r: Dictionary = ranks[cur]
	var cost: Dictionary = r.get("cost", {})
	return {"rank": cur + 1, "level": int(r["unlock"]["level"]), "gold": int(cost.get("gold", 0)), "materials": (cost.get("materials", {}) as Dictionary).duplicate()}


## "ok" | "unknown" | "max" | "locked" | "level" | "gold" | "materials".
static func rank_up_check(w: SimWorld, e: SimEntity, skill: String) -> String:
	var def: Dictionary = w.data.skills_by_id.get(skill, {})
	if def.is_empty():
		return "unknown"
	var nx: Dictionary = next_rank(w, e, skill)
	if nx.is_empty():
		return "max"
	if e.level < int(def["unlockLevel"]):
		return "locked"
	if e.level < int(nx["level"]):
		return "level"
	if e.gold < int(nx["gold"]):
		return "gold"
	for m: String in nx["materials"]:
		if int(e.materials.get(m, 0)) < int(nx["materials"][m]):
			return "materials"
	return "ok"


static func rank_up(w: SimWorld, e: SimEntity, skill: String) -> String:
	var why: String = rank_up_check(w, e, skill)
	if why != "ok":
		w.events.append({"type": "rankUp", "id": e.id, "skill": skill, "rank": int(e.skill_ranks.get(skill, 1)), "result": why})
		return why
	var nx: Dictionary = next_rank(w, e, skill)
	e.gold -= int(nx["gold"])
	for m: String in nx["materials"]:
		var left: int = int(e.materials.get(m, 0)) - int(nx["materials"][m])
		if left > 0:
			e.materials[m] = left
		else:
			e.materials.erase(m)
	e.skill_ranks[skill] = int(nx["rank"])
	for i: int in e.skill_ids.size():
		var d: Dictionary = w.data.skills_by_id.get(e.skill_ids[i], {})
		if not d.is_empty():
			e.skill_cd_total[i] = w.skill_cooldown_ticks(e, d)
	w.events.append({"type": "rankUp", "id": e.id, "skill": skill, "rank": int(nx["rank"]), "result": "ok"})
	return "ok"


## Trader / master NPC in reach of e that opens `open`.
static func npc_in_reach(w: SimWorld, e: SimEntity, npc: String, open: String) -> bool:
	if str(w.data.npcs_by_id.get(npc, {}).get("open", "")) != open:
		return false
	for it: Dictionary in w.interactables:
		if str(it.get("npc", "")) == npc:
			return SimMath.hypot(e.x - float(it["wx"]), e.z - float(it["wz"])) <= float(it["range"]) + 1.0
	return false


# --- crafting ---

static func missing_for(mats: Dictionary, recipe: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for m: String in recipe["cost"]:
		var have: int = int(mats.get(m, 0))
		if have < int(recipe["cost"][m]):
			out[m] = int(recipe["cost"][m]) - have
	return out


## "ok" | "unknown" | "materials" | "inventoryFull".
static func can_craft(w: SimWorld, e: SimEntity, limb: String) -> String:
	var r: Dictionary = w.data.recipes_by_limb.get(limb, {})
	if r.is_empty():
		return "unknown"
	if not missing_for(e.materials, r).is_empty():
		return "materials"
	var freed: int = 0
	for m: String in r["cost"]:
		if int(e.materials.get(m, 0)) <= int(r["cost"][m]):
			freed += 1
	if Loot.slots_used(e.inventory, e.materials) - freed + 1 > int(w.data.loot["inventorySlots"]):
		return "inventoryFull"
	return "ok"


## Craft command (smith NPC in reach, village not invaded). Event crafted {result}.
static func craft(w: SimWorld, e: SimEntity, limb: String) -> void:
	var st: Dictionary = VillageSys.nearest_interactable(w, e.x, e.z, true)
	if st.is_empty():
		w.events.append({"type": "crafted", "id": e.id, "limb": limb, "result": "noStation"})
		return
	if not VillageSys.station_open(w, str(st["village"])):
		w.events.append({"type": "crafted", "id": e.id, "limb": limb, "result": "invaded"})
		return
	var res: String = can_craft(w, e, limb)
	if res == "ok":
		var r: Dictionary = w.data.recipes_by_limb[limb]
		for m: String in r["cost"]:
			var left: int = int(e.materials.get(m, 0)) - int(r["cost"][m])
			if left > 0:
				e.materials[m] = left
			else:
				e.materials.erase(m)
		e.inventory.append(limb)
	w.events.append({"type": "crafted", "id": e.id, "limb": limb, "result": res})
