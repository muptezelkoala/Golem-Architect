class_name StatusSys
extends RefCounted
## Statuses + skill zones (port of src/sim/systems/status.ts; parameters data/status.json). Airborne (visual arc,
## optional horizontal launch stopped by obstacles / map edge; landing -> knocked down), knocked down, blind.
## Zones (Taş Tozu follows its owner, Deprem stays): hit on the cast tick, then every zoneHitSec.


static func _st(e: SimEntity) -> void:
	if not e.has_status:
		e.has_status = true
		e.st_air = 0
		e.st_air_total = 0
		e.st_arc = 0.0
		e.st_vx = 0.0
		e.st_vz = 0.0
		e.st_px = e.x
		e.st_pz = e.z
		e.st_down = 0
		e.st_blind = 0


static func _stop(e: SimEntity) -> void:
	e.windup_ticks = 0
	e.dir_x = 0.0
	e.dir_z = 0.0


static func _event(w: SimWorld, e: SimEntity, s: String) -> void:
	w.events.append({"type": "status", "id": e.id, "status": s, "x": e.x, "z": e.z})


## Up into the air in place (Yer Vuruşu). Replaces a knockdown.
static func set_airborne(w: SimWorld, e: SimEntity, ticks: int) -> void:
	_st(e)
	e.st_air = ticks
	e.st_air_total = ticks
	e.st_arc = float(w.data.status["airborne"]["arcHeight"])
	e.st_vx = 0.0
	e.st_vz = 0.0
	e.st_down = 0
	_stop(e)
	_event(w, e, "air")


## Thrown `dist` u along (dx, dz) (Kafa Darbesi on an airborne enemy): a new short flight.
static func launch(w: SimWorld, e: SimEntity, dx: float, dz: float, dist: float) -> void:
	_st(e)
	var L: Dictionary = w.data.status["launch"]
	var sec: float = float(L["sec"])
	var len: float = SimMath.hypot(dx, dz)
	if len == 0.0:
		len = 1.0
	e.st_air = w.data.sec_ticks(sec)
	e.st_air_total = e.st_air
	e.st_arc = float(L["arcHeight"])
	e.st_vx = SimMath.quantize(((dx / len) * dist) / sec)
	e.st_vz = SimMath.quantize(((dz / len) * dist) / sec)
	e.st_px = e.x
	e.st_pz = e.z
	e.st_down = 0
	_stop(e)
	_event(w, e, "launch")


## Knocked down (Deprem, landing). Airborne enemies finish the flight first.
static func knock_down(w: SimWorld, e: SimEntity, ticks: int, announce: bool = true) -> void:
	if e.is_airborne():
		return
	_st(e)
	e.st_down = maxi(e.st_down, ticks)
	_stop(e)
	if announce:
		_event(w, e, "down")


## Blind (Taş Tozu): no target; a ranged windup is dropped, a melee one will miss.
static func blind(w: SimWorld, e: SimEntity, ticks: int) -> void:
	_st(e)
	e.st_blind = maxi(e.st_blind, ticks)
	if e.atk_kind == "ranged":
		e.windup_ticks = 0
	_event(w, e, "blind")


## Deterministic wander heading of a blind enemy (no RNG draw): changes every blind.turnSec.
static func blind_heading(w: SimWorld, e: SimEntity, tick: int) -> float:
	var bh: Dictionary = w.data.k["blindHash"]
	var kk: int = tick / w.data.sec_ticks(float(w.data.status["blind"]["turnSec"]))
	var h: int = I32.imul(e.id, int(bh["a"])) ^ I32.imul(kk + 1, int(bh["b"]))
	return float(h % int(bh["mod"])) / 1000.0


## Product of damageTaken of the zones protecting this target (owner's team inside).
static func zone_damage_taken(w: SimWorld, target: SimEntity) -> float:
	var m: float = 1.0
	for zn: SimWorld.Zone in w.zones:
		if zn.team == target.team and zn.damage_taken < 1.0 and SimMath.hypot(target.x - zn.x, target.z - zn.z) <= zn.r:
			m *= zn.damage_taken
	return m


## Zones tick (hits), then status timers and launches. Runs after commands, before the AI.
static func status_system(w: SimWorld) -> void:
	var hit_every: int = w.data.sec_ticks(float(w.data.k["zoneHitSec"]))
	var i: int = 0
	while i < w.zones.size():
		var zn: SimWorld.Zone = w.zones[i]
		var owner: SimEntity = w.get_entity(zn.owner)
		if owner == null or not w.is_alive(owner):
			w.zones.remove_at(i)
			continue
		if zn.follow:
			zn.x = owner.x
			zn.z = owner.z
		if zn.next <= 0:
			zn.next = hit_every
			w.events.append({"type": "zoneTick", "skill": zn.skill, "kind": zn.kind, "x": zn.x, "z": zn.z, "radius": zn.r})
			for o: SimEntity in w.entities.values():
				if o.team == zn.team or not w.is_alive(o) or o.kind == "projectile":
					continue
				if SimMath.hypot(o.x - zn.x, o.z - zn.z) - o.radius > zn.r:
					continue
				if zn.damage > 0.0:
					Combat.deal_damage(w, owner, o, zn.damage, 0.0)
				if not w.is_alive(o):
					continue
				if zn.blind_chance > 0.0 and w.rng.next() < zn.blind_chance:
					blind(w, o, zn.blind_ticks)
				if zn.down_chance > 0.0 and w.rng.next() < zn.down_chance:
					knock_down(w, o, zn.down_ticks)
		zn.next -= 1
		zn.ticks -= 1
		if zn.ticks <= 0:
			w.zones.remove_at(i)
			continue
		i += 1

	var lim: float = w.walk_half - 1.0 if w.walk_half > 0.0 else INF
	var blocked_frac: float = float(w.data.status["launch"]["blockedFrac"])
	var land_down: int = w.data.sec_ticks(float(w.data.status["airborne"]["landDown"]))
	for e: SimEntity in w.entities.values():
		if not e.has_status:
			continue
		if e.dead_ticks > 0:
			e.has_status = false
			e.lift = 0.0
			continue
		if e.st_air > 0:
			if e.st_vx != 0.0 or e.st_vz != 0.0:
				var want: float = SimMath.hypot(e.st_vx, e.st_vz) * SimWorld.DT
				if e.st_air < e.st_air_total and SimMath.hypot(e.x - e.st_px, e.z - e.st_pz) < want * blocked_frac:
					e.st_vx = 0.0
					e.st_vz = 0.0
				else:
					var nx: float = e.x + e.st_vx * SimWorld.DT
					var nz: float = e.z + e.st_vz * SimWorld.DT
					if absf(nx) > lim or absf(nz) > lim or (not w.safe_zones.is_empty() and w.zone_at(nx, nz, e.radius) >= 0):
						e.st_vx = 0.0
						e.st_vz = 0.0
					else:
						e.st_px = e.x
						e.st_pz = e.z
						e.x = SimMath.quantize(nx)
						e.z = SimMath.quantize(nz)
			e.st_air -= 1
			var kk: float = 1.0 - float(e.st_air) / float(e.st_air_total)
			e.lift = SimMath.quantize(4.0 * e.st_arc * kk * (1.0 - kk))
			if e.st_air == 0:
				e.lift = 0.0
				e.st_vx = 0.0
				e.st_vz = 0.0
				w.events.append({"type": "land", "id": e.id, "x": e.x, "z": e.z})
				knock_down(w, e, land_down, false)
		elif e.st_down > 0:
			e.st_down -= 1
		if e.st_blind > 0:
			e.st_blind -= 1
		if e.st_air == 0 and e.st_down == 0 and e.st_blind == 0:
			e.has_status = false
			e.lift = 0.0
