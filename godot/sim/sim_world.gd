class_name SimWorld
extends RefCounted
## Authoritative game state (port of src/sim/World.ts, Aşama 22 subset). No Node / rendering.
## Advance only through step(commands). Step order (PORT_SPEC §1): commands -> camps -> [status, AI, attack,
## projectiles: Aşama 23] -> movement -> separation -> collision -> ground -> [pickups, nodes, village, well,
## escort, quests, codex: later stages] -> cleanup -> tick++.

const DT: float = FixedStep.DT
const TICK_RATE: int = FixedStep.TICK_RATE
const MOVE_DIR_MAX: float = 1.4
const DODGE_SPEED: float = 16.0
const DODGE_TICKS: int = 6
const CORPSE_TICKS: int = 60
const SLACK: float = 0.05
const STATIC_SHRINK: float = 0.7
const BLOCKED: float = 0.5
const HEAD_ON: float = -0.2
const SLIDE_SPEED: float = 0.8
const SLIDE_MEMORY: int = 15
const MAX_AROUND: float = 1.5


## One enemy position of a camp.
class CampSlot:
	extends RefCounted
	var enemy: String = ""
	var x: float = 0.0
	var z: float = 0.0
	var entity_id: int = 0
	var alive: bool = true
	var timer: int = 0


class CampState:
	extends RefCounted
	var id: String = ""
	var x: float = 0.0
	var z: float = 0.0
	var active: bool = false
	var leash: float = 20.0
	var respawn_ticks: int = 0
	var cleared_ticks: int = 0
	var once: bool = false
	var slots: Array[CampSlot] = []


var tick: int = 0
var next_id: int = 1
var rng: Rng
var loot_rng: Rng
var node_rng: Rng
## id -> SimEntity (insertion order = TS Map order).
var entities: Dictionary = {}
var half_size: float = 40.0
var walk_half: float = 40.0
var terrain: Terrain
var statics: StaticGrid
var camps: Array[CampState] = []
## Camps go dormant away from the golem (activation.json). Off = every camp always simulates (tests).
var camp_sleep: bool = true
var events: Array[Dictionary] = []
var activation: Dictionary = {}
var enemies_def: Dictionary = {}
var _last_safe: Dictionary = {}
var _slide_memo: Dictionary = {}
var _woke: Dictionary = {}
var _slid_x: float = 0.0
var _slid_z: float = 0.0


func _init(seed: int = 1) -> void:
	rng = Rng.new(seed)
	loot_rng = Rng.new(I32.to_i32(seed ^ 0x9e3779b9))
	node_rng = Rng.new(I32.to_i32(seed ^ 0x51ed270b))


static func seconds_to_ticks(s: float) -> int:
	return maxi(1, int(I32.js_round(s * float(TICK_RATE))))


## Static world from WorldGen (terrain, colliders, limits) + data tables.
func setup(gen: WorldGen, p_activation: Dictionary, p_enemies: Dictionary) -> void:
	terrain = gen.terrain
	statics = gen.grid
	half_size = gen.half_size
	walk_half = gen.walk_half
	activation = p_activation
	enemies_def = p_enemies


func _base(kind: String, px: float, pz: float) -> SimEntity:
	var e: SimEntity = SimEntity.new()
	e.id = next_id
	next_id += 1
	e.kind = kind
	e.x = px
	e.z = pz
	e.y = SimMath.quantize(terrain.height_at(px, pz)) if terrain != null else 0.0
	e.target_x = px
	e.target_z = pz
	e.prev_x = px
	e.prev_z = pz
	e.prev_y = e.y
	return e


func spawn_player(stats: Dictionary, px: float, pz: float) -> SimEntity:
	var e: SimEntity = _base("player", px, pz)
	e.radius = 0.6
	e.move_speed = stats["moveSpeed"]
	e.max_hp = I32.js_round(float(stats["maxHp"]))
	e.hp = e.max_hp
	e.dodge_cooldown_total = seconds_to_ticks(float(stats["dodgeCooldown"]))
	entities[e.id] = e
	return e


func spawn_enemy(def_id: String, px: float, pz: float) -> SimEntity:
	var d: Dictionary = enemies_def[def_id]
	var e: SimEntity = _base("enemy", px, pz)
	e.def_id = def_id
	e.level = int(d.get("level", 1))
	e.radius = d["radius"]
	e.move_speed = d["speed"]
	e.turn_speed = PI * 3.0
	e.max_hp = d["hp"]
	e.hp = e.max_hp
	e.spawn_ticks = TICK_RATE
	entities[e.id] = e
	events.append({"type": "spawn", "id": e.id})
	return e


func is_alive(e: SimEntity) -> bool:
	return e != null and e.dead_ticks == 0


func get_entity(id: int) -> SimEntity:
	return entities.get(id, null)


func despawn(id: int) -> void:
	entities.erase(id)
	_last_safe.erase(id)
	_slide_memo.erase(id)


## Create the camps from WorldGen homes (members stand at home; dormant away from the golem).
func spawn_camps(gen: WorldGen, camps_json: Dictionary) -> void:
	var dflt: Dictionary = camps_json["defaults"]
	for c: Dictionary in gen.camps:
		var def: Dictionary = c["def"]
		var cs: CampState = CampState.new()
		cs.id = c["id"]
		cs.x = c["x"]
		cs.z = c["z"]
		cs.leash = float(def.get("leash", dflt["leash"]))
		cs.respawn_ticks = seconds_to_ticks(float(def.get("respawn", dflt["respawn"])))
		cs.cleared_ticks = seconds_to_ticks(float(def.get("clearedRespawn", dflt["clearedRespawn"])))
		cs.once = bool(def.get("once", false))
		for s: Dictionary in c["slots"]:
			var slot: CampSlot = CampSlot.new()
			slot.enemy = s["enemy"]
			slot.x = s["x"]
			slot.z = s["z"]
			cs.slots.append(slot)
		camps.append(cs)
	stream_camps()


## Advance exactly one fixed tick.
func step(commands: Array[Dictionary]) -> void:
	events.clear()
	for e: SimEntity in entities.values():
		e.prev_x = e.x
		e.prev_z = e.z
		e.prev_y = e.y
		e.prev_facing = e.facing
	for c: Dictionary in commands:
		_apply(c)
	camp_system()
	movement_system()
	separation_system()
	collision_system()
	_ground_system()
	_cleanup()
	tick += 1


func _apply(c: Dictionary) -> void:
	var e: SimEntity = get_entity(int(c.get("entity", 0)))
	if e == null or e.dead_ticks > 0:
		return
	match str(c["type"]):
		"MoveTo":
			var lim: float = walk_half - e.radius
			e.target_x = clampf(float(c["x"]), -lim, lim)
			e.target_z = clampf(float(c["z"]), -lim, lim)
			e.move_active = true
		"MoveDir":
			var cx: float = c["x"]
			var cz: float = c["z"]
			var len: float = sqrt(cx * cx + cz * cz)
			var k: float = MOVE_DIR_MAX / len if len > MOVE_DIR_MAX else 1.0
			e.dir_x = SimMath.quantize(cx * k)
			e.dir_z = SimMath.quantize(cz * k)
		"Stop":
			e.move_active = false
			e.dir_x = 0.0
			e.dir_z = 0.0
		"Dodge":
			if e.dodge_cooldown > 0 or e.dodge_active > 0:
				return
			var dx: float = e.dir_x
			var dz: float = e.dir_z
			var dl: float = sqrt(dx * dx + dz * dz)
			if dl < 0.1:
				dx = sin(e.facing)
				dz = cos(e.facing)
			else:
				dx /= dl
				dz /= dl
			e.dodge_dir_x = SimMath.quantize(dx)
			e.dodge_dir_z = SimMath.quantize(dz)
			e.dodge_active = DODGE_TICKS
			e.dodge_cooldown = e.dodge_cooldown_total
			e.facing = SimMath.quantize(atan2(dx, dz))
			e.move_active = false
			e.windup_ticks = 0
			events.append({"type": "dodge", "id": e.id})


# --- movement (systems/movement.ts) ---

func _turn_toward(e: SimEntity, dx: float, dz: float) -> void:
	var desired: float = atan2(dx, dz)
	var delta: float = SimMath.angle_delta(e.facing, desired)
	var max_turn: float = e.turn_speed * DT
	e.facing = SimMath.quantize(e.facing + clampf(delta, -max_turn, max_turn))


func _clamp_to_arena(e: SimEntity, half: float) -> void:
	var lim: float = half - e.radius
	e.x = SimMath.quantize(clampf(e.x, -lim, lim))
	e.z = SimMath.quantize(clampf(e.z, -lim, lim))


func movement_system() -> void:
	for e: SimEntity in entities.values():
		if e.dead_ticks > 0:
			continue
		if e.dodge_cooldown > 0:
			e.dodge_cooldown -= 1
		if e.spawn_ticks > 0:
			continue
		if e.dodge_active > 0:
			e.dodge_active -= 1
			e.x += e.dodge_dir_x * DODGE_SPEED * DT
			e.z += e.dodge_dir_z * DODGE_SPEED * DT
		elif e.windup_ticks > 0:
			continue
		elif e.dir_x != 0.0 or e.dir_z != 0.0:
			var step_len: float = e.move_speed * DT
			e.x += e.dir_x * step_len
			e.z += e.dir_z * step_len
			_turn_toward(e, e.dir_x, e.dir_z)
			e.move_active = false
		elif e.move_active:
			var dx: float = e.target_x - e.x
			var dz: float = e.target_z - e.z
			var dist: float = sqrt(dx * dx + dz * dz)
			var step_len: float = e.move_speed * DT
			if dist > 1e-4:
				_turn_toward(e, dx, dz)
			if dist <= step_len:
				e.x = e.target_x
				e.z = e.target_z
				e.move_active = false
			else:
				e.x += (dx / dist) * step_len
				e.z += (dz / dist) * step_len
		else:
			continue
		_clamp_to_arena(e, walk_half)


## Pushes overlapping bodies apart; enemies yield to the golem (O(n²), n <= ~40).
func separation_system() -> void:
	var bodies: Array[SimEntity] = []
	for e: SimEntity in entities.values():
		if is_alive(e):
			bodies.append(e)
	for i: int in bodies.size():
		var a: SimEntity = bodies[i]
		for j: int in range(i + 1, bodies.size()):
			var b: SimEntity = bodies[j]
			var dx: float = b.x - a.x
			var dz: float = b.z - a.z
			var mn: float = a.radius + b.radius
			var d2: float = dx * dx + dz * dz
			if d2 >= mn * mn:
				continue
			var d: float = sqrt(d2)
			if d == 0.0:
				d = 0.001
			var overlap: float = mn - d
			var nx: float = dx / d if d2 > 0.0 else 1.0
			var nz: float = dz / d if d2 > 0.0 else 0.0
			var aw: float
			if a.kind == "player":
				aw = 0.5 if b.kind == "player" else 0.1
			else:
				aw = 0.9 if b.kind == "player" else 0.5
			if a.dodge_active > 0 or b.dodge_active > 0:
				continue
			a.x -= nx * overlap * aw
			a.z -= nz * overlap * aw
			b.x += nx * overlap * (1.0 - aw)
			b.z += nz * overlap * (1.0 - aw)
	for e: SimEntity in bodies:
		_clamp_to_arena(e, half_size)


# --- collision (systems/collision.ts): static colliders, water, wall slide ---

func nearest_dry(x: float, z: float, r: float) -> PackedFloat64Array:
	if _dry(x, z, r):
		return PackedFloat64Array([x, z])
	for ring: int in range(1, 21):
		for k: int in 16:
			var a: float = (float(k) / 16.0) * PI * 2.0
			var px: float = x + cos(a) * float(ring)
			var pz: float = z + sin(a) * float(ring)
			if absf(px) < walk_half - r and absf(pz) < walk_half - r and _dry(px, pz, r):
				return PackedFloat64Array([px, pz])
	return PackedFloat64Array([x, z])


func _dry(x: float, z: float, r: float) -> bool:
	return not terrain.is_water(x, z) and not (statics != null and statics.hits(x, z, r))


func collision_system() -> void:
	var grid: StaticGrid = statics
	var lim: float = walk_half
	for e: SimEntity in entities.values():
		if e.dead_ticks > 0:
			continue
		var r: float = e.radius
		var rs: float = r * STATIC_SHRINK
		var safe: PackedFloat64Array = _last_safe.get(e.id, PackedFloat64Array())
		var has_safe: bool = safe.size() == 2
		var x: float = e.x
		var z: float = e.z
		var m: float = lim - r
		if grid != null:
			for i: int in 4:
				var moved: bool = grid.push(x, z, rs)
				x = clampf(grid.px, -m, m)
				z = clampf(grid.pz, -m, m)
				if not moved:
					break
			if has_safe and grid.hits(x, z, rs - SLACK):
				if not grid.hits(x, safe[1], rs - SLACK):
					z = safe[1]
				elif not grid.hits(safe[0], z, rs - SLACK):
					x = safe[0]
				else:
					x = safe[0]
					z = safe[1]
		else:
			x = clampf(x, -m, m)
			z = clampf(z, -m, m)
		if not has_safe or safe[0] != x or safe[1] != z:
			if terrain.is_water(x, z):
				if has_safe and not terrain.is_water(safe[0], safe[1]):
					if not terrain.is_water(x, safe[1]):
						z = safe[1]
					elif not terrain.is_water(safe[0], z):
						x = safe[0]
					else:
						x = safe[0]
						z = safe[1]
				else:
					var d: PackedFloat64Array = nearest_dry(x, z, rs)
					x = d[0]
					z = d[1]
				if grid != null and grid.push(x, z, rs) and not terrain.is_water(grid.px, grid.pz) and not grid.hits(grid.px, grid.pz, rs - SLACK):
					x = grid.px
					z = grid.pz
		if e.kind == "player" and grid != null and has_safe and _slide_assist(e, safe[0], safe[1], x, z, rs):
			x = _slid_x
			z = _slid_z
		e.x = SimMath.quantize(x)
		e.z = SimMath.quantize(z)
		_last_safe[e.id] = PackedFloat64Array([e.x, e.z])


func _slide_assist(e: SimEntity, sx: float, sz: float, x: float, z: float, rs: float) -> bool:
	if (e.dir_x == 0.0 and e.dir_z == 0.0) or e.dodge_active > 0 or e.windup_ticks > 0 or e.spawn_ticks > 0:
		return false
	var step_len: float = e.move_speed * DT
	var memo: PackedFloat64Array = _slide_memo.get(e.id, PackedFloat64Array())
	if memo.size() == 3 and float(tick) - memo[2] > float(SLIDE_MEMORY):
		_slide_memo.erase(e.id)
		memo = PackedFloat64Array()
	var has_memo: bool = memo.size() == 3
	var progress: float = (x - sx) * memo[0] + (z - sz) * memo[1] if has_memo else SimMath.hyp(x - sx, z - sz)
	if progress >= BLOCKED * step_len:
		return false
	var grid: StaticGrid = statics
	var qx: float = sx + e.dir_x * step_len
	var qz: float = sz + e.dir_z * step_len
	var nx: float = 0.0
	var nz: float = 0.0
	var side: float = 0.0
	var cx0: float = 0.0
	var cz0: float = 0.0
	if grid.contact(qx, qz, rs):
		if grid.edge > MAX_AROUND:
			return false
		nx = grid.cnx
		nz = grid.cnz
		if grid.c_circle:
			cx0 = grid.ccx
			cz0 = grid.ccz
		else:
			side = grid.side
	else:
		return false
	if side == 0.0:
		var lateral: float = (sx - cx0) * -e.dir_z + (sz - cz0) * e.dir_x
		var t_side: float = -nz * -e.dir_z + nx * e.dir_x
		side = (-1.0 if lateral < -1e-3 else 1.0) * (-1.0 if t_side < 0.0 else 1.0)
	var dn: float = e.dir_x * nx + e.dir_z * nz
	if dn > HEAD_ON:
		return false
	var tx: float = -nz
	var tz: float = nx
	var s: float = side
	if has_memo:
		s = -1.0 if tx * memo[0] + tz * memo[1] < 0.0 else 1.0
	var cx: float = sx + tx * s * step_len * SLIDE_SPEED
	var cz: float = sz + tz * s * step_len * SLIDE_SPEED
	if grid.push(cx, cz, rs):
		cx = grid.px
		cz = grid.pz
	if grid.hits(cx, cz, rs - SLACK) or terrain.is_water(cx, cz):
		return false
	if SimMath.hyp(cx - sx, cz - sz) < BLOCKED * step_len:
		return false
	var m: float = walk_half - e.radius
	_slid_x = clampf(cx, -m, m)
	_slid_z = clampf(cz, -m, m)
	_slide_memo[e.id] = PackedFloat64Array([tx * s, tz * s, float(tick)])
	return true


func _ground_system() -> void:
	for e: SimEntity in entities.values():
		if e.x == e.ground_x and e.z == e.ground_z:
			continue
		e.ground_x = e.x
		e.ground_z = e.z
		e.y = SimMath.quantize(terrain.height_at(e.x, e.z))


func _cleanup() -> void:
	var gone: Array[int] = []
	for e: SimEntity in entities.values():
		if e.spawn_ticks > 0:
			e.spawn_ticks -= 1
		if e.dead_ticks > 0:
			e.dead_ticks += 1
			if e.kind == "enemy" and e.dead_ticks > CORPSE_TICKS:
				gone.append(e.id)
	for id: int in gone:
		entities.erase(id)
		_last_safe.erase(id)


# --- camps: world streaming (systems/camps.ts, R1) ---

func enter_radius() -> float:
	return float(activation["viewDistance"]) + float(activation["margin"])


func exit_radius() -> float:
	return enter_radius() + float(activation["hysteresis"])


func max_active() -> int:
	return int(activation["maxActive"])


func golem_distance(x: float, z: float) -> float:
	var best: float = INF
	for p: SimEntity in entities.values():
		if p.kind == "player" and is_alive(p):
			best = minf(best, SimMath.hyp(p.x - x, p.z - z))
	return best


func active_enemy_count() -> int:
	var n: int = 0
	for c: CampState in camps:
		if c.active:
			for s: CampSlot in c.slots:
				if s.entity_id != 0:
					n += 1
	return n


func camp_system() -> void:
	if camps.is_empty():
		return
	for camp: CampState in camps:
		if not camp.active:
			_tick_dormant(camp)
	stream_camps()
	for camp: CampState in camps:
		if camp.active and not _woke.has(camp):
			_refill(camp)
	_woke.clear()


## Put away / wake camps for the golem position now (no timers, no refills).
func stream_camps() -> void:
	if not camp_sleep:
		for camp: CampState in camps:
			if not camp.active:
				_activate(camp)
				_woke[camp] = true
		return
	var want: Array[CampState] = choose_active()
	for camp: CampState in camps:
		if camp.active and not want.has(camp) and not _member_in_view(camp):
			_deactivate(camp)
	var used: int = 0
	for camp: CampState in camps:
		if camp.active:
			used += camp.slots.size()
	for camp: CampState in want:
		if not camp.active and used + camp.slots.size() <= max_active():
			_activate(camp)
			used += camp.slots.size()
			_woke[camp] = true


## Camps that should be active now: in range (hysteresis by state), nearest first (stable), within maxActive.
func choose_active() -> Array[CampState]:
	var cand: Array[CampState] = []
	var dist: Array[float] = []
	for c: CampState in camps:
		var d: float = golem_distance(c.x, c.z)
		if d < (exit_radius() if c.active else enter_radius()):
			# Stable insertion (JS Array.sort is stable): distance, then active before dormant.
			var at: int = cand.size()
			while at > 0 and (dist[at - 1] > d or (dist[at - 1] == d and not cand[at - 1].active and c.active)):
				at -= 1
			cand.insert(at, c)
			dist.insert(at, d)
	var out: Array[CampState] = []
	var budget: int = max_active()
	for c: CampState in cand:
		if c.slots.size() > budget:
			continue
		budget -= c.slots.size()
		out.append(c)
	return out


func _member_in_view(camp: CampState) -> bool:
	var r: float = activation["viewDistance"]
	for slot: CampSlot in camp.slots:
		var e: SimEntity = get_entity(slot.entity_id) if slot.entity_id != 0 else null
		if e != null and golem_distance(e.x, e.z) < r:
			return true
	return false


func _cap_cleared(camp: CampState) -> void:
	if camp.once:
		return
	for slot: CampSlot in camp.slots:
		if slot.entity_id != 0 or slot.alive:
			return
	for slot: CampSlot in camp.slots:
		if slot.timer > camp.cleared_ticks:
			slot.timer = camp.cleared_ticks


func _tick_dormant(camp: CampState) -> void:
	if camp.once:
		return
	for slot: CampSlot in camp.slots:
		if slot.alive:
			continue
		if slot.timer > 0:
			slot.timer -= 1
		if slot.timer == 0:
			slot.alive = true


func _activate(camp: CampState) -> void:
	camp.active = true
	for slot: CampSlot in camp.slots:
		if slot.alive:
			spawn_camp_member(camp, slot, true)


func _deactivate(camp: CampState) -> void:
	for slot: CampSlot in camp.slots:
		if slot.entity_id == 0 and not slot.alive and slot.timer > 0:
			slot.timer -= 1
	for slot: CampSlot in camp.slots:
		if slot.entity_id == 0:
			continue
		var e: SimEntity = get_entity(slot.entity_id)
		if e != null and is_alive(e):
			slot.alive = true
		else:
			slot.alive = false
			slot.timer = camp.respawn_ticks
		despawn(slot.entity_id)
		slot.entity_id = 0
	camp.active = false
	_cap_cleared(camp)


func _refill(camp: CampState) -> void:
	var emptied: bool = false
	for slot: CampSlot in camp.slots:
		if slot.entity_id != 0:
			if entities.has(slot.entity_id):
				continue
			slot.entity_id = 0
			slot.alive = false
			slot.timer = camp.respawn_ticks
			emptied = true
			continue
		if camp.once and not slot.alive:
			continue
		if slot.timer > 0:
			slot.timer -= 1
			continue
		spawn_camp_member(camp, slot, false)
	if emptied:
		_cap_cleared(camp)


## Put a slot's enemy into the world (instant: already standing, no rise event). Placeholder until AI (Aşama 23).
func spawn_camp_member(camp: CampState, slot: CampSlot, instant: bool) -> SimEntity:
	var e: SimEntity = spawn_enemy(slot.enemy, slot.x, slot.z)
	e.camp_id = camp.id
	e.camp_slot = camp.slots.find(slot)
	e.home_x = slot.x
	e.home_z = slot.z
	if instant:
		e.spawn_ticks = 0
		if not events.is_empty() and events[-1]["type"] == "spawn" and events[-1]["id"] == e.id:
			events.pop_back()
	slot.entity_id = e.id
	slot.alive = true
	slot.timer = 0
	return e


## Kill an entity (tests / debug until combat lands in Aşama 23).
func kill(id: int) -> void:
	var e: SimEntity = get_entity(id)
	if e != null and e.dead_ticks == 0:
		e.dead_ticks = 1
		e.hp = 0.0
		events.append({"type": "death", "id": id})
