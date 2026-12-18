class_name PlayBot
extends RefCounted
## Headless gameplay bot, port of the TS ideal bot (tools/bot/bot.ts, Aşama 26 parity check). Plays the starting
## quest chain (Q1 clear the raiders, Q2 deliver the goods) on the real starting world with the real rules: fixed
## 30 Hz steps, only player commands (MoveDir, Attack, UseSkill, Gather, Respawn) and the dialogue actions the dialog
## window sends. No teleport, no dev loot. Straight-line walking with escalating sidesteps when stuck (as TS).
## Same start as the TS golden (docs/golden/bot-ideal.json): new golem at the village respawn point (outside while
## invaded), camps, nodes, village raiders; no elder escort (TS makeBotWorld does not start it).
## ts_rules = true runs with the TS loot / camp rules (lootMode "ground", campKeepHp off, no dropWhenFull), the
## golden's conditions; false = the port's own rules (direct loot, kept camp HP, nothing deleted).

const Q1: String = "clear_raiders"
const Q2: String = "return_goods"
const TICK: int = SimWorld.TICK_RATE

var w: SimWorld
var p: SimEntity
var seed: int = 1
var phase: String = "talk"
var target: String = ""
var _respawn_in: int = -1
var _stuck_tick: int = 0
var _stuck_x: float = 0.0
var _stuck_z: float = 0.0
var _detour: int = 0
var _detour_sign: int = 1
var _tries: int = 0
var _last_stuck_tick: int = -1000000
var _q2_start_tick: int = -1
var _wait_until: int = -1
var pickup_notice: float = 14.0
var gather_max: float = 60.0
var _cmds: Array[Dictionary] = []

## Result (TS BotResult fields used by the golden).
var r: Dictionary = {}


## World as Sim.start_new / TS makeBotWorld builds it for a new game (seeded), golem at the village respawn point.
static func make(gen: WorldGen, data: SimData, p_seed: int, ts_rules: bool) -> PlayBot:
	var b: PlayBot = PlayBot.new()
	b.seed = p_seed
	b.w = SimWorld.new(p_seed)
	b.w.setup(gen, data)
	if ts_rules:
		b.w.camp_keep_hp = false
		b.w.loot_mode = "ground"
	var v: Dictionary = data.village
	var s: Dictionary = v["outsideSpawn"]
	b.p = b.w.spawn_player(GolemStats.DEFAULT_LOADOUT, float(v["x"]) + float(s["x"]), float(v["z"]) + float(s["z"]))
	b.w.spawn_camps(gen)
	VillageSys.setup(b.w, {}, true)
	b.r = {"seed": p_seed, "result": "timeout", "q1StartMin": null, "q1ReadyMin": null, "q1DoneMin": null, "clearMin": null,
		"q2CollectMin": null, "totalMin": null, "levelAtClear": null, "levelAtEnd": 1, "deaths": 0, "kills": {},
		"dropsByEnemy": {}, "collected": {}, "gathered": {}, "gold": 0, "finalTick": 0, "finalPos": [0.0, 0.0],
		"stuckCount": 0, "stuckEpisodes": 0, "endPhase": ""}
	return b


func minute() -> float:
	return roundf(float(w.tick) / float(TICK) / 60.0 * 100.0) / 100.0


func run(max_minutes: float = 30.0) -> Dictionary:
	var end: int = int(max_minutes * 60.0 * float(TICK))
	while w.tick < end and phase != "done":
		tick()
	r["endPhase"] = phase
	r["result"] = "done" if phase == "done" or r["totalMin"] != null else "timeout"
	r["levelAtEnd"] = p.level
	r["gold"] = p.gold
	r["finalTick"] = w.tick
	r["finalPos"] = [roundf(p.x * 100.0) / 100.0, roundf(p.z * 100.0) / 100.0]
	return r


func tick() -> void:
	_cmds = [] as Array[Dictionary]
	if p.dead_ticks > 0 or _respawn_in >= 0:
		if _respawn_in > 0:
			_respawn_in -= 1
			if _respawn_in == 0:
				var at: Vector2 = VillageSys.respawn_point(w)
				_emit({"type": "Respawn", "entity": p.id, "x": at.x, "z": at.y})
				_respawn_in = -1
	elif w.tick < _wait_until:
		_emit({"type": "MoveDir", "entity": p.id, "x": 0.0, "z": 0.0})
	else:
		_decide()
	w.events = [] as Array[Dictionary]
	w.step(_cmds)
	_read()


func _emit(c: Dictionary) -> void:
	_cmds.append(c)


func _add(d: Dictionary, k: String, n: int) -> void:
	d[k] = int(d.get(k, 0)) + n


## Book-keeping from this tick's events (TS read()).
func _read() -> void:
	var share: float = float(w.data.levels["shareRange"])
	var r2: float = share * share
	var deaths: Array[Dictionary] = []
	for ev: Dictionary in w.events:
		match str(ev["type"]):
			"death":
				var e: SimEntity = w.get_entity(int(ev["id"]))
				if e == null or e.kind != "enemy":
					continue
				if (p.x - float(ev["x"])) ** 2 + (p.z - float(ev["z"])) ** 2 > r2 or p.dead_ticks > 0:
					continue
				_add(r["kills"], e.def_id, 1)
				deaths.append({"x": float(ev["x"]), "z": float(ev["z"]), "def": e.def_id})
			"playerDied":
				if int(ev["id"]) == p.id:
					r["deaths"] = int(r["deaths"]) + 1
					_respawn_in = int(I32.js_round(float(TICK) * w.data.death_respawn_sec()))
			"pickup":
				if int(ev["id"]) == p.id:
					_add(r["collected"], str(ev["material"]), int(ev["count"]))
			"lootGain":
				# Direct loot (port rules): the drop goes straight in, counted as collected.
				if int(ev["id"]) == p.id and str(ev.get("from", "")) == "drop":
					_add(r["collected"], str(ev["material"]), int(ev["count"]))
			"gather":
				if int(ev["id"]) == p.id and str(ev.get("what", "")) == "done":
					_add(r["gathered"], str(ev["material"]), int(ev["count"]))
			"villageState":
				if str(ev["state"]) == "cleared" and r["clearMin"] == null:
					r["clearMin"] = minute()
					r["levelAtClear"] = p.level
	for ev2: Dictionary in w.events:
		if str(ev2["type"]) != "drop" or deaths.is_empty():
			continue
		var best: Dictionary = deaths[0]
		var bd: float = INF
		for d: Dictionary in deaths:
			var dd: float = (float(d["x"]) - float(ev2["x"])) ** 2 + (float(d["z"]) - float(ev2["z"])) ** 2
			if dd < bd:
				bd = dd
				best = d
		var m: Dictionary = (r["dropsByEnemy"] as Dictionary).get(best["def"], {})
		_add(m, str(ev2["material"]), int(ev2["count"]))
		r["dropsByEnemy"][best["def"]] = m
	if r["q1ReadyMin"] == null and QuestSys.status(w, p, Q1) == "ready":
		r["q1ReadyMin"] = minute()
	if _q2_start_tick >= 0 and r["q2CollectMin"] == null and QuestSys.can_deliver(w, p, Q2):
		r["q2CollectMin"] = roundf(float(w.tick - _q2_start_tick) / float(TICK) / 60.0 * 100.0) / 100.0


func _decide() -> void:
	var s1: String = QuestSys.status(w, p, Q1)
	var s2: String = QuestSys.status(w, p, Q2)
	if s2 == "done":
		phase = "done"
		return
	var talk: bool = s1 == "none" or s1 == "ready" or (s1 == "done" and s2 == "none") or (s2 == "active" and QuestSys.can_deliver(w, p, Q2))
	var enemy: SimEntity = _nearest_enemy(9.0)
	if enemy != null and not _in_zone():
		_fight(enemy)
		return
	if talk:
		phase = "talk:start" if s1 == "none" else ("talk:turnin1" if s1 == "ready" else "talk:deliver")
		_go_talk()
		return
	var pick: Loot.Pickup = _nearest_pickup(pickup_notice)
	if pick != null:
		phase = "q1:loot" if s1 == "active" else "q2:loot"
		target = "pickup " + pick.material
		_walk(pick.x, pick.z, 0.3)
		return
	if s1 == "done" and s2 == "active":
		if p.gather_node >= 0:
			phase = "q2:gather"
			return
		var i: int = _gather_target()
		if i >= 0:
			var n: Dictionary = w.nodes[i]
			phase = "q2:gather"
			target = "node %s" % n["id"]
			var rng: float = float(w.data.nodes["range"])
			if SimMath.hypot(float(n["x"]) - p.x, float(n["z"]) - p.z) <= rng:
				_emit({"type": "MoveDir", "entity": p.id, "x": 0.0, "z": 0.0})
				_emit({"type": "Gather", "entity": p.id, "node": i})
				_wait_until = w.tick + 2
				return
			_walk(float(n["x"]), float(n["z"]), rng - 0.4)
			return
	var raid: SimWorld.CampState = null
	for c: SimWorld.CampState in w.camps:
		if c.id == VillageSys.raid_id(str(w.data.village["id"])) and _camp_alive(c) > 0:
			raid = c
	var camp: SimWorld.CampState
	if s1 == "active":
		camp = raid if raid != null else _nearest_camp()
	else:
		camp = _best_camp_for(QuestSys.delivery_of(w.data.quests_by_id[Q2]))
	phase = "q1:hunt" if s1 == "active" else "q2:farm"
	target = "camp " + camp.id
	_walk(camp.x, camp.z, 3.0)


## Nearest ready node of a type whose material Q2 still needs, with a clear line here -> node -> elder.
func _gather_target() -> int:
	var need: Dictionary = QuestSys.delivery_of(w.data.quests_by_id[Q2])
	var missing: Dictionary = {}
	for m: String in need:
		if int(p.materials.get(m, 0)) < int(need[m]):
			missing[m] = true
	var types: Dictionary = w.data.nodes["types"]
	var el: Dictionary = {}
	for it: Dictionary in w.interactables:
		if str(it.get("npc", "")) == "elder":
			el = it
	var best: int = -1
	var bd: float = gather_max
	for i: int in w.nodes.size():
		var n: Dictionary = w.nodes[i]
		if n.is_empty():
			continue
		var t: Dictionary = types.get(n["type"], {})
		if not missing.has(str(t.get("material", ""))) or not ProgressSys.node_ready(w, i):
			continue
		var d: float = SimMath.hypot(float(n["x"]) - p.x, float(n["z"]) - p.z)
		if d >= bd:
			continue
		if not _clear_line(p.x, p.z, float(n["x"]), float(n["z"])) or (not el.is_empty() and not _clear_line(float(n["x"]), float(n["z"]), float(el["wx"]), float(el["wz"]))):
			continue
		bd = d
		best = i
	return best


func _clear_line(ax: float, az: float, bx: float, bz: float) -> bool:
	var length: float = SimMath.hypot(bx - ax, bz - az)
	var t: float = 0.5
	while t < length - 2.0:
		var x: float = ax + (bx - ax) * t / length
		var z: float = az + (bz - az) * t / length
		if (w.statics != null and w.statics.hits(x, z, 0.6)) or w.terrain.is_water(x, z):
			return false
		t += 0.5
	return true


func _in_zone() -> bool:
	for zn: SimWorld.SafeZone in w.safe_zones:
		if not zn.off and SimMath.hypot(p.x - zn.x, p.z - zn.z) <= zn.r:
			return true
	return false


func _nearest_enemy(mx: float) -> SimEntity:
	var best: SimEntity = null
	var bd: float = mx
	for e: SimEntity in w.entities.values():
		if e.kind != "enemy" or not w.is_alive(e) or e.spawn_ticks > 0:
			continue
		var d: float = SimMath.hypot(e.x - p.x, e.z - p.z) - e.radius
		if d < bd:
			bd = d
			best = e
	return best


func _nearest_pickup(mx: float) -> Loot.Pickup:
	var best: Loot.Pickup = null
	var bd: float = mx
	for k: Loot.Pickup in w.pickups:
		var stack: int = int((w.data.materials.get(k.material, {}) as Dictionary).get("stack", 99))
		if int(p.materials.get(k.material, 0)) >= stack:
			continue
		var d: float = SimMath.hypot(k.x - p.x, k.z - p.z)
		if d < bd:
			bd = d
			best = k
	return best


func _camp_alive(c: SimWorld.CampState) -> int:
	var n: int = 0
	for s: SimWorld.CampSlot in c.slots:
		var e: SimEntity = w.get_entity(s.entity_id) if s.entity_id != 0 else null
		if (w.is_alive(e) if e != null else s.alive):
			n += 1
	return n


func _nearest_camp() -> SimWorld.CampState:
	var cs: Array[SimWorld.CampState] = w.camps.duplicate()
	# Stable sort by distance (JS Array.sort is stable; Godot's sort_custom is not: index breaks ties).
	var idx: Dictionary = {}
	for i: int in cs.size():
		idx[cs[i]] = i
	cs.sort_custom(func(a: SimWorld.CampState, b: SimWorld.CampState) -> bool:
		var da: float = SimMath.hypot(a.x - p.x, a.z - p.z)
		var db: float = SimMath.hypot(b.x - p.x, b.z - p.z)
		return da < db or (da == db and int(idx[a]) < int(idx[b])))
	for c: SimWorld.CampState in cs:
		if _camp_alive(c) > 0:
			return c
	return cs[0]


## Expected count of each material per kill of each enemy type (loot.json).
func _expected() -> Dictionary:
	var out: Dictionary = {}
	var drops: Dictionary = w.data.loot["drops"]
	for enemy: String in drops:
		var m: Dictionary = {}
		for row: Dictionary in drops[enemy]:
			var mat: String = str(row["material"])
			m[mat] = float(m.get(mat, 0.0)) + float(row["chance"]) * ((float(row["min"]) + float(row["max"])) / 2.0)
		out[enemy] = m
	return out


func _best_camp_for(need: Dictionary) -> SimWorld.CampState:
	var exp: Dictionary = _expected()
	var best: SimWorld.CampState = w.camps[0]
	var bs: float = -1.0
	var defs: Array = w.data.camps["camps"]
	for c: SimWorld.CampState in w.camps:
		var def: Dictionary = {}
		for d: Dictionary in defs:
			if str(d["id"]) == c.id:
				def = d
		var v: float = 0.0
		for mem: Dictionary in def.get("members", []):
			for mat: String in need:
				if int(p.materials.get(mat, 0)) < int(need[mat]):
					v += float(mem["count"]) * float((exp.get(str(mem["enemy"]), {}) as Dictionary).get(mat, 0.0))
		var alive: float = 1.0 if _camp_alive(c) > 0 else 0.35
		var score: float = (v * alive) / (20.0 + SimMath.hypot(c.x - p.x, c.z - p.z))
		if score > bs:
			bs = score
			best = c
	return best


func _fight(e: SimEntity) -> void:
	phase = "q2:fight" if phase.begins_with("q2") or QuestSys.status(w, p, Q1) == "done" else "q1:fight"
	target = "enemy " + e.def_id
	var d: float = SimMath.hypot(e.x - p.x, e.z - p.z) - e.radius - p.radius
	if d > p.atk_range * 0.7:
		_walk(e.x, e.z, 0.0)
	else:
		_emit({"type": "MoveDir", "entity": p.id, "x": 0.0, "z": 0.0})
		_stuck_tick = w.tick
	_emit({"type": "Attack", "entity": p.id})
	for i: int in p.skill_ids.size():
		var def: Dictionary = w.data.skills_by_id.get(p.skill_ids[i], {})
		if def.is_empty() or p.skill_cd[i] > 0 or not Combat.skill_unlocked(w, p, i):
			continue
		var kind: String = str(def["kind"])
		if (kind == "groundSlam" or kind == "dustField") and d > 2.5:
			continue
		if kind == "quake" and d > 4.0:
			continue
		if kind == "headbutt" and d > 3.0:
			continue
		_emit({"type": "UseSkill", "entity": p.id, "slot": i})


func _go_talk() -> void:
	var it: Dictionary = {}
	for k: Dictionary in w.interactables:
		if str(k.get("npc", "")) == "elder":
			it = k
	target = "npc elder"
	var rg: float = float(it["range"])
	if SimMath.hypot(p.x - float(it["wx"]), p.z - float(it["wz"])) > rg - 0.4:
		_walk(float(it["wx"]), float(it["wz"]), rg - 0.6)
		return
	_emit({"type": "MoveDir", "entity": p.id, "x": 0.0, "z": 0.0})
	_talk("elder", str((w.data.npcs_by_id["elder"] as Dictionary)["dialog"]))


## Dialogue like a player: the choice that moves the quest on (actions first), else the next node, else close.
func _talk(npc: String, dialog_id: String) -> void:
	var d: Dictionary = w.data.dialogs[dialog_id]
	var node: Variant = d["start"]
	var hop: int = 0
	while node != null and str(node) != "" and hop < 12:
		hop += 1
		var res: Dictionary = DialogOps.resolve(w, p, d, str(node))
		if res.is_empty():
			break
		var vis: Array[Dictionary] = DialogOps.visible_choices(w, p, res["node"])
		var c: Dictionary = {}
		for v: Dictionary in vis:
			if not (v["choice"] as Dictionary).get("actions", []).is_empty():
				c = v["choice"]
				break
		if c.is_empty():
			for v2: Dictionary in vis:
				if (v2["choice"] as Dictionary).get("goto", null) != null:
					c = v2["choice"]
					break
		if c.is_empty():
			break
		for action: Dictionary in c.get("actions", []):
			var n0: int = w.events.size()
			w._apply({"type": "Dialog", "entity": p.id, "npc": npc, "action": action})
			for k: int in range(n0, w.events.size()):
				var ev: Dictionary = w.events[k]
				if str(ev["type"]) != "quest":
					continue
				var q: String = str(ev["quest"])
				var what: String = str(ev["what"])
				if q == Q1 and what == "start":
					r["q1StartMin"] = roundf(float(w.tick) / float(TICK) / 60.0 * 10000.0) / 10000.0
				if q == Q1 and what == "done":
					r["q1DoneMin"] = minute()
				if q == Q2 and what == "start":
					_q2_start_tick = w.tick
				if q == Q2 and what == "done":
					r["totalMin"] = minute()
				if q == Q2 and what == "deliver" and r["q2CollectMin"] == null:
					r["q2CollectMin"] = roundf(float(w.tick - _q2_start_tick) / float(TICK) / 60.0 * 100.0) / 100.0
		node = c.get("goto", null)


## Straight line toward (x, z), stops within `stop`; escalating sidesteps after 3 s without progress (TS walk).
func _walk(x: float, z: float, stop: float) -> void:
	var dx: float = x - p.x
	var dz: float = z - p.z
	var length: float = SimMath.hypot(dx, dz)
	if length <= stop:
		_emit({"type": "MoveDir", "entity": p.id, "x": 0.0, "z": 0.0})
		_stuck_tick = w.tick
		_stuck_x = p.x
		_stuck_z = p.z
		return
	dx /= length
	dz /= length
	if _detour > 0:
		_detour -= 1
		var s: float = float(_detour_sign)
		var ndx: float = -0.5 * dx - dz * s
		var ndz: float = -0.5 * dz + dx * s
		var l: float = SimMath.hypot(ndx, ndz)
		dx = ndx / l
		dz = ndz / l
	elif w.tick - _stuck_tick >= 3 * TICK:
		var moved: float = SimMath.hypot(p.x - _stuck_x, p.z - _stuck_z)
		if moved >= 0.5 and _detour == 0:
			_tries = 0
		if moved < 0.5:
			r["stuckCount"] = int(r["stuckCount"]) + 1
			_tries += 1
			if _tries > 3:
				_tries = 1
				_detour_sign = -_detour_sign
			_detour = 2 * _tries * TICK
			if int(r["stuckCount"]) == 1 or w.tick - _last_stuck_tick > 10 * TICK:
				r["stuckEpisodes"] = int(r["stuckEpisodes"]) + 1
			_last_stuck_tick = w.tick
		_stuck_tick = w.tick
		_stuck_x = p.x
		_stuck_z = p.z
	_emit({"type": "MoveDir", "entity": p.id, "x": dx, "z": dz})
