extends GutTest
## Aşama 23 rules: damage formula, AI states + leash, skills / statuses / cooldowns / unlocks, XP curve, loot and
## the full-inventory rule (port dropWhenFull), ground cap, node regrow, well, death / respawn, camp count + HP
## across dormant <-> active (port campKeepHp), corpse cap (render). Values come from res://data.

var none: Array[Dictionary] = []


func _steps(w: SimWorld, n: int) -> void:
	for i: int in n:
		w.step(none)


func _enemy(w: SimWorld, type: String, x: float, z: float) -> SimEntity:
	var e: SimEntity = w.spawn_enemy(type, x, z)
	e.spawn_ticks = 0
	return e


func _cmd(w: SimWorld, c: Dictionary) -> void:
	var cmds: Array[Dictionary] = [c]
	w.step(cmds)


# --- damage ---

func test_damage_formula_matches_ts() -> void:
	var w: SimWorld = SimFixture.bare_world(3)
	var g: SimEntity = SimFixture.golem(w, 0.0, 0.0)
	var e: SimEntity = _enemy(w, "warrior", 0.0, 2.0)
	var c: Dictionary = w.data.k["combat"]
	for seed: int in [5, 77, 901]:
		w.rng = Rng.new(seed)
		var ref: Rng = Rng.new(seed)
		e.hp = e.max_hp
		var raw: float = 20.0
		var crit: bool = g.crit_chance > 0.0 and ref.next() < g.crit_chance
		var v: float = float(c["varianceMin"]) + ref.next() * float(c["varianceSpan"])
		var amount: float = maxf(1.0, I32.js_round(raw * v * (g.crit_mult if crit else 1.0) - e.armor))
		Combat.deal_damage(w, g, e, raw, 0.0)
		assert_eq(e.hp, e.max_hp - amount, "seed %d" % seed)
	# Armor floor (at least 1) and dodge immunity.
	e.hp = e.max_hp
	e.armor = 999.0
	Combat.deal_damage(w, g, e, 1.0, 0.0)
	assert_eq(e.hp, e.max_hp - 1.0)
	var hp: float = g.hp
	g.dodge_active = 3
	Combat.deal_damage(w, e, g, 50.0)
	assert_eq(g.hp, hp, "dodging: no damage")


func test_kill_gives_xp_and_level_curve() -> void:
	var w: SimWorld = SimFixture.bare_world(4)
	var g: SimEntity = SimFixture.golem(w, 0.0, 0.0)
	var e: SimEntity = _enemy(w, "minion", 0.0, 1.5)
	Combat.deal_damage(w, g, e, 100000.0, 0.0)
	assert_gt(e.dead_ticks, 0)
	var xp: float = float(w.data.enemies["minion"]["xp"])
	assert_eq(g.xp, w.data.xp_for_kill(xp, e.level, g.level))
	# Exactly one level's worth -> level 2, remainder 0, healed (levelUpHeal), stats from the level.
	g.xp = 0.0
	g.hp = 10.0
	ProgressSys.add_xp(w, g, w.data.xp_to_next(1))
	assert_eq(g.level, 2)
	assert_eq(g.xp, 0.0)
	assert_eq(g.hp, g.max_hp)
	assert_eq(g.max_hp, float(I32.js_round(float(w.data.compute_stats(g.loadout, 2)["maxHp"]))))
	# Several levels at once; max level stops and XP resets.
	var total: float = 0.0
	for l: int in range(2, w.data.max_level):
		total += w.data.xp_to_next(l)
	ProgressSys.add_xp(w, g, total + 50.0)
	assert_eq(g.level, w.data.max_level)
	assert_eq(g.xp, 0.0)
	assert_true(is_inf(w.data.xp_to_next(w.data.max_level)))


# --- AI ---

func test_ai_notice_chase_attack_leash_return() -> void:
	var w: SimWorld = SimFixture.bare_world(5)
	var g: SimEntity = SimFixture.golem(w, 0.0, -20.0)
	var a: SimEntity = _enemy(w, "minion", 0.0, 0.0)
	var b: SimEntity = _enemy(w, "minion", 1.5, 0.0)
	for e: SimEntity in [a, b]:
		e.camp_id = "t"
		e.home_x = e.x
		e.home_z = e.z
		e.camp_mode = SimEntity.CAMP_IDLE
		e.camp_notice = 9.0
		e.camp_leash = 7.0
	_steps(w, 5)
	assert_eq(EnemyAI.state_of(a), EnemyAI.STATE_IDLE, "golem 20 u away: idle")
	g.x = 0.0
	g.z = -6.0
	_steps(w, 1)
	assert_eq(a.camp_mode, SimEntity.CAMP_CHASE, "inside notice: chase")
	assert_eq(b.camp_mode, SimEntity.CAMP_CHASE, "the camp joins")
	var attacked: bool = false
	for i: int in 150:
		w.step(none)
		if EnemyAI.state_of(a) == EnemyAI.STATE_ATTACK:
			attacked = true
			break
	assert_true(attacked, "reaches the golem and winds up")
	# Golem steps away: chasing past the leash (7 u from home) -> return, heal on the way, full at home.
	g.x = 0.0
	g.z = -13.0
	a.hp = a.max_hp * 0.5
	var returned: bool = false
	for i: int in 300:
		w.step(none)
		if a.camp_mode == SimEntity.CAMP_RETURN:
			returned = true
			break
	assert_true(returned, "leash -> return")
	for i: int in 600:
		w.step(none)
		if a.camp_mode == SimEntity.CAMP_IDLE:
			break
	assert_eq(a.camp_mode, SimEntity.CAMP_IDLE, "home again")
	assert_eq(a.hp, a.max_hp, "full HP at home")
	assert_lt(SimMath.hypot(a.x - a.home_x, a.z - a.home_z), float(w.data.k["ai"]["homeArrive"]) + 0.01)


func test_ai_think_rate_flag() -> void:
	# thinkTicks 1 (TS) thinks every tick; 3 thinks on (tick + id) % 3 == 0 only, movement still every tick.
	var w: SimWorld = SimFixture.bare_world(6)
	var g: SimEntity = SimFixture.golem(w, 0.0, -6.0)
	var e: SimEntity = _enemy(w, "minion", 0.0, 0.0)
	var ai: Dictionary = w.data.k["ai"]
	var old: int = int(ai["thinkTicks"])
	assert_eq(old, 1, "default = TS")
	w.step(none)
	ai["thinkTicks"] = 3
	var moved: int = 0
	var z0: float = e.z
	for i: int in 6:
		w.step(none)
		if e.z != z0:
			moved += 1
		z0 = e.z
	ai["thinkTicks"] = old
	assert_eq(moved, 6, "keeps walking between thoughts")
	assert_lt(e.z, 0.0, "toward the golem")
	assert_not_null(g)


# --- skills + statuses ---

func test_skill_unlocks_cooldowns_and_ranks() -> void:
	var w: SimWorld = SimFixture.bare_world(7)
	var g: SimEntity = SimFixture.golem(w, 0.0, 0.0, 1)
	var e: SimEntity = _enemy(w, "warrior", 0.0, 2.0)
	for slot: int in g.skill_ids.size():
		var def: Dictionary = w.data.skills_by_id[g.skill_ids[slot]]
		assert_eq(Combat.skill_unlocked(w, g, slot), int(def["unlockLevel"]) <= 1, g.skill_ids[slot])
	_cmd(w, {"type": "UseSkill", "entity": g.id, "slot": 3})
	assert_eq(g.skill_cd[3], 0, "Deprem locked at level 1")
	assert_eq(w.zones.size(), 0)
	_cmd(w, {"type": "UseSkill", "entity": g.id, "slot": 0})
	assert_lt(e.hp, e.max_hp, "Yer Vuruşu hits")
	assert_eq(g.skill_cd[0], g.skill_cd_total[0] - 1, "cooldown started (one tick spent)")
	var hp: float = e.hp
	_cmd(w, {"type": "UseSkill", "entity": g.id, "slot": 0})
	assert_eq(e.hp, hp, "on cooldown: nothing")
	var def0: Dictionary = w.data.skills_by_id["groundSlam"]
	g.skill_ranks = {"groundSlam": 3}
	var r3: float = Combat.skill_damage(g, def0)
	g.skill_ranks = {}
	assert_gt(r3, Combat.skill_damage(g, def0), "rank 3 hits harder")
	assert_eq(w.skill_cooldown_ticks(g, def0), g.skill_cd_total[0])


func test_slam_airborne_then_down_then_up() -> void:
	var w: SimWorld = SimFixture.bare_world(8)
	var g: SimEntity = SimFixture.golem(w, 0.0, 0.0, 1)
	var e: SimEntity = _enemy(w, "warrior", 0.0, 2.0)
	_cmd(w, {"type": "UseSkill", "entity": g.id, "slot": 0})
	assert_true(e.is_airborne(), "slam: airborne")
	assert_true(e.is_disabled())
	var down: bool = false
	var up_again: bool = false
	for i: int in 200:
		w.step(none)
		if e.is_down():
			down = true
		if down and not e.is_disabled():
			up_again = true
			break
	assert_true(down, "lands knocked down")
	assert_true(up_again, "gets up")


func test_dust_zone_protects_and_blind_melee_misses() -> void:
	var w: SimWorld = SimFixture.bare_world(9)
	var g: SimEntity = SimFixture.golem(w, 0.0, 0.0, 5)
	var e: SimEntity = _enemy(w, "minion", 0.0, 1.5)
	_cmd(w, {"type": "UseSkill", "entity": g.id, "slot": 1})
	assert_eq(w.zones.size(), 1)
	assert_eq(w.zones[0].kind, "dustField")
	assert_lt(StatusSys.zone_damage_taken(w, g), 1.0, "golem takes less inside its dust")
	StatusSys.blind(w, e, 60)
	assert_true(e.is_blind())
	var hp: float = g.hp
	e.windup_ticks = 1
	e.cooldown_ticks = 10
	var missed: bool = false
	w.step(none)
	for ev: Dictionary in w.events:
		if ev["type"] == "miss" and int(ev["id"]) == e.id:
			missed = true
	assert_true(missed, "blind melee strike misses")
	assert_eq(g.hp, hp)


func test_headbutt_launches_airborne_and_quake_zone() -> void:
	var w: SimWorld = SimFixture.bare_world(10)
	var g: SimEntity = SimFixture.golem(w, 0.0, 0.0, 15)
	g.facing = 0.0
	var e: SimEntity = _enemy(w, "warrior", 0.0, 2.5)
	StatusSys.set_airborne(w, e, 20)
	_cmd(w, {"type": "UseSkill", "entity": g.id, "slot": 2})
	assert_lt(e.hp, e.max_hp, "headbutt hits")
	assert_gt(e.st_vz, 0.0, "airborne target is thrown forward")
	_cmd(w, {"type": "UseSkill", "entity": g.id, "slot": 3})
	var quake: bool = false
	for zn: SimWorld.Zone in w.zones:
		quake = quake or zn.kind == "quake"
	assert_true(quake, "Deprem zone (level 15)")
	# Knocked down: no AI movement, windup dropped.
	var m: SimEntity = _enemy(w, "minion", 4.0, 0.0)
	m.windup_ticks = 5
	StatusSys.knock_down(w, m, 30)
	w.step(none)
	assert_eq(m.windup_ticks, 0)
	assert_eq(m.dir_x, 0.0)
	assert_eq(m.dir_z, 0.0)


# --- loot + inventory ---

func _fill(w: SimWorld, g: SimEntity) -> void:
	g.inventory.clear()
	g.materials.clear()
	var limb: String = (w.data.limbs_by_id.keys() as Array)[0]
	for i: int in int(w.data.loot["inventorySlots"]):
		g.inventory.append(limb)


func test_full_inventory_drops_instead_of_losing() -> void:
	var w: SimWorld = SimFixture.bare_world(11)
	w.loot_mode = "ground"
	var g: SimEntity = SimFixture.golem(w, 0.0, 0.0)
	_fill(w, g)
	assert_eq(Loot.slots_used(g.inventory, g.materials), 100)
	assert_false(Loot.has_free_slot(w, g.inventory, g.materials))
	var limb: String = (w.data.limbs_by_id.keys() as Array)[1]
	assert_eq(Loot.give_or_drop(w, g, "wood", 3, 10.0, 0.0), 0)
	assert_eq(Loot.give_or_drop(w, g, limb, 1, 10.0, 0.0), 0)
	assert_eq(w.pickups.size(), 2, "both on the ground")
	assert_eq(w.pickups[0].material, "wood")
	assert_eq(w.pickups[1].material, limb)
	# A free place: walk over -> wood taken (new type = 1 place); the limb stays (no place left).
	g.inventory.pop_back()
	g.x = 10.0
	w.step(none)
	assert_eq(int(g.materials.get("wood", 0)), 3)
	assert_eq(w.pickups.size(), 1)
	# Another place: the limb is picked up as well.
	g.inventory.pop_back()
	w.step(none)
	assert_eq(w.pickups.size(), 0)
	assert_eq(g.inventory.count(limb), 1)
	# Existing stacks grow without a new place.
	assert_eq(Loot.add_material(w, g, "wood", 1000), 1000)
	assert_eq(int(g.materials["wood"]), 1003)


func test_ground_cap_keeps_items_nobody_can_take() -> void:
	var w: SimWorld = SimFixture.bare_world(12)
	var g: SimEntity = SimFixture.golem(w, 0.0, 0.0)
	_fill(w, g)
	var cap: int = int(w.data.loot["pickup"]["maxOnGround"])
	for i: int in cap + 5:
		Loot.spawn_pickup(w, "stone", 1, 20.0, float(i) * 0.1, "")
	assert_eq(w.pickups.size(), cap + 5, "port: nothing lost while every golem is full")
	# With room the oldest goes to the golem instead (TS rule).
	g.inventory.pop_back()
	Loot.spawn_pickup(w, "stone", 1, 20.0, 0.0, "")
	assert_eq(int(g.materials.get("stone", 0)), 6, "oldest stacks handed over until under the cap")
	assert_eq(w.pickups.size(), cap)


func test_drop_table_rolls_from_data() -> void:
	var w: SimWorld = SimFixture.bare_world(13)
	w.loot_mode = "ground"
	var g: SimEntity = SimFixture.golem(w, 30.0, 30.0)
	var kinds: Dictionary = {}
	for i: int in 200:
		var e: SimEntity = _enemy(w, "minion", 0.0, 0.0)
		Combat.deal_damage(w, g, e, 100000.0, 0.0)
		for p: Loot.Pickup in w.pickups:
			kinds[p.material] = true
		w.pickups.clear()
	var allowed: Dictionary = {Loot.GOLD_ID: true}
	for row: Dictionary in w.data.loot["drops"]["minion"]:
		allowed[row["material"]] = true
	for k: String in kinds:
		assert_true(allowed.has(k), "drop %s from loot.json" % k)
	assert_gt(kinds.size(), 1)


# --- nodes, well, death, camps ---

func test_gather_and_regrow() -> void:
	var w: SimWorld = SimFixture.world(14)
	assert_gt(w.nodes.size(), 0)
	var i: int = 0
	var n: Dictionary = w.nodes[i]
	var g: SimEntity = SimFixture.golem(w, float(n["x"]), float(n["z"]) + 1.0)
	var mat: String = ProgressSys.node_type(w, i)["material"]
	_cmd(w, {"type": "Gather", "entity": g.id, "node": i})
	assert_eq(g.gather_node, i)
	_steps(w, ProgressSys.gather_ticks(w, i) + 1)
	assert_gt(int(g.materials.get(mat, 0)), 0, "yield from nodes.json")
	assert_false(ProgressSys.node_ready(w, i), "depleted")
	w.tick = w.node_regrow_at[i] - 1
	_steps(w, 2)
	assert_true(ProgressSys.node_ready(w, i), "regrown")


func test_well_heals_after_cleared_with_hurt_pause() -> void:
	var w: SimWorld = SimFixture.world(15)
	var v: Dictionary = w.data.village
	var wx: float = float(v["x"]) + float(v["well"]["x"])
	var wz: float = float(v["z"]) + float(v["well"]["z"])
	var g: SimEntity = SimFixture.golem(w, wx + 1.0, wz)
	g.hp = g.max_hp - 30.0
	w.village_state = "invaded"
	_steps(w, 90)
	assert_eq(g.hp, g.max_hp - 30.0, "invaded village: no healing")
	w.village_state = "cleared"
	_steps(w, 90)
	var per_sec: float = w.data.well_heal_per_sec()
	assert_gt(g.hp, g.max_hp - 30.0, "cleared: heals")
	# 90 ticks = 3 s; heals land on whole seconds (tickSec), so 2 or 3 of them.
	var healed: float = g.hp - (g.max_hp - 30.0)
	assert_between(healed, floorf(per_sec * 2.0), ceilf(per_sec * 3.0), "rate = base Lv1 max HP / fullSec")
	var hp: float = g.hp
	g.hurt_tick = w.tick
	_steps(w, int(round(float(v["well"]["hurtPauseSec"]) * 30.0)) - 1)
	assert_eq(g.hp, hp, "paused after damage")


func test_death_and_respawn_point_flag() -> void:
	var s: Node = autofree((load("res://autoload/sim.gd") as GDScript).new())
	s.set("data", SimFixture.data())
	var w: SimWorld = SimFixture.world(16)
	s.set("world", w)
	for repaired: bool in [false, true]:
		w.village_state = "repaired" if repaired else "invaded"
		var g: SimEntity = SimFixture.golem(w, 5.0, 5.0)
		s.set("player_id", g.id)
		var e: SimEntity = _enemy(w, "warrior", 5.0, 6.5)
		Combat.deal_damage(w, e, g, 100000.0, 0.0)
		w.events.append({"type": "playerDied", "id": g.id})
		s.call("_death_rules")
		var ticks: int = 0
		while g.dead_ticks > 0 and ticks < 400:
			s.call("step_tick")
			ticks += 1
		assert_eq(g.dead_ticks, 0, "back")
		# The death tick ran _death_rules once above: respawn timer = round(30 × respawn sec) in all.
		assert_eq(ticks + 1, int(I32.js_round(30.0 * w.data.death_respawn_sec())) + 1, "after death fade (world.json death)")
		var at: Vector2 = s.call("respawn_point")
		var v: Dictionary = w.data.village
		var sp: Dictionary = v["insideSpawn"] if repaired else v["outsideSpawn"]
		assert_eq(at, Vector2(float(v["x"]) + float(sp["x"]), float(v["z"]) + float(sp["z"])))
		assert_lt(SimMath.hypot(g.x - at.x, g.z - at.y), 1.5, "at the bridge / by the well")
		assert_eq(g.hp, g.max_hp)
		w.entities.erase(e.id)
		w.entities.erase(g.id)


func test_camp_keeps_count_and_hp_across_dormancy() -> void:
	var w: SimWorld = SimFixture.world(17)
	var p: SimEntity = SimFixture.golem(w, 120.0, 120.0)
	w.spawn_camps(SimFixture.gen())
	var west: SimWorld.CampState = null
	for c: SimWorld.CampState in w.camps:
		if c.id == "west":
			west = c
	p.x = west.x
	p.z = west.z + 35.0
	w.step(none)
	assert_true(west.active)
	var members: Array[SimEntity] = []
	for s: SimWorld.CampSlot in west.slots:
		members.append(w.get_entity(s.entity_id))
	var hurt: SimEntity = members[0]
	hurt.hp = hurt.max_hp * 0.4
	var kept_hp: float = hurt.hp
	var slot_hurt: int = hurt.camp_slot
	Combat.deal_damage(w, p, members[1], 100000.0, 0.0)
	var alive_before: int = w.camp_alive_count(west)
	p.z = west.z + 50.0
	w.step(none)
	assert_false(west.active, "dormant")
	p.z = west.z + 35.0
	w.step(none)
	assert_true(west.active, "active again")
	assert_eq(w.camp_alive_count(west), alive_before, "no loss, no duplicate")
	var back: SimEntity = w.get_entity(west.slots[slot_hurt].entity_id)
	assert_eq(back.hp, kept_hp, "port campKeepHp: HP kept")
	var n: int = 0
	for e: SimEntity in w.entities.values():
		if e.kind == "enemy" and e.camp_id == "west" and e.dead_ticks == 0:
			n += 1
	assert_eq(n, alive_before)
