class_name QuestSys
extends RefCounted
## Quests (port of src/sim/quests.ts, quests.json). The log lives on the golem (sim state, saved) so kill / craft /
## reach progress is counted inside the tick and dialog actions are commands. Rewards that do not fit go to the
## pending loot queue (never lost). Objective kinds: kill, collect, deliver, craft, reach, clear.

static func log_of(p: SimEntity) -> Dictionary:
	if not p.quests.has("q"):
		p.quests = {"q": {}, "flags": [], "cd": {}}
	return p.quests


static func has_flag(p: SimEntity, f: String) -> bool:
	return (log_of(p)["flags"] as Array).has(f)


static func add_flag(p: SimEntity, f: String) -> void:
	var fl: Array = log_of(p)["flags"]
	if not fl.has(f):
		fl.append(f)


## [have, need] of one objective.
static func progress(w: SimWorld, o: Dictionary, p: int, mats: Dictionary) -> Array:
	match str(o["type"]):
		"kill", "craft":
			return [mini(p, int(o["count"])), int(o["count"])]
		"collect":
			return [mini(int(mats.get(o["material"], 0)), int(o["count"])), int(o["count"])]
		"clear":
			var n: int = VillageSys.raider_total(w, str(o["village"]))
			return [mini(p, n), n]
	return [1 if p > 0 else 0, 1]


static func objective_done(w: SimWorld, o: Dictionary, p: int, mats: Dictionary) -> bool:
	var hn: Array = progress(w, o, p, mats)
	return int(hn[0]) >= int(hn[1])


## "none" | "active" | "ready" | "done".
static func status(w: SimWorld, p: SimEntity, id: String) -> String:
	var q: Dictionary = log_of(p)["q"]
	var def: Dictionary = w.data.quests_by_id.get(id, {})
	if not q.has(id) or def.is_empty():
		return "none"
	var e: Dictionary = q[id]
	if e["s"] == "done":
		return "done"
	var objs: Array = def["objectives"]
	for i: int in objs.size():
		if not objective_done(w, objs[i], int((e["p"] as Array)[i]) if i < (e["p"] as Array).size() else 0, p.materials):
			return "active"
	return "ready"


static func delivery_of(def: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for o: Dictionary in def["objectives"]:
		if o["type"] == "deliver":
			for m: String in o["materials"]:
				out[m] = int(out.get(m, 0)) + int(o["materials"][m])
	return out


static func has_materials(mats: Dictionary, need: Dictionary) -> bool:
	for m: String in need:
		if int(mats.get(m, 0)) < int(need[m]):
			return false
	return true


static func can_deliver(w: SimWorld, p: SimEntity, id: String) -> bool:
	var q: Dictionary = log_of(p)["q"]
	var def: Dictionary = w.data.quests_by_id.get(id, {})
	if not q.has(id) or q[id]["s"] != "active" or def.is_empty():
		return false
	var objs: Array = def["objectives"]
	var open: bool = false
	for i: int in objs.size():
		if objs[i]["type"] == "deliver" and not int(q[id]["p"][i]) > 0:
			open = true
	return open and has_materials(p.materials, delivery_of(def))


## One dialog action for golem p talking to NPC npc. Returns "ok" | "unknown" | "notGiver" | "state" | "materials".
static func apply_action(w: SimWorld, p: SimEntity, npc: String, a: Dictionary) -> String:
	var lg: Dictionary = log_of(p)
	if a.has("setFlag"):
		add_flag(p, str(a["setFlag"]))
		return "ok"
	if a.has("open"):
		return "ok"
	var id: String = str(a["startQuest"] if a.has("startQuest") else (a["completeQuest"] if a.has("completeQuest") else a.get("deliver", "")))
	var def: Dictionary = w.data.quests_by_id.get(id, {})
	if def.is_empty():
		return "unknown"
	var q: Dictionary = lg["q"]
	if a.has("startQuest"):
		if def.get("giver") != null and def["giver"] != npc:
			return "notGiver"
		if q.has(id):
			return "state"
		var pz: Array = []
		for o: Dictionary in def["objectives"]:
			pz.append(0)
		q[id] = {"s": "active", "p": pz}
		w.events.append({"type": "quest", "id": p.id, "quest": id, "what": "start"})
		return "ok"
	if def.get("turnIn") != null and def["turnIn"] != npc:
		return "notGiver"
	if a.has("deliver"):
		if not can_deliver(w, p, id):
			return "materials" if q.has(id) and q[id]["s"] == "active" else "state"
		var need: Dictionary = delivery_of(def)
		for m: String in need:
			var left: int = int(p.materials.get(m, 0)) - int(need[m])
			if left > 0:
				p.materials[m] = left
			else:
				p.materials.erase(m)
		var objs: Array = def["objectives"]
		for i: int in objs.size():
			if objs[i]["type"] == "deliver":
				q[id]["p"][i] = 1
		w.events.append({"type": "quest", "id": p.id, "quest": id, "what": "deliver"})
		return "ok"
	if status(w, p, id) != "ready":
		return "state"
	_complete(w, p, def)
	return "ok"


static func _reward(w: SimWorld, p: SimEntity, id: String, n: int) -> void:
	if n <= 0:
		return
	var got: int = Loot.give_or_drop(w, p, id, n, p.x, p.z)
	if got > 0:
		w.events.append({"type": "lootGain", "id": p.id, "material": id, "count": got, "from": "quest"})


## Mark done and pay the rewards (XP, gold, materials; what does not fit waits in the pending queue).
static func _complete(w: SimWorld, p: SimEntity, def: Dictionary) -> void:
	var lg: Dictionary = log_of(p)
	var id: String = str(def["id"])
	lg["q"][id] = {"s": "done", "p": (lg["q"][id]["p"] as Array).duplicate() if lg["q"].has(id) else []}
	w.events.append({"type": "quest", "id": p.id, "quest": id, "what": "done"})
	var r: Dictionary = def["rewards"]
	if r.has("xp"):
		ProgressSys.add_xp(w, p, float(r["xp"]))
	if r.has("gold"):
		_reward(w, p, "gold", int(r["gold"]))
	if def.get("repeatable") == true:
		lg["cd"][id] = maxi(1, int(I32.js_round(float(def.get("cooldownSec", 0)) * float(SimWorld.TICK_RATE))))
	for m: String in r.get("materials", {}):
		_reward(w, p, m, int(r["materials"][m]))
	var vr: Dictionary = r.get("village", {})
	if str(vr.get("action", "")) == "repair":
		VillageSys.start_repair(w, str(vr["id"]))


static func _has_active(lg: Dictionary) -> bool:
	for id: String in lg["q"]:
		if lg["q"][id]["s"] == "active":
			return true
	return false


## End of every tick: cooldowns, kill / craft counts from this tick's events, reach / clear objectives, newly ready
## quests (a quest without a turn-in NPC completes itself).
static func quest_system(w: SimWorld) -> void:
	for p: SimEntity in w.entities.values():
		if p.kind != "player" or p.quests.is_empty():
			continue
		var cd: Dictionary = p.quests["cd"]
		for id: String in cd.keys():
			cd[id] = int(cd[id]) - 1
			if int(cd[id]) <= 0:
				cd.erase(id)
				if p.quests["q"].has(id) and p.quests["q"][id]["s"] == "done":
					p.quests["q"].erase(id)
	var r2: float = float(w.data.levels["shareRange"]) * float(w.data.levels["shareRange"])
	var n: int = w.events.size()
	for p: SimEntity in w.entities.values():
		if p.kind != "player" or p.quests.is_empty() or not _has_active(p.quests):
			continue
		var q: Dictionary = p.quests["q"]
		var was: Dictionary = {}
		for id: String in q:
			if q[id]["s"] == "active":
				was[id] = status(w, p, id)
		for k: int in n:
			var ev: Dictionary = w.events[k]
			if ev["type"] == "death":
				var e: SimEntity = w.get_entity(int(ev["id"]))
				if e == null or e.kind != "enemy" or not w.is_alive(p):
					continue
				var dx: float = p.x - float(ev["x"])
				var dz: float = p.z - float(ev["z"])
				if dx * dx + dz * dz > r2:
					continue
				_bump(w, p, "kill", e.def_id)
			elif ev["type"] == "crafted" and int(ev["id"]) == p.id and ev["result"] == "ok":
				_bump(w, p, "craft", str(ev["limb"]))
		for id: String in was.keys():
			var def: Dictionary = w.data.quests_by_id[id]
			var e2: Dictionary = q[id]
			var objs: Array = def["objectives"]
			for i: int in objs.size():
				var o: Dictionary = objs[i]
				if o["type"] == "reach" and not int(e2["p"][i]) > 0:
					var vd: Dictionary = VillageSys.def_of(w, str(o.get("village", "")))
					var x: float = float(vd["x"]) if not vd.is_empty() else float(o.get("x", 0.0))
					var z: float = float(vd["z"]) if not vd.is_empty() else float(o.get("z", 0.0))
					if SimMath.hypot(p.x - x, p.z - z) <= float(o["r"]):
						e2["p"][i] = 1
						w.events.append({"type": "quest", "id": p.id, "quest": id, "what": "progress"})
				elif o["type"] == "clear":
					var kk: int = VillageSys.village_kills(w, str(o["village"]))
					if kk != int(e2["p"][i]):
						e2["p"][i] = kk
						w.events.append({"type": "quest", "id": p.id, "quest": id, "what": "progress"})
			if status(w, p, id) == "ready" and was[id] != "ready":
				if def.get("turnIn") == null:
					_complete(w, p, def)
				else:
					w.events.append({"type": "quest", "id": p.id, "quest": id, "what": "ready"})


static func _bump(w: SimWorld, p: SimEntity, kind: String, what: String) -> void:
	var q: Dictionary = p.quests["q"]
	for id: String in q:
		if q[id]["s"] != "active":
			continue
		var objs: Array = w.data.quests_by_id[id]["objectives"]
		for i: int in objs.size():
			var o: Dictionary = objs[i]
			if o["type"] != kind or int(q[id]["p"][i]) >= int(o["count"]):
				continue
			var key: String = "enemy" if kind == "kill" else "limb"
			if o.get(key) != null and o[key] != what:
				continue
			q[id]["p"][i] = int(q[id]["p"][i]) + 1
			w.events.append({"type": "quest", "id": p.id, "quest": id, "what": "progress"})


static func cooldown_sec(p: SimEntity, id: String) -> float:
	return float(int(log_of(p)["cd"].get(id, 0))) / float(SimWorld.TICK_RATE)


## Quest that leads to `id` (its next), or {}.
static func _prev_of(w: SimWorld, id: String) -> Dictionary:
	for q: Dictionary in w.data.quests:
		if q.get("next") == id:
			return q
	return {}


## Can `id` be offered now: not started and the quest before it in its chain is done.
static func available(w: SimWorld, p: SimEntity, id: String) -> bool:
	if status(w, p, id) != "none":
		return false
	var pr: Dictionary = _prev_of(w, id)
	return pr.is_empty() or status(w, p, str(pr["id"])) == "done"


## "!" (can give), "?" (can hand in) or "".
static func marker(w: SimWorld, p: SimEntity, npc: String) -> String:
	var give: bool = false
	for q: Dictionary in w.data.quests:
		var id: String = str(q["id"])
		if q.get("turnIn") == npc and log_of(p)["q"].has(id) and log_of(p)["q"][id]["s"] == "active" and (status(w, p, id) == "ready" or can_deliver(w, p, id)):
			return "?"
		if q.get("giver") == npc and available(w, p, id):
			give = true
	return "!" if give else ""


## Active quests (log order) then done ones: [{id, status, objectives: [{key, have, need, done, mat?}]}].
static func list(w: SimWorld, p: SimEntity) -> Dictionary:
	var act: Array = []
	var done: Array = []
	var lg: Dictionary = log_of(p)
	for id: String in lg["q"]:
		var def: Dictionary = w.data.quests_by_id.get(id, {})
		if def.is_empty():
			continue
		var e: Dictionary = lg["q"][id]
		var objs: Array = []
		var defs: Array = def["objectives"]
		for i: int in defs.size():
			var o: Dictionary = defs[i]
			var pr: int = int(e["p"][i]) if i < (e["p"] as Array).size() else 0
			if o["type"] == "deliver" and not pr > 0 and e["s"] != "done":
				for m: String in o["materials"]:
					var have: int = mini(int(p.materials.get(m, 0)), int(o["materials"][m]))
					objs.append({"key": "obj.deliver", "mat": m, "have": have, "need": int(o["materials"][m]), "done": have >= int(o["materials"][m])})
				continue
			var hn: Array = progress(w, o, pr, p.materials)
			if e["s"] == "done":
				hn = [hn[1], hn[1]]
			objs.append({"key": "obj." + id + "." + str(i), "have": int(hn[0]), "need": int(hn[1]), "done": int(hn[0]) >= int(hn[1])})
		var item: Dictionary = {"id": id, "status": status(w, p, id), "turn_in": def.get("turnIn"), "objectives": objs}
		(done if e["s"] == "done" else act).append(item)
	return {"active": act, "done": done}
