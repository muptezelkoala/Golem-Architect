class_name EnemyAI
extends RefCounted
## Data-driven monster brains (port of src/sim/systems/ai.ts). Camp members: idle (wake on notice distance or
## when hurt; the whole camp joins) -> chase/attack -> return home past the leash (heals on the way, full at
## home). Ranged keep distance. Rooted while winding up. Thinking runs every port aiThinkTicks (1 = TS).
## Safe zones (Aşama 25): a golem inside is nobody's target, enemies never walk in (keep_out).

## Derived state names for debug / render (sim keeps the TS modes).
const STATE_IDLE: String = "idle"
const STATE_CHASE: String = "chase"
const STATE_ATTACK: String = "attack"
const STATE_RETURN: String = "return"


static func state_of(e: SimEntity) -> String:
	if e.windup_ticks > 0:
		return STATE_ATTACK
	if e.camp_id != "":
		match e.camp_mode:
			SimEntity.CAMP_IDLE:
				return STATE_IDLE
			SimEntity.CAMP_RETURN:
				return STATE_RETURN
	return STATE_CHASE


static func ai_system(w: SimWorld) -> void:
	var ai: Dictionary = w.data.k["ai"]
	var think: int = maxi(1, int(ai["thinkTicks"]))
	var players: Array[SimEntity] = []
	var zoned: bool = not w.safe_zones.is_empty()
	# A golem inside a village safe zone is nobody's target; the elder on his escort is not a target either (he is no entity).
	for e: SimEntity in w.entities.values():
		if e.kind == "player" and w.is_alive(e) and (not zoned or w.zone_at(e.x, e.z) < 0):
			players.append(e)
	var regen: float = float(w.data.camps["defaults"]["regenPerSec"])
	for e: SimEntity in w.entities.values():
		if e.kind != "enemy" or not w.is_alive(e):
			continue
		# Staggered thinking (flag): between thoughts the last direction stays.
		if think > 1 and (w.tick + e.id) % think != 0:
			continue
		e.dir_x = 0.0
		e.dir_z = 0.0
		if e.has_status:
			if e.is_disabled():
				e.windup_ticks = 0
				continue
			if e.is_blind() and e.windup_ticks == 0 and e.spawn_ticks == 0:
				var h: float = StatusSys.blind_heading(w, e, w.tick)
				e.dir_x = SimMath.quantize(sin(h))
				e.dir_z = SimMath.quantize(cos(h))
				_steer(w, e)
				if zoned:
					_keep_out(w, e)
				continue
		if e.spawn_ticks > 0 or e.windup_ticks > 0:
			continue

		var in_camp: bool = e.camp_id != ""
		if in_camp and e.camp_mode == SimEntity.CAMP_RETURN:
			var hx: float = e.home_x - e.x
			var hz: float = e.home_z - e.z
			var hd: float = SimMath.hypot(hx, hz)
			e.hp = minf(e.max_hp, e.hp + e.max_hp * regen * SimWorld.DT)
			if hd <= float(ai["homeArrive"]):
				e.camp_mode = SimEntity.CAMP_IDLE
				e.hp = e.max_hp
				e.has_nav = false
			else:
				e.dir_x = SimMath.quantize(hx / hd)
				e.dir_z = SimMath.quantize(hz / hd)
				_steer(w, e)
				if zoned:
					_keep_out(w, e)
			continue

		var target: SimEntity = null
		var best: float = INF
		for p: SimEntity in players:
			var d: float = SimMath.hypot(p.x - e.x, p.z - e.z)
			if d < best:
				best = d
				target = p
		if in_camp:
			if e.camp_mode == SimEntity.CAMP_IDLE:
				if target == null or (best > e.camp_notice and e.hp >= e.max_hp):
					continue
				_alert_camp(w, e)
			else:
				var lx: float = e.leash_x if e.has_leash_center else e.home_x
				var lz: float = e.leash_z if e.has_leash_center else e.home_z
				if target == null or SimMath.hypot(lx - e.x, lz - e.z) > e.camp_leash:
					e.camp_mode = SimEntity.CAMP_RETURN
					e.has_nav = false
					continue
		if target == null:
			if zoned:
				_keep_out(w, e) # knocked / spawned inside: walk out
			continue

		var dx: float = target.x - e.x
		var dz: float = target.z - e.z
		var dd: float = best if best != 0.0 else 1.0
		var edge: float = dd - e.radius - target.radius
		var reach: float = e.cone_radius * float(ai["coneReach"]) if e.cone_radius > 0.0 else e.atk_range * float(ai["meleeReach"])

		if e.atk_kind == "ranged":
			var keep: float = float(w.data.enemies.get(e.def_id, {}).get("attack", {}).get("keepDistance", ai["keepDistance"]))
			if edge <= e.atk_range and e.cooldown_ticks == 0:
				_start_windup(w, e, dx, dz)
				continue
			var sgn: float = 1.0 if dd > keep + float(ai["keepFar"]) else (-1.0 if dd < keep - float(ai["keepNear"]) else 0.0)
			e.dir_x = SimMath.quantize((dx / dd) * sgn)
			e.dir_z = SimMath.quantize((dz / dd) * sgn)
			_steer(w, e)
			if zoned:
				_keep_out(w, e)
			continue

		if edge <= reach:
			if e.cooldown_ticks == 0:
				_start_windup(w, e, dx, dz)
			else:
				e.facing = SimMath.quantize(atan2(dx, dz))
			continue
		e.dir_x = SimMath.quantize(dx / dd)
		e.dir_z = SimMath.quantize(dz / dd)
		_steer(w, e)
		if zoned:
			_keep_out(w, e)


## One camp member noticed a golem: the rest of the camp (still calm) joins in.
static func _alert_camp(w: SimWorld, e: SimEntity) -> void:
	for o: SimEntity in w.entities.values():
		if o.kind == "enemy" and o.camp_id == e.camp_id and o.camp_mode == SimEntity.CAMP_IDLE and w.is_alive(o):
			o.camp_mode = SimEntity.CAMP_CHASE


static func _start_windup(w: SimWorld, e: SimEntity, dx: float, dz: float) -> void:
	e.facing = SimMath.quantize(atan2(dx, dz))
	e.windup_ticks = e.windup_total
	e.cooldown_ticks = e.cooldown_total
	var ev: Dictionary = {"type": "windup", "id": e.id, "ticks": e.windup_total, "x": e.x, "z": e.z, "facing": e.facing}
	if e.cone_radius > 0.0:
		ev["cone"] = [e.cone_radius, e.cone_angle]
	w.events.append(ev)


## Cheap obstacle handling: a chaser that keeps pushing but barely moves swings ~70° to one side for a while,
## then tries the direct line again; every new stuck flips the side. No path search.
static func _steer(w: SimWorld, e: SimEntity) -> void:
	var dx: float = e.dir_x
	var dz: float = e.dir_z
	if dx == 0.0 and dz == 0.0:
		return
	var ai: Dictionary = w.data.k["ai"]
	if not e.has_nav:
		e.has_nav = true
		e.nav_x = e.x
		e.nav_z = e.z
		e.nav_t = 0
		e.nav_detour = 0
		e.nav_sign = 1 if e.id % 2 != 0 else -1
	if e.nav_detour > 0:
		e.nav_detour -= 1
		var a: float = float(e.nav_sign) * float(ai["detourAngle"])
		var c: float = cos(a)
		var s: float = sin(a)
		e.dir_x = SimMath.quantize(dx * c - dz * s)
		e.dir_z = SimMath.quantize(dx * s + dz * c)
		e.nav_x = e.x
		e.nav_z = e.z
		e.nav_t = 0
		return
	e.nav_t += 1
	var check: int = int(ai["stuckCheckTicks"])
	if e.nav_t >= check:
		var moved: float = SimMath.hypot(e.x - e.nav_x, e.z - e.nav_z)
		if moved < w.move_speed_of(e) * float(check) * SimWorld.DT * float(ai["stuckFrac"]):
			e.nav_detour = int(ai["detourTicks"])
			e.nav_sign = -e.nav_sign
		e.nav_x = e.x
		e.nav_z = e.z
		e.nav_t = 0


## Enemy next to / inside a safe zone: heads straight out; near the edge the inward part of its step is removed and it
## slides along the border at full speed (head-on: side picked by id), so a chase around a village still arrives.
static func _keep_out(w: SimWorld, e: SimEntity) -> void:
	var edge: float = float(w.data.k["ai"]["zoneEdge"])
	var i: int = w.zone_at(e.x, e.z, e.radius + edge)
	if i < 0:
		return
	var s: SimWorld.SafeZone = w.safe_zones[i]
	var ox: float = e.x - s.x
	var oz: float = e.z - s.z
	var d: float = SimMath.hypot(ox, oz)
	if d == 0.0:
		d = 1.0
	ox /= d
	oz /= d
	if d < s.r + e.radius:
		e.dir_x = SimMath.quantize(ox)
		e.dir_z = SimMath.quantize(oz)
		return
	var dx: float = e.dir_x
	var dz: float = e.dir_z
	var out: float = dx * ox + dz * oz
	if out >= 0.0:
		return
	var tx: float = dx - out * ox
	var tz: float = dz - out * oz
	var tl: float = SimMath.hypot(tx, tz)
	if tl < 0.15:
		var side: float = 1.0 if e.id % 2 != 0 else -1.0
		tx = -oz * side
		tz = ox * side
		tl = 1.0
	var len: float = SimMath.hypot(dx, dz)
	e.dir_x = SimMath.quantize((tx / tl) * len)
	e.dir_z = SimMath.quantize((tz / tl) * len)
