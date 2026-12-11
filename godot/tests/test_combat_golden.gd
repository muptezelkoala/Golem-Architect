extends GutTest
## Combat golden (docs/golden/combat.json from tools/dev/combat-golden.ts): the same fixed-seed scenarios run in the
## Godot sim must give the same numbers. Integers exact, decimals within 1e-6. Prints
## "GOLDEN combat: <matched> matched, <mismatched> mismatched" and the first differences (report line).

const TIERS: PackedStringArray = ["common", "rare", "epic", "legendary"]
const LEVELS: Array[int] = [1, 5, 10, 15]
const TYPES: PackedStringArray = ["minion", "rogue", "warrior", "mage"]

var g: Dictionary
var cx: float = 0.0
var cz: float = 0.0
var matched: int = 0
var mismatched: int = 0
var firsts: PackedStringArray = PackedStringArray()


func before_all() -> void:
	g = GoldenIO.json("docs/golden/combat.json")
	if not g.is_empty():
		cx = g["center"]["x"]
		cz = g["center"]["z"]


func after_all() -> void:
	print("GOLDEN combat: %d matched, %d mismatched" % [matched, mismatched])
	for f: String in firsts:
		print("GOLDEN combat diff: ", f)


func _cmp(path: String, exp: Variant, got: Variant) -> void:
	if exp is Dictionary:
		var ed: Dictionary = exp
		var gd: Dictionary = got if got is Dictionary else {}
		for k: Variant in ed:
			_cmp(path + "." + str(k), ed[k], gd.get(k, null))
		return
	if exp is Array:
		var ea: Array = exp
		var ga: Array = got if got is Array else []
		if ea.size() != ga.size():
			_bad("%s: length %d != %d" % [path, ea.size(), ga.size()])
		for i: int in mini(ea.size(), ga.size()):
			_cmp("%s[%d]" % [path, i], ea[i], ga[i])
		return
	if exp is float or exp is int:
		var e: float = float(exp)
		if not (got is float or got is int or got is bool):
			_bad("%s: expected %s, got %s" % [path, exp, got])
			return
		var v: float = float(got)
		var ok: bool = v == e if e == floor(e) and absf(e) < 1e15 else absf(v - e) <= 1e-6
		if ok:
			matched += 1
		else:
			_bad("%s: expected %s, got %s" % [path, exp, got])
		return
	if str(exp) == str(got):
		matched += 1
	else:
		_bad("%s: expected %s, got %s" % [path, exp, got])


func _bad(s: String) -> void:
	mismatched += 1
	if firsts.size() < 8:
		firsts.append(s)


func _loadout(tier: String) -> Dictionary:
	var out: Dictionary = {}
	for l: Dictionary in SimFixture.data().limbs["items"]:
		if str(l["id"]).ends_with("_" + tier):
			out[l["slot"]] = l["id"]
	return out


func _dmg_log(w: SimWorld, ids: Dictionary, out: Array) -> void:
	for ev: Dictionary in w.events:
		if ev["type"] == "damage":
			out.append([w.tick, ids.get(int(ev["target"]), -1), ev["amount"], 1 if ev["crit"] else 0])


func _attack(id: int) -> Array[Dictionary]:
	return [{"type": "Attack", "entity": id}]


func test_golden_present() -> void:
	assert_false(g.is_empty(), "docs/golden/combat.json (npx tsx tools/dev/combat-golden.ts)")


func test_duels() -> void:
	var out: Array = []
	for li: int in LEVELS.size():
		for type: String in TYPES:
			var w: SimWorld = SimFixture.bare_world(101 + li)
			var p: SimEntity = w.spawn_player(_loadout(TIERS[li]), cx, cz, LEVELS[li])
			var e: SimEntity = w.spawn_enemy(type, cx + 3.0, cz)
			var ids: Dictionary = {p.id: 0, e.id: 1}
			var dmg: Array = []
			var drops: Array = []
			var kill: int = -1
			for t: int in 1800:
				w.step(_attack(p.id))
				_dmg_log(w, ids, dmg)
				for ev: Dictionary in w.events:
					if ev["type"] == "drop":
						drops.append([ev["material"], ev["count"], ev["x"], ev["z"]])
				if e.dead_ticks > 0 or p.dead_ticks > 0:
					kill = w.tick
					break
			var gh: int = 0
			var eh: int = 0
			for d: Array in dmg:
				if d[1] == 1:
					gh += 1
				elif d[1] == 0:
					eh += 1
			out.append({"level": LEVELS[li], "tier": TIERS[li], "enemy": type, "killTick": kill,
				"winner": "golem" if e.dead_ticks > 0 else ("enemy" if p.dead_ticks > 0 else "none"),
				"golemHits": gh, "enemyHits": eh, "golemHp": p.hp, "xp": p.xp, "level2": p.level, "damage": dmg,
				"drops": drops, "rng": w.rng.state, "lootRng": w.loot_rng.state,
				"golem": [p.x, p.z, p.facing], "enemyPos": [e.x, e.z]})
	var tot: int = 0
	var wins: int = 0
	for d: Dictionary in out:
		tot += (d["damage"] as Array).size()
		wins += 1 if d["winner"] == "golem" else 0
	print("GOLDEN scenarios: %d duels, %d damage events, golem won %d" % [out.size(), tot, wins])
	_cmp("duels", g.get("duels", []), out)
	assert_eq(mismatched, 0, "duels match TS (first: %s)" % [firsts[0] if not firsts.is_empty() else ""])


func _slot_of(id: String) -> int:
	var i: int = 0
	for s: Dictionary in SimFixture.data().skills:
		if s["id"] == id:
			return i
		i += 1
	return -1


func test_skills() -> void:
	var before: int = mismatched
	var plans: Array = []
	for s: Dictionary in SimFixture.data().skills:
		for rank: int in [1, 3]:
			plans.append({"name": s["id"], "rank": rank, "casts": [[0, s["id"]]]})
	plans.append({"name": "slam_headbutt", "rank": 1, "casts": [[0, "groundSlam"], [4, "headbutt"]]})
	plans.append({"name": "quake_slam", "rank": 1, "casts": [[0, "quake"], [40, "groundSlam"]]})
	plans.append({"name": "dust_shield", "rank": 1, "casts": [[0, "stoneDust"]]})
	var out: Array = []
	for pi: int in plans.size():
		var plan: Dictionary = plans[pi]
		var w: SimWorld = SimFixture.bare_world(202 + pi)
		var p: SimEntity = w.spawn_player(_loadout("common"), cx, cz, 20)
		var foes: Array[SimEntity] = []
		var type: String = "warrior" if plan["name"] == "dust_shield" else "minion"
		for i: int in 5:
			var a: float = (float(i) / 5.0) * PI * 2.0
			var e: SimEntity = w.spawn_enemy(type, cx + cos(a) * 2.5, cz + sin(a) * 2.5)
			e.spawn_ticks = 0
			foes.append(e)
		var ids: Dictionary = {p.id: 0}
		for i: int in foes.size():
			ids[foes[i].id] = i + 1
		for s: Dictionary in SimFixture.data().skills:
			p.skill_ranks[s["id"]] = plan["rank"]
		var dmg: Array = []
		var status: Dictionary = {}
		var deaths: int = 0
		for t: int in 150:
			var cmds: Array[Dictionary] = []
			for c: Array in plan["casts"]:
				if int(c[0]) == t:
					cmds.append({"type": "UseSkill", "entity": p.id, "slot": _slot_of(c[1])})
			w.step(cmds)
			_dmg_log(w, ids, dmg)
			for ev: Dictionary in w.events:
				if ev["type"] == "status":
					status[ev["status"]] = int(status.get(ev["status"], 0)) + 1
				if ev["type"] == "land":
					status["land"] = int(status.get("land", 0)) + 1
				if ev["type"] == "death":
					deaths += 1
		var fo: Array = []
		for e: SimEntity in foes:
			fo.append([e.x, e.z, e.hp, 1 if e.dead_ticks > 0 else 0])
		out.append({"name": plan["name"], "rank": plan["rank"], "damage": dmg, "status": status, "deaths": deaths, "golemHp": p.hp, "rng": w.rng.state, "foes": fo})
	_cmp("skills", g.get("skills", []), out)
	assert_eq(mismatched, before, "skills match TS")


func _chance(seed: int, kind: String) -> Dictionary:
	var w: SimWorld = SimFixture.bare_world(seed)
	var p: SimEntity = w.spawn_player(_loadout("common"), cx, cz, 1)
	p.hp = 1e9
	p.max_hp = 1e9
	for i: int in 50:
		var a: float = float(i) * 2.39996
		var r: float = 1.2 + float(i % 5) * 0.9
		var e: SimEntity = w.spawn_enemy("warrior", cx + cos(a) * r, cz + sin(a) * r)
		e.spawn_ticks = 0
		e.move_speed = 0.0
		e.max_hp = 1e9
		e.hp = 1e9
	var dust: bool = kind == "dustField"
	var zn: SimWorld.Zone = SimWorld.Zone.new()
	zn.owner = p.id
	zn.team = p.team
	zn.skill = "stoneDust" if dust else "quake"
	zn.kind = kind
	zn.x = p.x
	zn.z = p.z
	zn.r = 9.0
	zn.follow = dust
	zn.ticks = 600
	zn.next = 0
	zn.damage = 0.0
	zn.damage_taken = 1.0
	zn.blind_ticks = 90
	zn.blind_chance = 0.25 if dust else 0.0
	zn.down_ticks = 45
	zn.down_chance = 0.0 if dust else 0.3333
	w.zones.append(zn)
	var rolls: int = 0
	var hits: int = 0
	var none: Array[Dictionary] = []
	for t: int in 600:
		w.step(none)
		for ev: Dictionary in w.events:
			if ev["type"] == "zoneTick":
				for o: SimEntity in w.entities.values():
					if o.kind == "enemy" and SimMath.hypot(o.x - float(ev["x"]), o.z - float(ev["z"])) - o.radius <= float(ev["radius"]):
						rolls += 1
			if ev["type"] == "status" and ev["status"] == ("blind" if dust else "down"):
				hits += 1
	return {"kind": kind, "rolls": rolls, "hits": hits, "rate": float(hits) / float(maxi(1, rolls)), "rng": w.rng.state}


func test_chances() -> void:
	var before: int = mismatched
	var out: Array = [_chance(303, "dustField"), _chance(304, "quake")]
	_cmp("chances", g.get("chances", []), out)
	assert_eq(mismatched, before, "blind / knockdown rolls match TS")
	assert_almost_eq(float(out[0]["rate"]), 0.25, 0.05, "blind ~25 %")
	assert_almost_eq(float(out[1]["rate"]), 0.3333, 0.05, "knockdown ~1/3")


func test_drops() -> void:
	var before: int = mismatched
	var out: Array = []
	for type: String in TYPES:
		var w: SimWorld = SimFixture.bare_world(404)
		var e: SimEntity = w.spawn_enemy(type, cx, cz)
		var count: Dictionary = {}
		var stacks: Dictionary = {}
		for i: int in 10000:
			w.events.clear()
			w.pickups.clear()
			Loot.roll_drop(w, e)
			for ev: Dictionary in w.events:
				if ev["type"] == "drop":
					count[ev["material"]] = int(count.get(ev["material"], 0)) + int(ev["count"])
					stacks[ev["material"]] = int(stacks.get(ev["material"], 0)) + 1
		var gold: int = 0
		for i: int in 10000:
			gold += Loot.gold_for(w, type, i + 1, i * 7)
		out.append({"enemy": type, "count": count, "stacks": stacks, "gold": gold, "lootRng": w.loot_rng.state})
	_cmp("drops", g.get("drops", []), out)
	assert_eq(mismatched, before, "drop tables match TS (10k rolls)")


func test_camps() -> void:
	var before: int = mismatched
	var w: SimWorld = SimFixture.bare_world(505)
	w.camp_keep_hp = false
	w.half_size = float(DataStore.load_json("world")["halfSize"])
	w.walk_half = float(DataStore.load_json("world")["walkHalf"])
	var defs: Array = SimFixture.data().camps["camps"]
	var west: Dictionary = {}
	for c: Dictionary in defs:
		if c["id"] == "west":
			west = c
	var far: Vector2 = Vector2(float(west["x"]), float(west["z"]) + 60.0)
	var near: Vector2 = Vector2(float(west["x"]) + 1.0, float(west["z"]) + 6.0)
	var p: SimEntity = w.spawn_player(_loadout("rare"), far.x, far.y, 5)
	w.spawn_camps_from_defs(defs)
	var plan: Array = [[30, 0], [90, 1], [360, 0], [120, 1]]
	var snaps: Array = []
	var none: Array[Dictionary] = []
	for step: Array in plan:
		var at: Vector2 = near if int(step[1]) == 1 else far
		p.x = float(at.x)
		p.z = float(at.y)
		for t: int in int(step[0]):
			w.step(_attack(p.id) if int(step[1]) == 1 else none)
			if w.tick % 10 == 0:
				var row: Array = [w.tick, w.entities.size(), p.hp]
				for c: SimWorld.CampState in w.camps:
					var timers: int = 0
					for s: SimWorld.CampSlot in c.slots:
						timers += s.timer
					row.append_array([1 if c.active else 0, w.camp_alive_count(c), timers])
				snaps.append(row)
	_cmp("camps", g.get("camps", {}), {"snaps": snaps, "rng": w.rng.state, "lootRng": w.loot_rng.state})
	assert_eq(mismatched, before, "camp transitions match TS")


func test_math_parity() -> void:
	var exact: int = 0
	var n: int = 0
	var worst: float = 0.0
	for s: Array in (g.get("math", {}) as Dictionary).get("samples", []):
		var a: float = s[0]
		var b: float = s[1]
		var got: Array[float] = [SimMath.hypot(a, b), atan2(a, b), sin(a), cos(b)]
		for i: int in 4:
			n += 1
			var d: float = absf(got[i] - float(s[2 + i]))
			worst = maxf(worst, d)
			if d == 0.0:
				exact += 1
	print("GOLDEN math: %d/%d bit-exact (hypot, atan2, sin, cos), worst %s" % [exact, n, String.num_scientific(worst)])
	assert_lt(worst, 1e-12, "libm within 1e-12")
