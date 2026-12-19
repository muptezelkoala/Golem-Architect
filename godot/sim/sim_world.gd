class_name SimWorld
extends RefCounted
## Authoritative game state (port of src/sim/World.ts). No Node / rendering. Advance only through step(commands).
## Step order (TS World.step): commands -> camps -> status -> AI -> attack -> projectiles -> movement ->
## separation -> collision -> ground -> pickups -> pending loot -> nodes -> well -> cleanup -> tick++.
## [village, escort, quests, codex: Aşama 25.] Systems: combat.gd, status_sys.gd, enemy_ai.gd, loot.gd,
## progress_sys.gd. Constants: data/port/sim.json via SimData.

const DT: float = FixedStep.DT
const TICK_RATE: int = FixedStep.TICK_RATE


## One enemy position of a camp.
class CampSlot:
	extends RefCounted
	var enemy: String = ""
	var x: float = 0.0
	var z: float = 0.0
	var entity_id: int = 0
	var alive: bool = true
	var timer: int = 0
	## Port (campKeepHp): HP of a living member while its camp sleeps (-1 = full).
	var hp: float = -1.0


class CampState:
	extends RefCounted
	var id: String = ""
	var x: float = 0.0
	var z: float = 0.0
	var active: bool = false
	var notice: float = -1.0
	var leash: float = 20.0
	var respawn_ticks: int = 0
	var cleared_ticks: int = 0
	var once: bool = false
	var leash_center: bool = false
	var slots: Array[CampSlot] = []
	## Görev 15: region cell of the home (-1 = no world space) and the tick it froze at (-1 = live).
	var region: int = -1
	var frozen_at: int = -1


## One village's state machine entry (ticks spent in the state).
class VillageSim:
	extends RefCounted
	var id: String = ""
	var state: String = "invaded"
	var t: int = 0
	## Görev 15: region cell of the village centre and the tick it froze at (-1 = live).
	var region: int = -1
	var frozen_at: int = -1


## Village safe zone circle: enemies stay out, a golem inside is nobody's target (and may not fight when combat is false).
class SafeZone:
	extends RefCounted
	var x: float = 0.0
	var z: float = 0.0
	var r: float = 0.0
	var combat: bool = false
	var village: String = ""
	var off: bool = false


## A skill zone (Taş Tozu follows its owner, Deprem stays).
class Zone:
	extends RefCounted
	var owner: int = 0
	var team: int = 0
	var skill: String = ""
	var kind: String = ""
	var x: float = 0.0
	var z: float = 0.0
	var r: float = 0.0
	var follow: bool = false
	var ticks: int = 0
	var next: int = 0
	var damage: float = 0.0
	var damage_taken: float = 1.0
	var blind_ticks: int = 0
	var blind_chance: float = 0.0
	var down_ticks: int = 0
	var down_chance: float = 0.0


var tick: int = 0
var next_id: int = 1
var rng: Rng
var loot_rng: Rng
var node_rng: Rng
var data: SimData
## id -> SimEntity (insertion order = TS Map order).
var entities: Dictionary = {}
var half_size: float = 40.0
var walk_half: float = 40.0
## Görev 12: world space (persistent ids, region grid) and the region cells resident around the player.
## Görev 14: worlds with regional content (WorldGen.regions) stream it by the diff: colliders into statics, nodes
## into free node slots; the 300 m map keeps its whole-world content (regions null).
var space: WorldSpace
var residency: RegionResidency
## Last region diff {load, unload} (empty lists when nothing changed this tick) and the entity it follows.
var region_diff: Dictionary = {}
var region_focus: int = -1
var terrain: Terrain
var statics: StaticGrid
var camps: Array[CampState] = []
## Camps go dormant away from the golem (activation.json). Off = every camp always simulates (tests).
var camp_sleep: bool = true
## Görev 15 regional sleep: camps whose home region is not resident (and that are not active) are frozen: no per-tick
## work at all, their dormant timers catch up from the world tick when the region loads again (same numbers as
## ticking them). camps_live = the rest, in camps order; the camp loops run over it. Villages likewise (VillageSys).
var camps_live: Array[CampState] = []
## Off = no regional freezing: small worlds (<= SLEEP_MIN_CELLS region cells, the 300 m map: every camp and village
## ticks as before) and tests comparing against it (the frozen path must give the same states).
const SLEEP_MIN_CELLS: int = 16
## Görev 20e: collider shapes added / removed per tick by StaticGrid.work while region sets are queued.
const REGION_SLICE: int = 64
var region_sleep: bool = false
var _camps_by_region: Dictionary = {}
var camp_keep_hp: bool = true
var events: Array[Dictionary] = []
var zones: Array[Zone] = []
var pickups: Array[Loot.Pickup] = []
## Loot delivery (data/port/sim.json lootMode): "direct" (inventory + pending queue) | "ground" (stacks to walk over).
var loot_mode: String = "direct"
var pending_max: int = 50
var pending_every: int = 6
## Gathering nodes (static placement) and their regrow tick (0 = ready).
var nodes: Array[Dictionary] = []
var node_regrow_at: PackedInt32Array = PackedInt32Array()
## Görev 14 streaming: regional content, per resident cell the StaticGrid handle and node slots; free node slots
## ({} in nodes); depleted nodes of unloaded cells (node id -> regrow tick), so a node gathered before leaving is
## still depleted when the golem comes back (until its own regrow tick).
var regions: RegionGen
## Görev 20e: worker-thread segment searches dropped before their due tick (TravelSys reaps them when finished).
var nav_orphans: Array[int] = []
var _region_nodes: Dictionary = {}
var _node_free: PackedInt32Array = PackedInt32Array()
var node_state: Dictionary = {}
## Görev 15: home of each node_state entry (id -> [x, z]): the save files it under its region.
var node_pos: Dictionary = {}
## Görev 15: region ("cx,cz") of node_state entries restored from a save before their cell loaded.
var node_reg: Dictionary = {}
## Görev 16: the sim thread's NavGraph (long routes without a route in the command), made on first use.
var nav: NavGraph
## First village's state ("invaded" | "cleared" | "repairing" | "repaired"): the Aşama 25 state machine (VillageSys)
## keeps it in villages[0]; a world without villages (golden / combat tests) keeps this plain flag.
var _village_flag: String = "invaded"
var village_state: String:
	get:
		return villages[0].state if not villages.is_empty() else _village_flag
	set(v):
		_village_flag = v
		if not villages.is_empty():
			villages[0].state = v
## Aşama 25 (VillageSys / QuestSys / EconOps): village states, safe zones, NPC places, trader stock, elder escort.
var villages: Array[VillageSim] = []
var safe_zones: Array[SafeZone] = []
var interactables: Array[Dictionary] = []
## Golem-only circles (NPC bodies, villagers outside): flat x, z, r triples.
var npc_blockers: PackedFloat64Array = PackedFloat64Array()
var shops: Dictionary = {}
var escort: Dictionary = {}
## Per-system wall time (usec, summed) when profile is on (bench).
var profile: bool = OS.is_debug_build()  # Görev 20e: debug builds time the systems (GOLEM_SIM_SLOW)
## Debug only (main.gd --invulnerable, screenshots): player HP never drops below 1. False everywhere else, so goldens
## and RNG use are unchanged (the damage roll still happens).
var debug_invulnerable: bool = false
var prof: Dictionary = {}
var _slide_memo: Dictionary = {}
var _woke: Dictionary = {}
var _slid_x: float = 0.0
var _slid_z: float = 0.0
# collision constants (port/sim.json collision)
var _slack: float = 0.05
var _shrink: float = 0.7
var _blocked: float = 0.5
var _head_on: float = -0.2
var _slide_speed: float = 0.8
var _slide_memory: int = 15
var _max_around: float = 1.5
var _corpse_ticks: int = 60


func _init(seed: int = 1, p_data: SimData = null) -> void:
	rng = Rng.new(seed)
	loot_rng = Rng.new(I32.to_i32(seed ^ 0x9e3779b9))
	node_rng = Rng.new(I32.to_i32(seed ^ 0x51ed270b))
	if p_data != null:
		set_data(p_data)


func set_data(p_data: SimData) -> void:
	data = p_data
	var c: Dictionary = data.k["collision"]
	_slack = c["slack"]
	_shrink = c["staticShrink"]
	_blocked = c["blocked"]
	_head_on = c["headOn"]
	_slide_speed = c["slideSpeed"]
	_slide_memory = int(c["slideMemory"])
	_max_around = c["maxAround"]
	_corpse_ticks = data.sec_ticks(float(data.k["corpseSec"]))
	var port: Dictionary = data.k["port"]
	camp_keep_hp = bool(port["campKeepHp"])
	village_state = str(port["villageState"])
	loot_mode = str(port.get("lootMode", "direct"))
	pending_max = int(port.get("pendingLootMax", 50))
	pending_every = maxi(1, int(port.get("pendingTransferTicks", 6)))


static func seconds_to_ticks(s: float) -> int:
	return maxi(1, int(I32.js_round(s * float(TICK_RATE))))


## Static world from WorldGen (terrain, colliders, limits, nodes).
func setup(gen: WorldGen, p_data: SimData) -> void:
	set_data(p_data)
	terrain = gen.terrain
	statics = gen.grid
	half_size = gen.half_size
	walk_half = gen.walk_half
	space = gen.space
	residency = RegionResidency.new(space) if space != null else null
	region_sleep = space != null and space.cell_count() > SLEEP_MIN_CELLS
	nodes = gen.nodes
	node_regrow_at.resize(nodes.size())
	node_regrow_at.fill(0)
	regions = gen.regions
	if regions != null:
		# own grid (the sim thread edits it; gen.grid stays the render's read-only whole-world set)
		# Görev 15: the fixed colliders come per region (RegionGen.statics) like the generated ones
		statics = StaticGrid.new(Colliders.new())
		nodes = nodes.duplicate()


## Görev 20e: no worker search outlives the world (they hold its RegionGen).
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for id: int in nav_orphans:
		WorkerThreadPool.wait_for_task_completion(id)
	nav_orphans.clear()
	for e: SimEntity in entities.values():
		var job: Pathfind = e.nav_job as Pathfind
		if job != null and job.task >= 0:
			WorkerThreadPool.wait_for_task_completion(job.task)
			job.task = -1


func alloc_id() -> int:
	next_id += 1
	return next_id - 1


func _base(kind: String, team: int, px: float, pz: float) -> SimEntity:
	var e: SimEntity = SimEntity.new()
	e.id = alloc_id()
	e.kind = kind
	e.team = team
	e.x = px
	e.z = pz
	e.y = SimMath.quantize(terrain.height_at(px, pz)) if terrain != null else 0.0
	e.target_x = px
	e.target_z = pz
	e.prev_x = px
	e.prev_z = pz
	e.prev_y = e.y
	e.turn_speed = PI * float(data.k["turnSpeed"]["player"])
	e.dodge_cooldown_total = int(data.k["dodge"]["cooldownTicks"])
	return e


## Golem stats -> entity fields (spawn and every level-up). Health is left to the caller.
func apply_golem_stats(e: SimEntity, s: Dictionary) -> void:
	var ga: Dictionary = data.k["golemAttack"]
	e.move_speed = s["moveSpeed"]
	e.max_hp = I32.js_round(float(s["maxHp"]))
	e.armor = SimData.quantize_stat(float(s["armor"]))
	e.dodge_cooldown_total = seconds_to_ticks(float(s["dodgeCooldown"]))
	e.atk_kind = "melee"
	e.atk_damage = SimData.quantize_stat(float(s["damage"]))
	e.atk_range = s["range"]
	e.atk_arc = ga["arc"]
	e.windup_total = int(ga["windupTicks"])
	e.cooldown_total = seconds_to_ticks(float(ga["cooldownBase"]) / float(s["attackSpeed"]))
	e.crit_chance = s["critChance"]
	e.crit_mult = s["critMult"]
	for i: int in e.skill_ids.size():
		var def: Dictionary = data.skills_by_id.get(e.skill_ids[i], {})
		if not def.is_empty():
			e.skill_cd_total[i] = skill_cooldown_ticks(e, def)


func skill_cooldown_ticks(e: SimEntity, def: Dictionary) -> int:
	return seconds_to_ticks(float(def["cooldown"]) * float(SimData.skill_rank(def, int(e.skill_ranks.get(def["id"], 1)))["cooldown"]))


## Golem with the stats of its limbs plus its level bonus.
func spawn_player(loadout: Dictionary, px: float, pz: float, level: int = 1, xp: float = 0.0, skill_ranks: Dictionary = {}) -> SimEntity:
	var e: SimEntity = _base("player", 0, px, pz)
	region_focus = e.id
	e.radius = data.k["playerRadius"]
	e.loadout = loadout.duplicate()
	e.level = clampi(level, 1, data.max_level)
	e.skill_ranks = skill_ranks.duplicate()
	for d: Dictionary in data.skills:
		e.skill_ids.append(d["id"])
		e.skill_cd.append(0)
		e.skill_cd_total.append(skill_cooldown_ticks(e, d))
	apply_golem_stats(e, data.compute_stats(e.loadout, e.level))
	e.hp = e.max_hp
	e.xp = maxf(0.0, floor(xp))
	entities[e.id] = e
	if regions != null:
		_region_system()  # Görev 14: the golem's cells (colliders, nodes) before its first move
		statics.flush()  # Görev 20e: whole at spawn / restore
	return e


func spawn_enemy(def_id: String, px: float, pz: float) -> SimEntity:
	var d: Dictionary = data.enemies[def_id]
	var e: SimEntity = _base("enemy", 1, px, pz)
	e.def_id = def_id
	e.level = int(d.get("level", 1))
	e.radius = d["radius"]
	e.move_speed = d["speed"]
	e.turn_speed = PI * float(data.k["turnSpeed"]["enemy"])
	e.max_hp = d["hp"]
	e.hp = e.max_hp
	e.armor = d["armor"]
	var a: Dictionary = d["attack"]
	e.atk_kind = a["kind"]
	e.atk_damage = a["damage"]
	e.atk_range = a["range"]
	e.atk_arc = a["arc"]
	e.windup_total = seconds_to_ticks(float(a["windup"]))
	e.cooldown_total = seconds_to_ticks(float(a["cooldown"]))
	# Stagger first attacks so a fresh pack doesn't strike in unison (rng draw 1).
	e.cooldown_ticks = int(floor(rng.range_f(0.0, float(e.cooldown_total))))
	var tg: Dictionary = a.get("telegraph", {})
	if tg.get("shape", "") == "cone":
		e.cone_radius = tg["radius"]
		e.cone_angle = tg["angle"]
	var pj: Dictionary = a.get("projectile", {})
	if not pj.is_empty():
		e.proj_speed = pj["speed"]
		e.proj_radius = pj["radius"]
		e.proj_life = pj["life"]
	e.spawn_ticks = data.sec_ticks(float(data.k["spawnRiseSec"]))
	# rng draw 2.
	e.facing = SimMath.quantize(rng.range_f(-PI, PI))
	entities[e.id] = e
	events.append({"type": "spawn", "id": e.id})
	return e


func spawn_projectile(source: SimEntity, dir_x: float, dir_z: float) -> SimEntity:
	var off: float = data.k["combat"]["projectileSpawnOffset"]
	var e: SimEntity = _base("projectile", source.team, source.x + dir_x * off, source.z + dir_z * off)
	e.def_id = source.def_id
	e.radius = source.proj_radius
	e.facing = atan2(dir_x, dir_z)
	e.pr_vx = SimMath.quantize(dir_x * source.proj_speed)
	e.pr_vz = SimMath.quantize(dir_z * source.proj_speed)
	e.pr_damage = source.atk_damage
	e.pr_ttl = seconds_to_ticks(source.proj_life)
	e.pr_source = source.id
	entities[e.id] = e
	return e


## Alive body (projectiles are never "alive": TS isAlive).
func is_alive(e: SimEntity) -> bool:
	return e != null and e.dead_ticks == 0 and e.kind != "projectile"


## Index of the safe zone containing (x, z) (pad widens it), or -1.
func zone_at(x: float, z: float, pad: float = 0.0) -> int:
	for i: int in safe_zones.size():
		var s: SafeZone = safe_zones[i]
		if s.off:
			continue
		var dx: float = x - s.x
		var dz: float = z - s.z
		var r: float = s.r + pad
		if dx * dx + dz * dz < r * r:
			return i
	return -1


## A golem inside a safe zone that forbids combat.
func combat_blocked_at(x: float, z: float) -> bool:
	if safe_zones.is_empty():
		return false
	var i: int = zone_at(x, z)
	return i >= 0 and not safe_zones[i].combat


func get_entity(id: int) -> SimEntity:
	return entities.get(id, null)


func despawn(id: int) -> void:
	entities.erase(id)
	_slide_memo.erase(id)


## Walking speed: blind enemies wander at status.json blind.wanderMult of it.
func move_speed_of(e: SimEntity) -> float:
	return e.move_speed * float(data.status["blind"]["wanderMult"]) if e.is_blind() else e.move_speed


# --- camps ---

func _camp_state(def: Dictionary, dflt: Dictionary) -> CampState:
	var cs: CampState = CampState.new()
	cs.id = def["id"]
	cs.x = def["x"]
	cs.z = def["z"]
	cs.notice = float(def["notice"]) if def.get("notice") != null else -1.0
	cs.leash = float(def["leash"]) if def.get("leash") != null else float(dflt["leash"])
	cs.respawn_ticks = seconds_to_ticks(float(def["respawn"]) if def.get("respawn") != null else float(dflt["respawn"]))
	cs.cleared_ticks = seconds_to_ticks(float(def["clearedRespawn"]) if def.get("clearedRespawn") != null else float(dflt["clearedRespawn"]))
	cs.once = def.get("once") == true
	cs.leash_center = def.get("leashCenter") == true
	return cs


## Create the camps from WorldGen homes (game: homes avoid the baked colliders like the TS game).
func spawn_camps(gen: WorldGen) -> void:
	var dflt: Dictionary = data.camps["defaults"]
	for c: Dictionary in gen.camps:
		var cs: CampState = _camp_state(c["def"], dflt)
		for s: Dictionary in c["slots"]:
			var slot: CampSlot = CampSlot.new()
			slot.enemy = s["enemy"]
			slot.x = s["x"]
			slot.z = s["z"]
			cs.slots.append(slot)
		camps.append(cs)
	index_camps()
	stream_camps()


## TS World.spawnCamps(defs): homes by this world's nearestDry (tests / golden, statics may be null).
func spawn_camps_from_defs(defs: Array) -> void:
	var dflt: Dictionary = data.camps["defaults"]
	for def: Dictionary in defs:
		var cs: CampState = _camp_state(def, dflt)
		var total: int = 0
		for m: Dictionary in def["members"]:
			total += int(m["count"])
		var pts: Array = def["points"] if def.get("points") is Array else []
		for m: Dictionary in def["members"]:
			for i: int in int(m["count"]):
				var a: float = (float(cs.slots.size()) / float(maxi(1, total))) * PI * 2.0
				var r: float = float((data.enemies.get(m["enemy"], {}) as Dictionary).get("radius", 0.5))
				var hx: float = float(def["x"]) + cos(a) * float(def["spread"])
				var hz: float = float(def["z"]) + sin(a) * float(def["spread"])
				if cs.slots.size() < pts.size():
					hx = pts[cs.slots.size()][0]
					hz = pts[cs.slots.size()][1]
				var home: PackedFloat64Array = nearest_dry(hx, hz, r)
				var slot: CampSlot = CampSlot.new()
				slot.enemy = m["enemy"]
				slot.x = SimMath.quantize(home[0])
				slot.z = SimMath.quantize(home[1])
				cs.slots.append(slot)
		camps.append(cs)
	index_camps()
	stream_camps()


## Put a slot's enemy into the world (instant: already standing, no rise event).
func spawn_camp_member(camp: CampState, slot: CampSlot, instant: bool) -> SimEntity:
	var e: SimEntity = spawn_enemy(slot.enemy, slot.x, slot.z)
	e.camp_id = camp.id
	e.camp_slot = camp.slots.find(slot)
	e.home_x = slot.x
	e.home_z = slot.z
	e.camp_mode = SimEntity.CAMP_IDLE
	var dn: Variant = (data.enemies.get(slot.enemy, {}) as Dictionary).get("notice")
	e.camp_notice = camp.notice if camp.notice >= 0.0 else (float(dn) if dn != null else float(data.camps["defaults"]["notice"]))
	e.camp_leash = camp.leash
	if camp.leash_center:
		e.has_leash_center = true
		e.leash_x = camp.x
		e.leash_z = camp.z
	if instant:
		e.spawn_ticks = 0
		if not events.is_empty() and events[-1]["type"] == "spawn" and events[-1]["id"] == e.id:
			events.pop_back()
	if camp_keep_hp and slot.hp > 0.0:
		e.hp = minf(slot.hp, e.max_hp)
	slot.hp = -1.0
	slot.entity_id = e.id
	slot.alive = true
	slot.timer = 0
	return e


# --- step ---

func _t() -> int:
	return Time.get_ticks_usec() if profile else 0


func _p(key: String, t0: int) -> int:
	if not profile:
		return 0
	var t1: int = Time.get_ticks_usec()
	prof[key] = int(prof.get(key, 0)) + (t1 - t0)
	return t1


## Advance exactly one fixed tick.
func step(commands: Array[Dictionary]) -> void:
	events.clear()
	for e: SimEntity in entities.values():
		e.prev_x = e.x
		e.prev_z = e.z
		e.prev_y = e.y
		e.prev_facing = e.facing
	var dbg0: int = Time.get_ticks_usec() if OS.is_debug_build() else 0
	var dbg_touch: int = statics.touched if statics != null else 0
	var dbg_q: int = statics.queries if statics != null else 0
	var dbg_an: int = terrain.analytic_calls if terrain != null else 0
	var dbg_u: int = TravelSys.units_done
	var dbg_wait: bool = false
	for pe: SimEntity in entities.values():
		if pe.kind == "player" and pe.path.is_empty() and pe.route.size() > 0:
			dbg_wait = true
	var dbg_prof: Dictionary = prof.duplicate() if OS.is_debug_build() else {}
	for c: Dictionary in commands:
		_apply(c)
	TravelSys.system(self)
	var dbg1: int = Time.get_ticks_usec() if OS.is_debug_build() else 0
	var t: int = _t()
	camp_system()
	t = _p("camps", t)
	StatusSys.status_system(self)
	t = _p("status", t)
	EnemyAI.ai_system(self)
	t = _p("ai", t)
	Combat.attack_system(self)
	t = _p("combat", t)
	Combat.projectile_system(self)
	t = _p("projectile", t)
	movement_system()
	t = _p("move", t)
	separation_system()
	t = _p("separation", t)
	collision_system()
	t = _p("collision", t)
	_ground_system()
	t = _p("ground", t)
	Loot.pickup_system(self)
	Loot.pending_system(self)
	ProgressSys.node_system(self)
	ProgressSys.well_system(self)
	if not villages.is_empty():
		VillageSys.village_system(self)
		VillageSys.escort_system(self)
	QuestSys.quest_system(self)
	_cleanup()
	var dbg2: int = Time.get_ticks_usec() if OS.is_debug_build() else 0
	_region_system()
	_p("other", t)
	tick += 1
	# Görev 20e (debug, stats only): where a slow tick went (travel/commands, systems, region), on-demand blocks
	if OS.is_debug_build():
		var dbg3: int = Time.get_ticks_usec()
		if dbg3 - dbg0 > 30000:
			print("GOLEM_SIM_SLOW ms=%.1f travel=%.1f systems=%.1f region=%.1f touched=%d units=%d waiting=%s analytic=%d queries=%d" % [(dbg3 - dbg0) / 1000.0, (dbg1 - dbg0) / 1000.0, (dbg2 - dbg1) / 1000.0, (dbg3 - dbg2) / 1000.0, (statics.touched if statics != null else 0) - dbg_touch, TravelSys.units_done - dbg_u, dbg_wait, (terrain.analytic_calls if terrain != null else 0) - dbg_an, (statics.queries if statics != null else 0) - dbg_q])
			var parts: PackedStringArray = PackedStringArray()
			for k: String in prof:
				var d: int = int(prof[k]) - int(dbg_prof.get(k, 0))
				if d > 2000:
					parts.append("%s=%.1f" % [k, d / 1000.0])
			print("GOLEM_SIM_SLOW parts " + " ".join(parts))


func _apply(c: Dictionary) -> void:
	var type: String = c["type"]
	var e: SimEntity = get_entity(int(c.get("entity", 0)))
	if type == "Respawn":
		if e != null and e.kind == "player" and e.dead_ticks > 0:
			e.dead_ticks = 0
			e.hp = e.max_hp
			e.x = c["x"]
			e.z = c["z"]
			e.y = SimMath.quantize(terrain.height_at(e.x, e.z)) if terrain != null else 0.0
			e.dir_x = 0.0
			e.dir_z = 0.0
			e.move_active = false
			e.windup_ticks = 0
			e.dodge_active = 0
			events.append({"type": "respawn", "id": e.id, "x": e.x, "z": e.z})
		return
	if e == null or e.dead_ticks > 0:
		return
	if TravelSys.active(e) and (type == "MoveTo" or type == "Attack" or type == "UseSkill" or type == "Dodge" or type == "Stop" or type == "Gather" or (type == "MoveDir" and (float(c["x"]) != 0.0 or float(c["z"]) != 0.0))):
		TravelSys.cancel(self, e, "input")
	if e.gather_node >= 0 and (type == "MoveTo" or type == "Attack" or type == "UseSkill" or type == "Dodge" or (type == "MoveDir" and (float(c["x"]) != 0.0 or float(c["z"]) != 0.0))):
		ProgressSys.cancel_gather(self, e)
	match type:
		"Equip":
			InventoryOps.equip(self, e, int(c["index"]))
		"Unequip":
			InventoryOps.unequip(self, e, str(c["slot"]))
		"TakePending":
			Loot.take_pending(self, e)
		"Gather":
			ProgressSys.start_gather(self, e, int(c["node"]))
		"Travel":
			TravelSys.start(self, e, float(c["x"]), float(c["z"]), c.get("points", []), c.get("route", []))
		"Dialog":
			# Only next to that NPC; the quest rules are checked in QuestSys.apply_action.
			var npc: String = str(c["npc"])
			for it: Dictionary in interactables:
				if str(it.get("npc", "")) == npc:
					if SimMath.hypot(e.x - float(it["wx"]), e.z - float(it["wz"])) <= float(it["range"]) + 1.0:
						QuestSys.apply_action(self, e, npc, c["action"])
					break
		"Trade":
			if EconOps.npc_in_reach(self, e, str(c["npc"]), "trade"):
				EconOps.trade(self, e, str(c["npc"]), str(c["material"]), int(c["count"]), bool(c["buy"]))
		"RankUp":
			if EconOps.npc_in_reach(self, e, str(c["npc"]), "master"):
				EconOps.rank_up(self, e, str(c["skill"]))
		"Craft":
			EconOps.craft(self, e, str(c["limb"]))
		"MoveTo":
			var lim: float = walk_half - e.radius
			e.target_x = clampf(float(c["x"]), -lim, lim)
			e.target_z = clampf(float(c["z"]), -lim, lim)
			e.move_active = true
		"MoveDir":
			var cx: float = c["x"]
			var cz: float = c["z"]
			var len: float = sqrt(cx * cx + cz * cz)
			var mx: float = data.k["moveDirMax"]
			var kk: float = mx / len if len > mx else 1.0
			e.dir_x = SimMath.quantize(cx * kk)
			e.dir_z = SimMath.quantize(cz * kk)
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
			e.dodge_active = int(data.k["dodge"]["durationTicks"])
			e.dodge_cooldown = e.dodge_cooldown_total
			e.facing = SimMath.quantize(atan2(dx, dz))
			e.move_active = false
			e.windup_ticks = 0
			events.append({"type": "dodge", "id": e.id})
		"Attack":
			Combat.apply_attack_command(self, e)
		"UseSkill":
			Combat.apply_skill_command(self, e, int(c["slot"]))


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
	var dodge_speed: float = data.k["dodge"]["speed"]
	for e: SimEntity in entities.values():
		if e.kind == "projectile" or e.dead_ticks > 0:
			continue
		if e.dodge_cooldown > 0:
			e.dodge_cooldown -= 1
		if e.spawn_ticks > 0:
			continue
		if e.dodge_active > 0:
			e.dodge_active -= 1
			e.x += e.dodge_dir_x * dodge_speed * DT
			e.z += e.dodge_dir_z * dodge_speed * DT
		elif e.windup_ticks > 0:
			continue
		elif e.dir_x != 0.0 or e.dir_z != 0.0:
			var step_len: float = move_speed_of(e) * DT
			e.x += e.dir_x * step_len
			e.z += e.dir_z * step_len
			_turn_toward(e, e.dir_x, e.dir_z)
			e.move_active = false
		elif e.move_active:
			var dx: float = e.target_x - e.x
			var dz: float = e.target_z - e.z
			var dist: float = sqrt(dx * dx + dz * dz)
			var step_len: float = move_speed_of(e) * DT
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


## Pushes overlapping bodies apart; enemies yield to the golem (O(n²) like TS; axis test first).
func separation_system() -> void:
	var bodies: Array[SimEntity] = []
	for e: SimEntity in entities.values():
		if is_alive(e):
			bodies.append(e)
	var n: int = bodies.size()
	# Same pairs in the same order as TS; positions in packed arrays (object field reads dominate in GDScript).
	var xs: PackedFloat64Array = PackedFloat64Array()
	var zs: PackedFloat64Array = PackedFloat64Array()
	var rs: PackedFloat64Array = PackedFloat64Array()
	var pl: PackedByteArray = PackedByteArray()
	var dg: PackedByteArray = PackedByteArray()
	xs.resize(n)
	zs.resize(n)
	rs.resize(n)
	pl.resize(n)
	dg.resize(n)
	var max_r: float = 0.0
	for i: int in n:
		var e: SimEntity = bodies[i]
		xs[i] = e.x
		zs[i] = e.z
		rs[i] = e.radius
		max_r = maxf(max_r, e.radius)
		pl[i] = 1 if e.kind == "player" else 0
		dg[i] = 1 if e.dodge_active > 0 else 0
	for i: int in n:
		var a_player: bool = pl[i] == 1
		var ra: float = rs[i]
		var reach: float = ra + max_r
		for j: int in range(i + 1, n):
			var dx: float = xs[j] - xs[i]
			if dx >= reach or dx <= -reach:
				continue
			var dz: float = zs[j] - zs[i]
			var mn: float = ra + rs[j]
			# |dx| >= mn implies d² >= mn² (TS would skip too): same result, cheaper.
			if absf(dx) >= mn or absf(dz) >= mn:
				continue
			var d2: float = dx * dx + dz * dz
			if d2 >= mn * mn:
				continue
			if dg[i] == 1 or dg[j] == 1:
				continue
			var d: float = sqrt(d2)
			if d == 0.0:
				d = 0.001
			var overlap: float = mn - d
			var nx: float = dx / d if d2 > 0.0 else 1.0
			var nz: float = dz / d if d2 > 0.0 else 0.0
			var aw: float
			if a_player:
				aw = 0.5 if pl[j] == 1 else 0.1
			else:
				aw = 0.9 if pl[j] == 1 else 0.5
			xs[i] -= nx * overlap * aw
			zs[i] -= nz * overlap * aw
			xs[j] += nx * overlap * (1.0 - aw)
			zs[j] += nz * overlap * (1.0 - aw)
	for i: int in n:
		var e: SimEntity = bodies[i]
		e.x = xs[i]
		e.z = zs[i]
		_clamp_to_arena(e, half_size)


# --- collision (systems/collision.ts): static colliders, water, wall slide ---

func nearest_dry(x: float, z: float, r: float) -> PackedFloat64Array:
	if _dry(x, z, r):
		return PackedFloat64Array([x, z])
	for ring: int in range(1, 21):
		for kk: int in 16:
			var a: float = (float(kk) / 16.0) * PI * 2.0
			var px: float = x + cos(a) * float(ring)
			var pz: float = z + sin(a) * float(ring)
			if absf(px) < walk_half - r and absf(pz) < walk_half - r and _dry(px, pz, r):
				return PackedFloat64Array([px, pz])
	return PackedFloat64Array([x, z])


func _dry(x: float, z: float, r: float) -> bool:
	return not terrain.is_solid(x, z) and not (statics != null and statics.hits(x, z, r))


func collision_system() -> void:
	var grid: StaticGrid = statics
	var lim: float = walk_half
	for e: SimEntity in entities.values():
		if e.kind == "projectile" or e.dead_ticks > 0:
			continue
		var r: float = e.radius
		var rs: float = r * _shrink
		var has_safe: bool = e.has_safe
		var sx: float = e.safe_x
		var sz: float = e.safe_z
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
			if has_safe and grid.hits(x, z, rs - _slack):
				if not grid.hits(x, sz, rs - _slack):
					z = sz
				elif not grid.hits(sx, z, rs - _slack):
					x = sx
				else:
					x = sx
					z = sz
		else:
			x = clampf(x, -m, m)
			z = clampf(z, -m, m)
		if not has_safe or sx != x or sz != z:
			if terrain.is_solid(x, z):
				if has_safe and not terrain.is_solid(sx, sz):
					if not terrain.is_solid(x, sz):
						z = sz
					elif not terrain.is_solid(sx, z):
						x = sx
					else:
						x = sx
						z = sz
				else:
					var d: PackedFloat64Array = nearest_dry(x, z, rs)
					x = d[0]
					z = d[1]
				if grid != null and grid.push(x, z, rs) and not terrain.is_solid(grid.px, grid.pz) and not grid.hits(grid.px, grid.pz, rs - _slack):
					x = grid.px
					z = grid.pz
		if e.kind == "player" and npc_blockers.size() > 0:
			var bi: int = 0
			while bi < npc_blockers.size():
				var bdx: float = x - npc_blockers[bi]
				var bdz: float = z - npc_blockers[bi + 1]
				var bmin: float = npc_blockers[bi + 2] + rs
				var bd2: float = bdx * bdx + bdz * bdz
				if bd2 < bmin * bmin:
					var bd: float = sqrt(bd2)
					x = npc_blockers[bi] + (bdx / bd) * bmin if bd > 1e-6 else npc_blockers[bi] + bmin
					z = npc_blockers[bi + 1] + (bdz / bd) * bmin if bd > 1e-6 else npc_blockers[bi + 1]
				bi += 3
		if e.kind == "player" and grid != null and has_safe and _slide_assist(e, sx, sz, x, z, rs):
			x = _slid_x
			z = _slid_z
		e.x = SimMath.quantize(x)
		e.z = SimMath.quantize(z)
		e.has_safe = true
		e.safe_x = e.x
		e.safe_z = e.z


func _slide_assist(e: SimEntity, sx: float, sz: float, x: float, z: float, rs: float) -> bool:
	if (e.dir_x == 0.0 and e.dir_z == 0.0) or e.dodge_active > 0 or e.windup_ticks > 0 or e.spawn_ticks > 0:
		return false
	var step_len: float = move_speed_of(e) * DT
	var memo: PackedFloat64Array = _slide_memo.get(e.id, PackedFloat64Array())
	if memo.size() == 3 and float(tick) - memo[2] > float(_slide_memory):
		_slide_memo.erase(e.id)
		memo = PackedFloat64Array()
	var has_memo: bool = memo.size() == 3
	var progress: float = (x - sx) * memo[0] + (z - sz) * memo[1] if has_memo else SimMath.hyp(x - sx, z - sz)
	if progress >= _blocked * step_len:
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
		if grid.edge > _max_around:
			return false
		nx = grid.cnx
		nz = grid.cnz
		if grid.c_circle:
			cx0 = grid.ccx
			cz0 = grid.ccz
		else:
			side = grid.side
	else:
		# NPC bodies (TS slideAssist, Aşama 26 parity): go around a villager / NPC like a round obstacle.
		var hit: bool = false
		var bi: int = 0
		while bi < npc_blockers.size():
			var bdx: float = qx - npc_blockers[bi]
			var bdz: float = qz - npc_blockers[bi + 1]
			var bd: float = SimMath.hyp(bdx, bdz)
			if bd < npc_blockers[bi + 2] + rs:
				nx = bdx / bd if bd > 1e-6 else 1.0
				nz = bdz / bd if bd > 1e-6 else 0.0
				cx0 = npc_blockers[bi]
				cz0 = npc_blockers[bi + 1]
				hit = true
				break
			bi += 3
		if not hit:
			return false
	if side == 0.0:
		var lateral: float = (sx - cx0) * -e.dir_z + (sz - cz0) * e.dir_x
		var t_side: float = -nz * -e.dir_z + nx * e.dir_x
		side = (-1.0 if lateral < -1e-3 else 1.0) * (-1.0 if t_side < 0.0 else 1.0)
	var dn: float = e.dir_x * nx + e.dir_z * nz
	if dn > _head_on:
		return false
	var tx: float = -nz
	var tz: float = nx
	var s: float = side
	if has_memo:
		s = -1.0 if tx * memo[0] + tz * memo[1] < 0.0 else 1.0
	var cx: float = sx + tx * s * step_len * _slide_speed
	var cz: float = sz + tz * s * step_len * _slide_speed
	if grid.push(cx, cz, rs):
		cx = grid.px
		cz = grid.pz
	if grid.hits(cx, cz, rs - _slack) or terrain.is_solid(cx, cz):
		return false
	var bj: int = 0
	while bj < npc_blockers.size():
		if SimMath.hyp(cx - npc_blockers[bj], cz - npc_blockers[bj + 1]) < npc_blockers[bj + 2] + rs - _slack:
			return false
		bj += 3
	if SimMath.hyp(cx - sx, cz - sz) < _blocked * step_len:
		return false
	var m: float = walk_half - e.radius
	_slid_x = clampf(cx, -m, m)
	_slid_z = clampf(cz, -m, m)
	_slide_memo[e.id] = PackedFloat64Array([tx * s, tz * s, float(tick)])
	return true


## Entity y (render only; no sim rule reads it). Port flag groundGrid: cached 1 u grid instead of a full
## terrain sample per moved entity (TS), 7 ms -> < 0.5 ms per tick at 64 enemies (Aşama 23 bench).
func _ground_system() -> void:
	if terrain == null:
		return
	var grid: bool = bool(data.k["port"].get("groundGrid", false)) if data != null else false
	for e: SimEntity in entities.values():
		if e.x == e.ground_x and e.z == e.ground_z:
			continue
		e.ground_x = e.x
		e.ground_z = e.z
		e.y = SimMath.quantize(terrain.height_grid(e.x, e.z) if grid else terrain.height_at(e.x, e.z))


func _cleanup() -> void:
	var gone: Array[int] = []
	for e: SimEntity in entities.values():
		if e.spawn_ticks > 0:
			e.spawn_ticks -= 1
		if e.dead_ticks > 0:
			e.dead_ticks += 1
			if e.kind == "enemy" and e.dead_ticks > _corpse_ticks:
				gone.append(e.id)
	for id: int in gone:
		entities.erase(id)
	

# --- camps: world streaming (systems/camps.ts, R1) ---

func enter_radius() -> float:
	return float(data.activation["viewDistance"]) + float(data.activation["margin"])


func exit_radius() -> float:
	return enter_radius() + float(data.activation["hysteresis"])


func max_active() -> int:
	return int(data.activation["maxActive"])


func golem_distance(x: float, z: float) -> float:
	var best: float = INF
	for p: SimEntity in entities.values():
		if p.kind == "player" and is_alive(p):
			best = minf(best, SimMath.hypot(p.x - x, p.z - z))
	return best


func active_enemy_count() -> int:
	var n: int = 0
	for c: CampState in camps:
		if c.active:
			for s: CampSlot in c.slots:
				if s.entity_id != 0:
					n += 1
	return n


## Living members of a camp (abstract alive slots + live entities): conserved across sleep / wake.
func camp_alive_count(c: CampState) -> int:
	var n: int = 0
	for s: CampSlot in c.slots:
		if s.entity_id != 0:
			if is_alive(get_entity(s.entity_id)):
				n += 1
		elif s.alive:
			n += 1
	return n


func camp_system() -> void:
	if camps.is_empty():
		return
	for camp: CampState in camps_live:
		if not camp.active:
			_tick_dormant(camp)
	stream_camps()
	for camp: CampState in camps_live:
		if camp.active and not _woke.has(camp):
			_refill(camp)
	_woke.clear()


## Put away / wake camps for the golem position now (no timers, no refills).
func stream_camps() -> void:
	if not camp_sleep:
		for camp: CampState in camps_live:
			if not camp.active:
				_activate(camp)
				_woke[camp] = true
		return
	var want: Array[CampState] = choose_active()
	for camp: CampState in camps_live.duplicate():
		if camp.active and not want.has(camp) and not _member_in_view(camp):
			_deactivate(camp)
	var used: int = 0
	for camp: CampState in camps_live:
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
	for c: CampState in camps_live:
		var d: float = golem_distance(c.x, c.z)
		if d < (exit_radius() if c.active else enter_radius()):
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
	var r: float = data.activation["viewDistance"]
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
			slot.hp = e.hp if camp_keep_hp and e.hp < e.max_hp else -1.0
		else:
			slot.alive = false
			slot.timer = camp.respawn_ticks
		despawn(slot.entity_id)
		slot.entity_id = 0
	camp.active = false
	_cap_cleared(camp)
	if region_sleep and residency != null and camp.region >= 0 and not residency.resident.has(camp.region):
		_freeze_camp(camp)


## Görev 15 (save): node `id` depleted for `ticks` more (a loaded slot, else remembered for its region's load).
func set_node_depleted(id: String, ticks: int, reg: String = "") -> void:
	for i: int in nodes.size():
		if not nodes[i].is_empty() and str(nodes[i]["id"]) == id:
			node_regrow_at[i] = tick + ticks
			return
	node_state[id] = tick + ticks
	if reg != "":
		node_reg[id] = reg


## Görev 15 (save): an active camp goes dormant now (members despawned, their HP kept like walking away).
func put_camp_to_sleep(c: CampState) -> void:
	if c.active:
		_deactivate(c)


## Görev 15: region index of the camps (after spawning); camps of non-resident regions freeze at once.
func index_camps() -> void:
	_camps_by_region.clear()
	for c: CampState in camps:
		if space != null and c.region < 0:
			c.region = space.region_key_at(c.x, c.z)
		if c.region >= 0:
			if not _camps_by_region.has(c.region):
				_camps_by_region[c.region] = []
			(_camps_by_region[c.region] as Array).append(c)
			if region_sleep and residency != null and not c.active and c.frozen_at < 0 and not residency.resident.has(c.region):
				c.frozen_at = tick
	_relist_camps()


## Görev 15: region of each village centre; villages of non-resident regions sleep at once.
func index_villages() -> void:
	for v: VillageSim in villages:
		var d: Dictionary = VillageSys.def_of(self, v.id)
		if space != null and not d.is_empty():
			v.region = space.region_key_at(float(d["x"]), float(d["z"]))
		if region_sleep and residency != null and v.region >= 0 and v.frozen_at < 0 and not residency.resident.has(v.region):
			v.frozen_at = tick


func _relist_camps() -> void:
	camps_live.clear()
	for c: CampState in camps:
		if c.frozen_at < 0:
			camps_live.append(c)


func _freeze_camp(c: CampState) -> void:
	if c.active or c.frozen_at >= 0:
		return
	c.frozen_at = tick
	camps_live.erase(c)


## Dormant ticks since the freeze in one step: timer' = max(0, timer - n), alive once it reaches 0 (exactly what n
## calls of _tick_dormant give).
func _catch_up_camp(c: CampState) -> void:
	var n: int = tick - c.frozen_at
	c.frozen_at = tick
	if n <= 0 or c.once:
		return
	for slot: CampSlot in c.slots:
		if slot.alive:
			continue
		slot.timer = maxi(0, slot.timer - n)
		if slot.timer == 0:
			slot.alive = true


func _thaw_camp(c: CampState) -> void:
	if c.frozen_at < 0:
		return
	_catch_up_camp(c)
	c.frozen_at = -1
	_relist_camps()


## Görev 15: bring every frozen camp / village up to the current tick (they stay frozen): before a save.
func catch_up_frozen() -> void:
	for c: CampState in camps:
		if c.frozen_at >= 0:
			_catch_up_camp(c)
	for v: VillageSim in villages:
		if v.frozen_at >= 0:
			VillageSys.catch_up(self, v)


## Görev 15: camps / villages of region k (un)freeze with the region (a camp still active stays live until it
## deactivates; the village of a running escort stays live).
func _sleep_region(k: int, load: bool) -> void:
	if not region_sleep:
		return
	for c: CampState in _camps_by_region.get(k, []):
		if load:
			_thaw_camp(c)
		else:
			_freeze_camp(c)
	var changed: bool = false
	for v: VillageSim in villages:
		if v.region != k:
			continue
		if load and v.frozen_at >= 0:
			VillageSys.catch_up(self, v)
			v.frozen_at = -1
			changed = true
		elif not load and v.frozen_at < 0 and (escort.is_empty() or str(escort.get("phase", "")) == "done"):
			v.frozen_at = tick
			changed = true
	if changed:
		VillageSys.sync(self)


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


## Kill an entity outright (tests / debug).
func kill(id: int) -> void:
	var e: SimEntity = get_entity(id)
	if e != null and e.dead_ticks == 0:
		e.dead_ticks = 1
		e.hp = 0.0
		events.append({"type": "death", "id": id, "x": e.x, "z": e.z, "by": 0})


## Görev 12: keep the resident region cells around the player (no events, no RNG: sim state is unchanged).
func _region_system() -> void:
	if residency == null:
		return
	var e: SimEntity = get_entity(region_focus)
	if e != null:
		region_diff = residency.update(e.x, e.z)
		# Görev 13: terrain tiles follow the resident cells (eviction of the rest; new cells read now, on this
		# thread). Values never depend on it: a tile not resident is read on demand with the same numbers.
		if not (region_diff["load"] as PackedInt64Array).is_empty() or not (region_diff["unload"] as PackedInt64Array).is_empty():
			var t0: int = Time.get_ticks_usec()
			TileStore.set_resident_all("sim", residency.keys())
			var t1: int = Time.get_ticks_usec()
			terrain.warm(region_diff["load"])
			var t2: int = Time.get_ticks_usec()
			for k: int in region_diff["unload"]:
				_sleep_region(k, false)
			for k: int in region_diff["load"]:
				_sleep_region(k, true)
			var t3: int = Time.get_ticks_usec()
			var t4: int = t3
			var t5: int = t3
			if regions != null:
				# Görev 17: the ring the golem may enter next is generated on worker threads meanwhile
				var ring: PackedInt64Array = space.cells_around(e.x, e.z, space.resident_radius + 1)
				regions.prefetch(ring)
				regions.prefetch_tiles(ring)  # Görev 20e: the next cells' height / cliff tiles, ahead
				for k: int in region_diff["unload"]:
					_unload_region(k)
				t4 = Time.get_ticks_usec()
				for k: int in region_diff["load"]:
					_load_region(k)
				t5 = Time.get_ticks_usec()
			# Görev 20d (debug): timing of a region change tick (stats only, never sim state); "unload" includes regions.prefetch
			if OS.is_debug_build() and t5 - t0 > 10000:
				print("GOLEM_REGION_TICK ms=%.1f resident=%.1f warm=%.1f sleep=%.1f unload=%.1f load=%.1f n=%d/%d" % [(t5 - t0) / 1000.0, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0, (t3 - t2) / 1000.0, (t4 - t3) / 1000.0, (t5 - t4) / 1000.0, (region_diff["load"] as PackedInt64Array).size(), (region_diff["unload"] as PackedInt64Array).size()])
		# Görev 20e: queued collider blocks go in / out a fixed number of shapes per tick, nearest to the golem first
		# (count, not time: deterministic; queries already see the full result, so this only spreads the cost)
		if statics.pending() > 0:
			statics.work(REGION_SLICE, e.x, e.z)


## Görev 14: a cell's colliders and nodes enter the sim (node slots: lowest free first; depleted state restored).
func _load_region(k: int) -> void:
	var c: RegionGen.Cell = regions.acquire(k, "sim")
	# Görev 20e: queued in blocks (plan built on the worker); queries see them at once, work() fills in the rest
	statics.queue_set(k, c.plan)
	var slots: PackedInt32Array = PackedInt32Array()
	for n: Dictionary in c.nodes:
		var slot: int
		if not _node_free.is_empty():
			slot = _node_free[0]
			_node_free.remove_at(0)
		else:
			slot = nodes.size()
			nodes.append({})
			node_regrow_at.append(0)
		nodes[slot] = n
		var at: int = int(node_state.get(n["id"], 0))
		node_state.erase(n["id"])
		node_pos.erase(n["id"])
		node_reg.erase(n["id"])
		node_regrow_at[slot] = at if at > tick else 0
		if at > 0 and at <= tick:  # regrew while away: tell the render (it still draws it depleted)
			events.append({"type": "nodeRegrow", "node": slot, "x": n["x"], "z": n["z"], "nid": n["id"]})
		slots.append(slot)
	_region_nodes[k] = slots


## Görev 14: a cell leaves: its colliders go, its node slots are freed (depleted ones remember their regrow tick),
## a gather on one of them is cancelled; the content is released (regenerated identically if the golem returns).
func _unload_region(k: int) -> void:
	statics.drop_set(k)
	var gatherers: Array[SimEntity] = []  # Görev 20e: once per region, not per node slot (same order)
	for e: SimEntity in entities.values():
		if e.gather_node >= 0:
			gatherers.append(e)
	for slot: int in _region_nodes.get(k, PackedInt32Array()):
		for e: SimEntity in gatherers:
			if e.gather_node == slot:
				ProgressSys.cancel_gather(self, e)
		if node_regrow_at[slot] > tick:
			node_state[nodes[slot]["id"]] = node_regrow_at[slot]
			node_pos[nodes[slot]["id"]] = PackedFloat64Array([float(nodes[slot]["x"]), float(nodes[slot]["z"])])
		nodes[slot] = {}
		node_regrow_at[slot] = 0
		_node_free.append(slot)
	_node_free.sort()
	_region_nodes.erase(k)
	regions.release(k, "sim")
