class_name VillageSys
extends RefCounted
## Village state machine (port of src/sim/village.ts, R2/R3; values in villages.json / npcs.json):
##   invaded --(every raider dead)--> cleared --(Q2 reward)--> repairing --(repair.totalSec)--> repaired
## invaded: the raiders (a camp that spawns once, never refills) live in the village, the safe zone is off, the
## workshop is closed, the elder waits outside. cleared: zone on, fires die down over extinguishSec, villagers
## stand outside, the elder is near the center. repairing: repair.stages stages over repair.totalSec; stage k is
## done at k * total / stages (event villageStage). The state and its tick count are sim state (saved).
## Also the NPC places / unlocks, interactables, golem-only blockers, the spawn rule and the elder's escort.

const ORDER: PackedStringArray = ["invaded", "cleared", "repairing", "repaired"]


static func idx(state: String) -> int:
	return ORDER.find(state)


static func at_least(state: String, from: String) -> bool:
	return idx(state) >= idx(from)


static func def_of(w: SimWorld, id: String) -> Dictionary:
	return w.data.villages_by_id.get(id, {})


static func raid_id(village_id: String) -> String:
	return "raid_" + village_id


## A village's raiders as a camp definition (world coordinates; empty when the village has none).
static func raid_camp_def(v: Dictionary) -> Dictionary:
	var r: Dictionary = v.get("raiders", {})
	if r.is_empty() or (r["members"] as Array).is_empty():
		return {}
	var pts: Array = []
	for p: Array in r["points"]:
		pts.append([float(v["x"]) + float(p[0]), float(v["z"]) + float(p[1])])
	var d: Dictionary = {"id": raid_id(str(v["id"])), "name": r["name"], "x": v["x"], "z": v["z"], "spread": 0,
		"members": r["members"], "points": pts, "once": true}
	if r.has("leashMargin"):
		d["leash"] = float(v["safeRadius"]) + float(r["leashMargin"])
		d["leashCenter"] = true
	return d


static func raider_total(w: SimWorld, id: String) -> int:
	var n: int = 0
	for m: Dictionary in def_of(w, id).get("raiders", {}).get("members", []):
		n += int(m["count"])
	return n


static func camp_of(w: SimWorld, id: String) -> SimWorld.CampState:
	var cid: String = raid_id(id)
	for c: SimWorld.CampState in w.camps:
		if c.id == cid:
			return c
	return null


## Raiders of `camp` that are dead (killed entity or an empty slot).
static func raiders_killed(w: SimWorld, camp: SimWorld.CampState) -> int:
	var n: int = 0
	for s: SimWorld.CampSlot in camp.slots:
		if s.entity_id != 0:
			var e: SimEntity = w.get_entity(s.entity_id)
			if e == null or not w.is_alive(e):
				n += 1
		elif not s.alive:
			n += 1
	return n


static func village_sim(w: SimWorld, id: String) -> SimWorld.VillageSim:
	for v: SimWorld.VillageSim in w.villages:
		if v.id == id:
			return v
	return null


## Killed raiders of village `id` (all of them once it is no longer invaded).
static func village_kills(w: SimWorld, id: String) -> int:
	var v: SimWorld.VillageSim = village_sim(w, id)
	var total: int = raider_total(w, id)
	if v == null:
		return 0
	if v.state != "invaded":
		return total
	var camp: SimWorld.CampState = camp_of(w, id)
	return mini(total, raiders_killed(w, camp)) if camp != null else total


# --- setup / save ---

## Create the villages of villages.json (states from `saved` or the default), their zones, NPC places; with
## `with_raiders` the invaded ones get their raider camp (killed slots stay dead).
static func setup(w: SimWorld, saved: Dictionary = {}, with_raiders: bool = true) -> void:
	w.villages.clear()
	w.safe_zones.clear()
	w.shops = {}
	var raids: Array = []
	for def: Dictionary in w.data.villages:
		var s: Dictionary = saved.get(def["id"], {"state": def["defaultState"], "sec": 0.0})
		var v: SimWorld.VillageSim = SimWorld.VillageSim.new()
		v.id = str(def["id"])
		v.state = str(s["state"])
		v.t = int(I32.js_round(float(s.get("sec", 0.0)) * float(SimWorld.TICK_RATE)))
		w.villages.append(v)
		var z: SimWorld.SafeZone = SimWorld.SafeZone.new()
		z.x = float(def["x"])
		z.z = float(def["z"])
		z.r = float(def["safeRadius"])
		z.combat = bool(def.get("allowCombatInside", false))
		z.village = v.id
		w.safe_zones.append(z)
		if with_raiders and v.state == "invaded":
			var c: Dictionary = raid_camp_def(def)
			if not c.is_empty():
				raids.append(c)
	if not raids.is_empty():
		w.spawn_camps_from_defs(raids)
	w.index_villages()
	sync(w)


## Save form of the villages: {id: {state, sec, dead?}}.
static func save_villages(w: SimWorld) -> Dictionary:
	var out: Dictionary = {}
	for v: SimWorld.VillageSim in w.villages:
		var e: Dictionary = {"state": v.state, "sec": snappedf(float(v.t) / float(SimWorld.TICK_RATE), 0.1)}
		if v.state == "invaded":
			var camp: SimWorld.CampState = camp_of(w, v.id)
			var dead: Array = []
			if camp != null:
				for i: int in camp.slots.size():
					var s: SimWorld.CampSlot = camp.slots[i]
					var en: SimEntity = w.get_entity(s.entity_id) if s.entity_id != 0 else null
					if (s.entity_id != 0 and (en == null or not w.is_alive(en))) or (s.entity_id == 0 and not s.alive):
						dead.append(i)
			if not dead.is_empty():
				e["dead"] = dead
		out[v.id] = e
	return out


## Put saved states onto the built world (Save.apply): states, ticks, killed raiders, zones, NPC places.
static func apply_saved(w: SimWorld, saved: Dictionary) -> void:
	for v: SimWorld.VillageSim in w.villages:
		var s: Variant = saved.get(v.id)
		if not s is Dictionary or not ORDER.has(str((s as Dictionary).get("state", ""))):
			continue
		var sd: Dictionary = s
		v.state = str(sd["state"])
		v.t = int(I32.js_round(float(sd.get("sec", 0.0)) * float(SimWorld.TICK_RATE)))
		var camp: SimWorld.CampState = camp_of(w, v.id)
		if camp == null:
			continue
		var dead: Array = sd.get("dead", []) if v.state == "invaded" else []
		for i: int in camp.slots.size():
			var slot: SimWorld.CampSlot = camp.slots[i]
			if v.state == "invaded" and not dead.has(i):
				continue
			if slot.entity_id != 0:
				w.despawn(slot.entity_id)
				slot.entity_id = 0
			slot.alive = false
			slot.timer = 0
	sync(w)


## Shop stock (not saved in TS; here it is: Aşama 25 save "trade").
static func save_trade(w: SimWorld) -> Dictionary:
	var out: Dictionary = {}
	for npc: String in w.shops:
		var s: Dictionary = w.shops[npc]
		out[npc] = {"stock": (s["stock"] as Dictionary).duplicate(), "left": maxi(0, int(s["restockAt"]) - w.tick)}
	return out


static func apply_trade(w: SimWorld, d: Dictionary) -> void:
	w.shops = {}
	for npc: String in d:
		var s: Dictionary = d[npc]
		var stock: Dictionary = {}
		for m: String in (s.get("stock", {}) as Dictionary):
			stock[m] = int(s["stock"][m])
		w.shops[npc] = {"stock": stock, "restockAt": w.tick + int(s.get("left", 0))}


# --- NPC places, zones, interactables ---

## Zones, interactables and NPC bodies for the current states (call after any state change / repair stage).
static func sync(w: SimWorld) -> void:
	if w.villages.is_empty():
		return
	for z: SimWorld.SafeZone in w.safe_zones:
		var def: Dictionary = def_of(w, z.village)
		var st: String = village_sim(w, z.village).state
		z.off = not at_least(st, str(def.get("safeZoneFrom", "cleared")))
	w.interactables = _interactables(w)
	w.npc_blockers = _blockers(w)
	sync_escort(w)


## Is NPC `n` there for its village (state + ticks in it)? Unlocked from npcs.json unlock.state on; unlock.stage:
## that many repair stages done while repairing. No unlock = always (the elder).
static func npc_unlocked(w: SimWorld, n: Dictionary, v: SimWorld.VillageSim) -> bool:
	var need: Dictionary = n.get("unlock", {})
	if need.is_empty():
		return true
	var si: int = idx(v.state)
	var ni: int = idx(str(need["state"]))
	if si != ni:
		return si > ni
	if v.state != "repairing" or not need.has("stage"):
		return true
	return repair_stage(def_of(w, str(n["village"])), v.t) >= int(need["stage"])


## Seconds since NPC `n` was unlocked within the current state (INF: unlocked in an earlier state; -1: locked).
static func npc_unlock_sec(w: SimWorld, n: Dictionary, v: SimWorld.VillageSim) -> float:
	if not npc_unlocked(w, n, v):
		return -1.0
	var need: Dictionary = n.get("unlock", {})
	if need.is_empty() or str(need["state"]) != v.state:
		return INF
	var sec: float = float(v.t) / float(SimWorld.TICK_RATE)
	var rep: Dictionary = def_of(w, str(n["village"])).get("repair", {})
	if v.state == "repairing" and need.has("stage") and not rep.is_empty():
		return sec - float(need["stage"]) * float(rep["totalSec"]) / float(rep["stages"])
	return sec


## Where an NPC stands for its village's state (relative to the village; outside while invaded).
static func npc_spot(n: Dictionary, state: String) -> Dictionary:
	if state == "invaded" and n.has("outside"):
		return n["outside"]
	return {"x": n["x"], "z": n["z"], "rot": n["rot"]}


static func present_npcs(w: SimWorld) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n: Dictionary in w.data.npcs:
		var v: SimWorld.VillageSim = village_sim(w, str(n["village"]))
		if v != null and npc_unlocked(w, n, v):
			out.append(n)
	return out


static func npc_direct(w: SimWorld, n: Dictionary) -> bool:
	return bool((w.data.npc_roles.get(str(n["role"]), {}) as Dictionary).get("direct", false))


static func _interactables(w: SimWorld) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n: Dictionary in present_npcs(w):
		if village_sim(w, str(n["village"])).frozen_at >= 0:
			continue  # Görev 15: asleep with its region (far away)
		var vd: Dictionary = def_of(w, str(n["village"]))
		var v: SimWorld.VillageSim = village_sim(w, str(n["village"]))
		var sp: Dictionary = npc_spot(n, v.state)
		out.append({"id": "npc_" + str(n["id"]), "type": "npc", "village": n["village"], "npc": n["id"], "range": float(n["range"]),
			"action": "talk", "craft": str(n.get("open", "")) == "craft", "wx": float(vd["x"]) + float(sp["x"]), "wz": float(vd["z"]) + float(sp["z"])})
	return out


static func _blockers(w: SimWorld) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	for n: Dictionary in present_npcs(w):
		if village_sim(w, str(n["village"])).frozen_at >= 0:
			continue
		var vd: Dictionary = def_of(w, str(n["village"]))
		var r: float = float(n.get("radius", 0.0))
		if r <= 0.0:
			continue
		var sp: Dictionary = npc_spot(n, village_sim(w, str(n["village"])).state)
		out.append_array(PackedFloat64Array([float(vd["x"]) + float(sp["x"]), float(vd["z"]) + float(sp["z"]), r]))
	for vd: Dictionary in w.data.villages:
		var vl: Dictionary = vd.get("villagers", {})
		if vl.is_empty() or village_sim(w, str(vd["id"])).state == "invaded" or village_sim(w, str(vd["id"])).frozen_at >= 0:
			continue
		for p: Dictionary in vl["list"]:
			out.append_array(PackedFloat64Array([float(vd["x"]) + float(p["spot"][0]), float(vd["z"]) + float(p["spot"][1]), float(vl["radius"])]))
	return out


## Nearest interactable whose range reaches (x, z), or {}.
static func nearest_interactable(w: SimWorld, x: float, z: float, craft_only: bool = false) -> Dictionary:
	var best: Dictionary = {}
	var bd: float = INF
	for it: Dictionary in w.interactables:
		if craft_only and not bool(it.get("craft", false)):
			continue
		var d: float = SimMath.hypot(x - float(it["wx"]), z - float(it["wz"]))
		if d <= float(it["range"]) and d < bd:
			bd = d
			best = it
	return best


# --- repair ---

## Repair stages finished after `t` ticks of repairing (0..stages).
static func repair_stage(def: Dictionary, t: int) -> int:
	var r: Dictionary = def.get("repair", {})
	if r.is_empty() or int(r["stages"]) <= 0:
		return 0
	var total: int = maxi(1, int(I32.js_round(float(r["totalSec"]) * float(SimWorld.TICK_RATE))))
	return maxi(0, mini(int(r["stages"]), int(floor(float(t * int(r["stages"])) / float(total)))))


## Stages shown as repaired for a village (invaded / cleared: 0, repaired: all).
static func stages_done(def: Dictionary, state: String, t: int) -> int:
	if state == "repaired":
		return int((def.get("repair", {}) as Dictionary).get("stages", 1))
	if state == "repairing":
		return repair_stage(def, t)
	return 0


## Fire strength 0..1: full while invaded, dying down over extinguishSec once cleared, then out.
static func fire_level(def: Dictionary, state: String, t: int) -> float:
	if state == "invaded":
		return 1.0
	if state != "cleared":
		return 0.0
	var total: float = maxf(1.0, float(def.get("extinguishSec", 90)) * float(SimWorld.TICK_RATE))
	return maxf(0.0, 1.0 - float(t) / total)


## village.json item -> repair stage at which it shows repaired: listed buildings carry their own, every other item
## joins the nearest listed building.
static func item_stages(w: SimWorld, def: Dictionary) -> PackedInt32Array:
	var items: Array = w.data.village_layout["items"]
	var b: Array = def.get("buildings", [])
	var out: PackedInt32Array = PackedInt32Array()
	var dflt: int = int((def.get("repair", {}) as Dictionary).get("stages", 1))
	for i: int in items.size():
		var own: int = -1
		for k: Dictionary in b:
			if int(k["item"]) == i:
				own = int(k["stage"])
		if own >= 0:
			out.append(own)
			continue
		var best: int = dflt
		var bd: float = INF
		for k: Dictionary in b:
			var h: Dictionary = items[int(k["item"])]
			var d: float = SimMath.hypot(float(h["x"]) - float(items[i]["x"]), float(h["z"]) - float(items[i]["z"]))
			if d < bd:
				bd = d
				best = int(k["stage"])
		out.append(best)
	return out


# --- spawn rule ---

## Spawn point (new game and after death): the village of the world spawn decides: repaired -> insideSpawn (by the
## well), any other state -> outsideSpawn (on the road in).
static func respawn_point(w: SimWorld) -> Vector2:
	var v: Dictionary = w.data.village
	var s: Dictionary = v["insideSpawn"] if w.village_state == "repaired" else v["outsideSpawn"]
	return Vector2(float(v["x"]) + float(s["x"]), float(v["z"]) + float(s["z"]))


# --- state changes ---

static func _set_state(w: SimWorld, v: SimWorld.VillageSim, state: String) -> void:
	v.state = state
	v.t = 0
	if v.frozen_at >= 0:
		v.frozen_at = w.tick  # Görev 15: a sleeping village's clock restarts with its new state
	w.events.append({"type": "villageState", "village": v.id, "state": state})
	sync(w)


## Q2 reward: start the repair of a cleared village. False when it isn't cleared.
static func start_repair(w: SimWorld, id: String) -> bool:
	var v: SimWorld.VillageSim = village_sim(w, id)
	if v == null or v.state != "cleared":
		return false
	_set_state(w, v, "repairing")
	return true


## Dev / test / bench (--village): put village `id` into `state` now. Leaving invaded removes its raiders (no loot).
static func force_state(w: SimWorld, id: String, state: String) -> void:
	var v: SimWorld.VillageSim = village_sim(w, id)
	if v == null or v.state == state:
		return
	if v.state == "invaded":
		var camp: SimWorld.CampState = camp_of(w, id)
		if camp != null:
			for s: SimWorld.CampSlot in camp.slots:
				if s.entity_id != 0:
					w.despawn(s.entity_id)
				s.entity_id = 0
				s.alive = false
	_set_state(w, v, state)


## Can a golem craft at stations of village `id` (not while it is invaded).
static func station_open(w: SimWorld, id: String) -> bool:
	var v: SimWorld.VillageSim = village_sim(w, id)
	return v == null or v.state != "invaded"


## Every tick: invaded -> cleared when the raiders are dead; repair stages; repairing -> repaired.
static func village_system(w: SimWorld) -> void:
	for v: SimWorld.VillageSim in w.villages:
		if v.frozen_at >= 0:
			continue  # Görev 15: region asleep, catch_up() on wake
		var def: Dictionary = def_of(w, v.id)
		if def.is_empty():
			continue
		if v.state == "invaded":
			var camp: SimWorld.CampState = camp_of(w, v.id)
			if camp == null or raiders_killed(w, camp) >= camp.slots.size():
				# Without raiders (bench: no camps) the village stays invaded until forced.
				if camp != null:
					_set_state(w, v, "cleared")
				continue
			v.t += 1
		elif v.state == "cleared":
			if v.t < 0x3fffffff:
				v.t += 1
		elif v.state == "repairing":
			var before: int = repair_stage(def, v.t)
			v.t += 1
			var after: int = repair_stage(def, v.t)
			if after > before:
				w.events.append({"type": "villageStage", "village": v.id, "stage": after})
				sync(w)
			if after >= int((def.get("repair", {}) as Dictionary).get("stages", 0)):
				_set_state(w, v, "repaired")


## Görev 15: the ticks a frozen village slept (w.tick - frozen_at) in one step, with the per-tick rules above:
## invaded counts up (its raiders sleep too, so none can die meanwhile; all dead already -> cleared at the first
## tick), cleared counts up to its cap, repairing advances its stages (villageStage events for the stages passed,
## repaired at the last). frozen_at moves to now.
static func catch_up(w: SimWorld, v: SimWorld.VillageSim) -> void:
	var n: int = w.tick - v.frozen_at
	v.frozen_at = w.tick
	var def: Dictionary = def_of(w, v.id)
	if n <= 0 or def.is_empty():
		return
	if v.state == "invaded":
		var camp: SimWorld.CampState = camp_of(w, v.id)
		if camp == null or raiders_killed(w, camp) >= camp.slots.size():
			if camp != null:
				_set_state(w, v, "cleared")
				n -= 1
			else:
				return
		else:
			v.t += n
			return
	if v.state == "cleared":
		v.t = mini(v.t + n, 0x3fffffff) if v.t < 0x3fffffff else v.t
	elif v.state == "repairing":
		var stages: int = int((def.get("repair", {}) as Dictionary).get("stages", 0))
		var before: int = repair_stage(def, v.t)
		var t_end: int = v.t + n
		# the tick the last stage completes (state changes there; repaired does not count)
		var t: int = v.t
		while t < t_end and repair_stage(def, t) < stages:
			t += 1
		v.t = t
		var after: int = repair_stage(def, v.t)
		for st: int in range(before + 1, after + 1):
			w.events.append({"type": "villageStage", "village": v.id, "stage": st})
		if after >= stages:
			_set_state(w, v, "repaired")
	sync(w)


# --- escort (new game) ---

## Start the elder's escort for the first village (the golem was just spawned at the bridge): the elder stands next
## to it waiting for the short dialog. Not saved: a loaded game starts with the elder at the welcome point.
static func escort_begin(w: SimWorld, p: SimEntity) -> bool:
	var def: Dictionary = w.data.village
	var e: Dictionary = def.get("escort", {})
	if e.is_empty() or w.village_state != "invaded":
		return false
	w.escort = {"phase": "talk", "x": float(def["x"]) + float(e["start"]["x"]), "z": float(def["z"]) + float(e["start"]["z"]),
		"rot": 0.0, "walking": false, "wp": 1, "held": false}
	QuestSys.add_flag(p, "escort_pending")
	sync_escort(w)
	return true


## A loaded game: an unfinished escort counts as done (the elder waits at the welcome point).
static func escort_skip(p: SimEntity) -> void:
	if QuestSys.has_flag(p, "escort_pending"):
		QuestSys.add_flag(p, "escort_go")
		QuestSys.add_flag(p, "escort_done")


static func sync_escort(w: SimWorld) -> void:
	if w.escort.is_empty() or str(w.escort["phase"]) == "done":
		return
	for it: Dictionary in w.interactables:
		if str(it.get("npc", "")) == "elder":
			it["wx"] = w.escort["x"]
			it["wz"] = w.escort["z"]


## Every tick: talk -> walk (flag escort_go) -> wait / walk along the route -> done (flag escort_done).
static func escort_system(w: SimWorld) -> void:
	if w.escort.is_empty() or str(w.escort["phase"]) == "done":
		return
	var def: Dictionary = w.data.village
	var cfg: Dictionary = def.get("escort", {})
	var p: SimEntity = null
	for e: SimEntity in w.entities.values():
		if e.kind == "player" and e.dead_ticks == 0:
			p = e
			break
	if cfg.is_empty() or p == null:
		return
	var es: Dictionary = w.escort
	var d: float = SimMath.hypot(p.x - float(es["x"]), p.z - float(es["z"]))
	es["walking"] = false
	if es["phase"] == "talk":
		es["rot"] = atan2(p.x - float(es["x"]), p.z - float(es["z"]))
		if QuestSys.has_flag(p, "escort_go"):
			es["phase"] = "walk"
	if es["phase"] == "walk":
		if d > float(cfg["waitDist"]):
			es["held"] = true
		elif d <= float(cfg["resumeDist"]):
			es["held"] = false
		if es["held"]:
			es["rot"] = atan2(p.x - float(es["x"]), p.z - float(es["z"]))
		else:
			var route: Array = cfg["route"]
			var step: float = w.move_speed_of(p) * float(cfg["speedFactor"]) * SimWorld.DT
			while step > 0.0 and int(es["wp"]) < route.size():
				var rp: Array = route[int(es["wp"])]
				var tx: float = float(def["x"]) + float(rp[0])
				var tz: float = float(def["z"]) + float(rp[1])
				var dx: float = tx - float(es["x"])
				var dz: float = tz - float(es["z"])
				var ln: float = SimMath.hypot(dx, dz)
				es["rot"] = atan2(dx, dz)
				es["walking"] = true
				if ln <= step:
					es["x"] = tx
					es["z"] = tz
					step -= ln
					es["wp"] = int(es["wp"]) + 1
				else:
					es["x"] = float(es["x"]) + dx / ln * step
					es["z"] = float(es["z"]) + dz / ln * step
					step = 0.0
			if int(es["wp"]) >= route.size():
				es["phase"] = "done"
				es["walking"] = false
				QuestSys.add_flag(p, "escort_done")
				w.events.append({"type": "escortDone"})
				sync(w) # the elder's interactable goes to his outside spot = the welcome point
				return
	sync_escort(w)
