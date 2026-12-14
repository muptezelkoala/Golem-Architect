class_name Combat
extends RefCounted
## Attacks, skills, damage, projectiles (port of src/sim/systems/combat.ts). Every random roll uses w.rng in
## TS order (crit, then variance; zone rolls in status_sys.gd). Static functions over a SimWorld.


static func nearest_enemy(w: SimWorld, from: SimEntity, max_dist: float) -> SimEntity:
	var best: SimEntity = null
	var best_d: float = max_dist
	for o: SimEntity in w.entities.values():
		if o.team == from.team or not w.is_alive(o) or o.spawn_ticks > 0:
			continue
		var d: float = SimMath.hypot(o.x - from.x, o.z - from.z) - o.radius
		if d < best_d:
			best_d = d
			best = o
	return best


## Golem in a no-combat safe zone: the command is refused (event for the HUD warning).
static func refuse_in_zone(w: SimWorld, e: SimEntity) -> bool:
	if e.kind != "player" or not w.combat_blocked_at(e.x, e.z):
		return false
	w.events.append({"type": "combatBlocked", "id": e.id})
	return true


static func apply_attack_command(w: SimWorld, e: SimEntity) -> void:
	if e.cooldown_ticks > 0 or e.windup_ticks > 0 or e.dodge_active > 0:
		return
	if refuse_in_zone(w, e):
		return
	var t: SimEntity = nearest_enemy(w, e, float(w.data.k["combat"]["autoTargetRange"]))
	if t != null:
		e.facing = SimMath.quantize(atan2(t.x - e.x, t.z - e.z))
	e.windup_ticks = e.windup_total
	e.cooldown_ticks = e.cooldown_total
	w.events.append({"type": "windup", "id": e.id, "ticks": e.windup_total, "x": e.x, "z": e.z, "facing": e.facing})


static func skill_unlocked(w: SimWorld, e: SimEntity, slot: int) -> bool:
	if slot < 0 or slot >= e.skill_ids.size():
		return false
	var def: Dictionary = w.data.skills_by_id.get(e.skill_ids[slot], {})
	return not def.is_empty() and e.level >= int(def["unlockLevel"])


static func rank_of(e: SimEntity, def: Dictionary) -> Dictionary:
	return SimData.skill_rank(def, int(e.skill_ranks.get(def["id"], 1)))


## Raw damage of a skill hit: attack damage × damageMult × rank damage.
static func skill_damage(e: SimEntity, def: Dictionary) -> float:
	return e.atk_damage * float(def["damageMult"]) * float(rank_of(e, def)["damage"])


static func apply_skill_command(w: SimWorld, e: SimEntity, slot: int) -> void:
	if slot < 0 or slot >= e.skill_ids.size():
		return
	var sid: String = e.skill_ids[slot]
	var def: Dictionary = w.data.skills_by_id.get(sid, {})
	if def.is_empty() or e.skill_cd[slot] > 0 or e.dodge_active > 0 or e.level < int(def["unlockLevel"]):
		return
	if refuse_in_zone(w, e):
		return
	var rk: Dictionary = rank_of(e, def)
	var sd: Dictionary = w.data.k["skillDefaults"]
	e.skill_cd[slot] = e.skill_cd_total[slot]
	var kind: String = def["kind"]
	match kind:
		"groundSlam":
			var r: float = float(def.get("radius", sd["radiusSlam"])) * float(rk["area"])
			w.events.append({"type": "skill", "id": e.id, "skill": sid, "kind": kind, "x": e.x, "z": e.z, "radius": r})
			for o: SimEntity in w.entities.values():
				if o.team == e.team or not w.is_alive(o) or o.kind == "projectile":
					continue
				if SimMath.hypot(o.x - e.x, o.z - e.z) - o.radius > r:
					continue
				deal_damage(w, e, o, skill_damage(e, def), 0.0, o.is_down())
				if w.is_alive(o):
					StatusSys.set_airborne(w, o, w.data.sec_ticks(float(def.get("airborne", sd["airborne"])) * float(rk["duration"])))
		"dustField", "quake":
			var r: float = float(def.get("radius", sd["radiusZone"])) * float(rk["area"])
			w.events.append({"type": "skill", "id": e.id, "skill": sid, "kind": kind, "x": e.x, "z": e.z, "radius": r})
			var zn: SimWorld.Zone = SimWorld.Zone.new()
			zn.owner = e.id
			zn.team = e.team
			zn.skill = sid
			zn.kind = kind
			zn.x = e.x
			zn.z = e.z
			zn.r = r
			zn.follow = kind == "dustField"
			zn.ticks = w.data.sec_ticks(float(def.get("duration", sd["duration"])) * float(rk["duration"]))
			zn.next = 0
			zn.damage = skill_damage(e, def)
			zn.damage_taken = float(def.get("damageTaken", 1.0))
			zn.blind_ticks = w.data.sec_ticks(float(def.get("blind", 0.0)) * float(rk["duration"]))
			zn.blind_chance = float(def.get("blindChance", 0.0))
			zn.down_ticks = w.data.sec_ticks(float(def.get("down", 0.0)) * float(rk["duration"]))
			zn.down_chance = float(def.get("downChance", 0.0))
			w.zones.append(zn)
		"headbutt":
			var rng_: float = float(def.get("range", sd["range"])) * float(rk["area"])
			var t: SimEntity = nearest_enemy(w, e, rng_)
			if t != null:
				e.facing = SimMath.quantize(atan2(t.x - e.x, t.z - e.z))
			var angle: float = float(def.get("angle", sd["angle"]))
			w.events.append({"type": "skill", "id": e.id, "skill": sid, "kind": kind, "x": e.x, "z": e.z, "radius": rng_, "facing": e.facing, "angle": angle})
			var fx: float = sin(e.facing)
			var fz: float = cos(e.facing)
			for o: SimEntity in w.entities.values():
				if o.team == e.team or not w.is_alive(o) or o.kind == "projectile" or not in_arc(w, e, o, rng_, angle):
					continue
				var up: bool = o.is_airborne()
				deal_damage(w, e, o, skill_damage(e, def), 0.0 if up else float(def.get("knockback", 0.0)))
				if up and w.is_alive(o):
					StatusSys.launch(w, o, fx, fz, float(def.get("launch", 0.0)) * float(rk["area"]))


## Roll damage (crit, variance), armor, zone protection, knockback, death (XP, drops, gold).
static func deal_damage(w: SimWorld, src: SimEntity, target: SimEntity, raw: float, knockback: float = -1.0, force_crit: bool = false) -> void:
	if not w.is_alive(target):
		return
	if target.dodge_active > 0:
		return
	if target.kind == "player" and src.kind != "player" and not w.safe_zones.is_empty() and w.zone_at(target.x, target.z) >= 0:
		return # village safe zone
	var c: Dictionary = w.data.k["combat"]
	if knockback < 0.0:
		knockback = float(c["knockback"])
	var crit: bool = force_crit or (src.crit_chance > 0.0 and w.rng.next() < src.crit_chance)
	var variance: float = float(c["varianceMin"]) + w.rng.next() * float(c["varianceSpan"])
	var amount: float = maxf(1.0, I32.js_round(raw * variance * (src.crit_mult if crit else 1.0) - target.armor))
	if not w.zones.is_empty():
		var m: float = StatusSys.zone_damage_taken(w, target)
		if m < 1.0:
			amount = maxf(1.0, I32.js_round(amount * m))
	target.hp = maxf(1.0 if w.debug_invulnerable and target.kind == "player" else 0.0, target.hp - amount)
	if target.kind == "player":
		target.hurt_tick = w.tick
	w.events.append({"type": "damage", "target": target.id, "source": src.id, "amount": amount, "crit": crit, "x": target.x, "z": target.z})
	if knockback > 0.0 and target.kind == "enemy" and not target.is_airborne():
		var dx: float = target.x - src.x
		var dz: float = target.z - src.z
		var d: float = SimMath.hypot(dx, dz)
		if d == 0.0:
			d = 1.0
		target.x = SimMath.quantize(target.x + (dx / d) * knockback)
		target.z = SimMath.quantize(target.z + (dz / d) * knockback)
		target.windup_ticks = 0
	if target.hp <= 0.0:
		target.dead_ticks = 1
		target.dir_x = 0.0
		target.dir_z = 0.0
		w.events.append({"type": "death", "id": target.id, "x": target.x, "z": target.z, "by": src.id})
		if target.kind == "player":
			w.events.append({"type": "playerDied", "id": target.id})
		elif target.kind == "enemy" and src.team != target.team:
			ProgressSys.grant_kill_xp(w, target)
			Loot.roll_drop(w, target, src)
			Loot.drop_gold(w, target, src)


static func in_arc(w: SimWorld, src: SimEntity, target: SimEntity, rng_: float, arc_deg: float) -> bool:
	var dx: float = target.x - src.x
	var dz: float = target.z - src.z
	var d: float = SimMath.hypot(dx, dz)
	if d - target.radius - src.radius > rng_:
		return false
	if arc_deg >= 360.0:
		return true
	var ang: float = absf(SimMath.angle_delta(src.facing, atan2(dx, dz)))
	return d < src.radius + target.radius + float(w.data.k["combat"]["closeArcPad"]) or ang <= ((arc_deg / 2.0) * PI) / 180.0


## Ticks attack / skill timers and resolves swings that finish their windup this tick.
static func attack_system(w: SimWorld) -> void:
	for e: SimEntity in w.entities.values():
		if not w.is_alive(e):
			continue
		if e.cooldown_ticks > 0:
			e.cooldown_ticks -= 1
		for i: int in e.skill_cd.size():
			if e.skill_cd[i] > 0:
				e.skill_cd[i] -= 1
		if e.windup_ticks <= 0:
			continue
		e.windup_ticks -= 1
		if e.windup_ticks > 0:
			continue
		# Swing started outside, golem stepped into a no-combat zone meanwhile: no strike.
		if e.kind == "player" and w.combat_blocked_at(e.x, e.z):
			w.events.append({"type": "combatBlocked", "id": e.id})
			continue
		if e.is_disabled():
			continue
		w.events.append({"type": "strike", "id": e.id})
		if e.is_blind():
			if e.atk_kind == "melee":
				w.events.append({"type": "miss", "id": e.id, "x": e.x, "z": e.z})
			continue
		if e.atk_kind == "ranged" and e.proj_speed > 0.0:
			w.spawn_projectile(e, sin(e.facing), cos(e.facing))
			continue
		var cone: bool = e.cone_radius > 0.0
		var rng_: float = e.cone_radius - e.radius if cone else e.atk_range
		var arc: float = e.cone_angle if cone else e.atk_arc
		for o: SimEntity in w.entities.values():
			if o.team == e.team or not w.is_alive(o):
				continue
			if in_arc(w, e, o, rng_, arc):
				deal_damage(w, e, o, e.atk_damage)


static func projectile_system(w: SimWorld) -> void:
	var lim: float = w.half_size + float(w.data.k["combat"]["projectileEdge"])
	# One snapshot per tick, targets pre-split by team in entity order (TS iterates the live Map; only
	# projectiles are erased here and they are never targets, so order and outcome are the same).
	var all: Array[SimEntity] = []
	all.assign(w.entities.values())
	var foes: Dictionary = {}
	for p: SimEntity in all:
		if p.kind != "projectile" or not w.entities.has(p.id):
			continue
		p.x = SimMath.quantize(p.x + p.pr_vx * SimWorld.DT)
		p.z = SimMath.quantize(p.z + p.pr_vz * SimWorld.DT)
		p.pr_ttl -= 1
		if not foes.has(p.team):
			var list: Array[SimEntity] = []
			for o: SimEntity in all:
				if o.team != p.team and o.kind != "projectile":
					list.append(o)
			foes[p.team] = list
		var hit: bool = false
		var targets: Array[SimEntity] = foes[p.team]
		for o: SimEntity in targets:
			if not w.is_alive(o):
				continue
			# hypot(a, b) >= max(|a|, |b|) also in floating point: an axis gap past the reach is a sure miss.
			var reach: float = o.radius + p.radius
			if absf(o.x - p.x) > reach or absf(o.z - p.z) > reach:
				continue
			if SimMath.hypot(o.x - p.x, o.z - p.z) <= reach:
				if o.dodge_active > 0:
					continue
				var src: SimEntity = w.get_entity(p.pr_source)
				deal_damage(w, src if src != null else p, o, p.pr_damage, 0.0)
				hit = true
				break
		if hit or p.pr_ttl <= 0 or absf(p.x) > lim or absf(p.z) > lim:
			w.events.append({"type": "projectileHit", "id": p.id, "x": p.x, "z": p.z})
			w.entities.erase(p.id)
