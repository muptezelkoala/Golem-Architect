class_name ProgressSys
extends RefCounted
## XP / levels (src/sim/systems/xp.ts), gathering nodes (src/sim/nodes.ts: gather + regrow, yields from
## w.node_rng) and well healing (src/sim/village.ts wellSystem; village state is a flag until Aşama 25).

const VILLAGE_ORDER: PackedStringArray = ["invaded", "cleared", "repairing", "repaired"]


# --- XP ---

static func grant_kill_xp(w: SimWorld, enemy: SimEntity) -> void:
	var def: Dictionary = w.data.enemies.get(enemy.def_id, {})
	var xp: float = float(def.get("xp", 0.0))
	if xp <= 0.0:
		return
	var share: float = float(w.data.levels["shareRange"])
	var r2: float = share * share
	for p: SimEntity in w.entities.values():
		if p.kind != "player" or not w.is_alive(p):
			continue
		var dx: float = p.x - enemy.x
		var dz: float = p.z - enemy.z
		if dx * dx + dz * dz > r2:
			continue
		add_xp(w, p, w.data.xp_for_kill(xp, enemy.level, p.level))


## Add XP and apply every level it earns (stats recomputed from limbs + level; heal per levelUpHeal).
static func add_xp(w: SimWorld, p: SimEntity, amount: float) -> void:
	if p.level >= w.data.max_level:
		return
	p.xp += amount
	w.events.append({"type": "xp", "id": p.id, "amount": amount, "x": p.x, "z": p.z})
	while p.level < w.data.max_level and p.xp >= w.data.xp_to_next(p.level):
		p.xp -= w.data.xp_to_next(p.level)
		p.level += 1
		var old_max: float = p.max_hp
		w.apply_golem_stats(p, w.data.compute_stats(p.loadout, p.level))
		p.hp = p.max_hp if bool(w.data.levels.get("levelUpHeal", true)) else minf(p.max_hp, p.hp + (p.max_hp - old_max))
		w.events.append({"type": "levelUp", "id": p.id, "level": p.level, "x": p.x, "z": p.z})
	if p.level >= w.data.max_level:
		p.xp = 0.0


# --- gathering nodes ---

static func node_type(w: SimWorld, i: int) -> Dictionary:
	return (w.data.nodes["types"] as Dictionary).get(w.nodes[i]["type"], {})


static func gather_ticks(w: SimWorld, i: int) -> int:
	return w.data.sec_ticks(float(node_type(w, i).get("gatherSec", w.data.nodes["gatherSec"])))


static func regrow_ticks(w: SimWorld, i: int) -> int:
	return w.data.sec_ticks(float(node_type(w, i).get("respawnSec", w.data.nodes["respawnSec"])))


static func node_ready(w: SimWorld, i: int) -> bool:
	return i >= 0 and i < w.node_regrow_at.size() and w.node_regrow_at[i] == 0 and not w.nodes[i].is_empty()


## Nearest ready node within reach of (x, z) (range + pad), index or -1.
static func nearest_node(w: SimWorld, x: float, z: float, pad: float = 0.0) -> int:
	var best: int = -1
	var bd: float = INF
	var reach: float = float(w.data.nodes["range"]) + pad
	for i: int in w.nodes.size():
		if not node_ready(w, i):
			continue
		var n: Dictionary = w.nodes[i]
		var d: float = SimMath.hypot(x - float(n["x"]), z - float(n["z"]))
		if d <= reach and d < bd:
			bd = d
			best = i
	return best


## Gather command. Port rule: a full inventory does not refuse; the yield that does not fit drops on the ground.
static func start_gather(w: SimWorld, e: SimEntity, i: int) -> void:
	if e.kind != "player" or e.gather_node >= 0 or not node_ready(w, i):
		return
	var n: Dictionary = w.nodes[i]
	if SimMath.hypot(e.x - float(n["x"]), e.z - float(n["z"])) > float(w.data.nodes["range"]) + 0.5:
		return
	var mat: String = node_type(w, i).get("material", "")
	if not w.data.materials.has(mat):
		return
	if not Loot.can_take_material(w, e.inventory, e.materials, mat) and not bool(w.data.k["port"]["dropWhenFull"]):
		w.events.append({"type": "materialFull", "id": e.id, "material": mat, "x": n["x"], "z": n["z"]})
		return
	var t: int = gather_ticks(w, i)
	e.gather_node = i
	e.gather_ticks = t
	e.gather_total = t
	e.move_active = false
	e.dir_x = 0.0
	e.dir_z = 0.0
	e.facing = atan2(float(n["x"]) - e.x, float(n["z"]) - e.z)
	w.events.append({"type": "gather", "id": e.id, "node": i, "what": "start", "material": mat, "count": 0, "x": n["x"], "z": n["z"]})


static func cancel_gather(w: SimWorld, e: SimEntity) -> void:
	if e.gather_node < 0:
		return
	var n: Dictionary = w.nodes[e.gather_node]
	w.events.append({"type": "gather", "id": e.id, "node": e.gather_node, "what": "cancel", "material": node_type(w, e.gather_node).get("material", ""), "count": 0, "x": n["x"], "z": n["z"]})
	e.gather_node = -1


static func node_system(w: SimWorld) -> void:
	for i: int in w.node_regrow_at.size():
		if w.node_regrow_at[i] > 0 and w.tick >= w.node_regrow_at[i]:
			w.node_regrow_at[i] = 0
			var ev: Dictionary = {"type": "nodeRegrow", "node": i, "x": w.nodes[i]["x"], "z": w.nodes[i]["z"]}
			if w.regions != null:
				ev["nid"] = w.nodes[i]["id"]  # Görev 14: streamed slots are reused, the render follows the stable id
			w.events.append(ev)
	for e: SimEntity in w.entities.values():
		if e.gather_node < 0:
			continue
		if e.dead_ticks > 0 or not node_ready(w, e.gather_node):
			cancel_gather(w, e)
			continue
		e.gather_ticks -= 1
		if e.gather_ticks > 0:
			continue
		var i: int = e.gather_node
		var n: Dictionary = w.nodes[i]
		var def: Dictionary = node_type(w, i)
		var y: Array = def["yield"]
		var lo: int = int(y[0])
		var hi: int = int(y[1])
		var count: int = lo + int(floor(w.node_rng.next() * float(hi - lo + 1)))
		var mat: String = def["material"]
		var got: int = Loot.give_or_drop(w, e, mat, count, float(n["x"]), float(n["z"]))
		w.node_regrow_at[i] = w.tick + regrow_ticks(w, i)
		e.gather_node = -1
		var done: Dictionary = {"type": "gather", "id": e.id, "node": i, "what": "done", "material": mat, "count": got, "x": n["x"], "z": n["z"], "nodeType": n["type"]}
		if w.regions != null:
			done["nid"] = n["id"]
		w.events.append(done)
		if got < count:
			w.events.append({"type": "materialFull", "id": e.id, "material": mat, "x": n["x"], "z": n["z"]})


# --- well ---

static func state_at_least(state: String, need: String) -> bool:
	return VILLAGE_ORDER.find(state) >= VILLAGE_ORDER.find(need)


static func well_system(w: SimWorld) -> void:
	var def: Dictionary = w.data.village
	var wl: Dictionary = def.get("well", {})
	if wl.is_empty() or not state_at_least(w.village_state, wl["healFrom"]):
		return
	var wx: float = float(def["x"]) + float(wl["x"])
	var wz: float = float(def["z"]) + float(wl["z"])
	var step: int = maxi(1, int(I32.js_round(float(wl["tickSec"]) * float(SimWorld.TICK_RATE))))
	var pause: int = int(I32.js_round(float(wl["hurtPauseSec"]) * float(SimWorld.TICK_RATE)))
	var per_tick: float = w.data.well_heal_per_sec() / float(SimWorld.TICK_RATE)
	for e: SimEntity in w.entities.values():
		if e.kind != "player" or e.dead_ticks > 0:
			continue
		var inside: bool = SimMath.hypot(e.x - wx, e.z - wz) <= float(wl["radius"])
		if not inside or e.hp >= e.max_hp or (e.hurt_tick >= 0 and w.tick - e.hurt_tick < pause):
			e.heal_acc = 0.0
			continue
		e.heal_acc += per_tick
		if w.tick % step != 0:
			continue
		var add: float = minf(e.max_hp - e.hp, floor(e.heal_acc + 1e-6))
		if add <= 0.0:
			continue
		e.heal_acc -= add
		e.hp += add
		w.events.append({"type": "heal", "id": e.id, "amount": add, "x": e.x, "z": e.z})
