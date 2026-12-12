class_name SimData
extends RefCounted
## Read-only game tables for the sim (src/sim/data.ts): enemies with levels.json enemyBalance, skills, status,
## loot, levels, camps defaults, nodes, limbs, materials, the starting village's well, death timing, plus the
## Godot port constants (data/port/sim.json). Built once from a json loader (Data.json or DataStore in tests).

var enemies: Dictionary = {}
var enemies_raw: Dictionary = {}
var skills: Array[Dictionary] = []
var skills_by_id: Dictionary = {}
var status: Dictionary = {}
var loot: Dictionary = {}
var levels: Dictionary = {}
var max_level: int = 30
var camps: Dictionary = {}
var nodes: Dictionary = {}
var limbs: Dictionary = {}
var limbs_by_id: Dictionary = {}
var materials: Dictionary = {}
var activation: Dictionary = {}
var village: Dictionary = {}
var death: Dictionary = {}
## Aşama 25: villages.json (all), npcs.json, quests.json, dialogs.json, economy.json, recipes.json, bubbles.json.
var villages: Array = []
var villages_by_id: Dictionary = {}
var npcs: Array = []
var npcs_by_id: Dictionary = {}
var npc_roles: Dictionary = {}
var quests: Array = []
var quests_by_id: Dictionary = {}
var dialogs: Dictionary = {}
var economy: Dictionary = {}
var recipes_by_limb: Dictionary = {}
var bubbles: Dictionary = {}
var village_layout: Dictionary = {}
## data/port/sim.json
var k: Dictionary = {}
var tick_rate: int = 30
var gold_cap: int = 999999


static func from_loader(json_of: Callable) -> SimData:
	var d: SimData = SimData.new()
	d.k = json_of.call("port/sim")
	d.levels = json_of.call("levels")
	d.max_level = (d.levels["xpToNext"] as Array).size() + 1
	d.enemies_raw = json_of.call("enemies")
	d.enemies = balanced_enemies(d.enemies_raw, d.levels.get("enemyBalance", {}))
	for s: Dictionary in (json_of.call("skills") as Dictionary)["skills"]:
		d.skills.append(s)
		d.skills_by_id[s["id"]] = s
	d.status = json_of.call("status")
	d.loot = json_of.call("loot")
	d.camps = json_of.call("camps")
	d.nodes = json_of.call("nodes")
	d.limbs = json_of.call("limbs")
	for l: Dictionary in d.limbs["items"]:
		d.limbs_by_id[l["id"]] = l
	for m: Dictionary in (json_of.call("materials") as Dictionary)["items"]:
		d.materials[m["id"]] = m
	d.activation = json_of.call("activation")
	var vs: Array = (json_of.call("villages") as Dictionary)["villages"]
	d.village = vs[0] if not vs.is_empty() else {}
	d.villages = vs
	for v: Dictionary in vs:
		d.villages_by_id[v["id"]] = v
	var nj: Dictionary = json_of.call("npcs")
	d.npcs = nj["npcs"]
	d.npc_roles = nj["roles"]
	for n: Dictionary in d.npcs:
		d.npcs_by_id[n["id"]] = n
	d.quests = (json_of.call("quests") as Dictionary)["quests"]
	for q: Dictionary in d.quests:
		d.quests_by_id[q["id"]] = q
	for dl: Dictionary in (json_of.call("dialogs") as Dictionary)["dialogs"]:
		d.dialogs[dl["id"]] = dl
	d.economy = json_of.call("economy")
	for r: Dictionary in (json_of.call("recipes") as Dictionary)["recipes"]:
		d.recipes_by_limb[r["limb"]] = r
	d.bubbles = json_of.call("bubbles")
	d.village_layout = json_of.call("village")
	d.death = (json_of.call("world") as Dictionary).get("death", {})
	d.gold_cap = int((json_of.call("economy") as Dictionary).get("goldCap", 999999))
	return d


## enemies.json with enemyBalance: hp = round(hp × hpScale × hp[type]), damage = round(damage × damage[type]).
static func balanced_enemies(raw: Dictionary, b: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var hpm: Dictionary = b.get("hp", {})
	var dmm: Dictionary = b.get("damage", {})
	for id: String in raw:
		if id.begins_with("_"):
			continue
		var d: Dictionary = (raw[id] as Dictionary).duplicate(true)
		d["hp"] = maxf(1.0, I32.js_round(float(d["hp"]) * float(b.get("hpScale", 1.0)) * float(hpm.get(id, 1.0))))
		var a: Dictionary = d["attack"]
		a["damage"] = maxf(1.0, I32.js_round(float(a["damage"]) * float(dmm.get(id, 1.0))))
		out[id] = d
	return out


func sec_ticks(sec: float) -> int:
	return maxi(1, int(I32.js_round(sec * float(tick_rate))))


## XP needed for the next level (INF at the max level).
func xp_to_next(level: int) -> float:
	if level >= max_level:
		return INF
	return float((levels["xpToNext"] as Array)[maxi(1, level) - 1])


## XP for a kill: enemies.json xp scaled by the level difference (levels.json levelDiff).
func xp_for_kill(xp: float, enemy_level: int, golem_level: int) -> float:
	var L: Dictionary = levels["levelDiff"]
	var d: int = enemy_level - golem_level
	var m: float = 1.0
	if d < -int(L["grace"]):
		m = maxf(float(L["minShare"]), 1.0 - float(-d - int(L["grace"])) * float(L["below"]))
	elif d > int(L["grace"]):
		m = minf(float(L["aboveCap"]), 1.0 + float(d - int(L["grace"])) * float(L["above"]))
	return maxf(1.0, I32.js_round(xp * m))


static func quantize_stat(v: float) -> float:
	return I32.js_round(v * 1000.0) / 1000.0


## computeStats: base + equipped limbs + level bonus, then the caps (port/sim.json statCaps).
func compute_stats(loadout: Dictionary, level: int) -> Dictionary:
	var s: Dictionary = (limbs["base"] as Dictionary).duplicate()
	for slot: String in GolemStats.SLOTS:
		var limb: Dictionary = limbs_by_id.get(loadout.get(slot, ""), {})
		var stats: Dictionary = limb.get("stats", {})
		for key: String in stats:
			s[key] = float(s.get(key, 0.0)) + float(stats[key])
	var n: int = clampi(level, 1, max_level) - 1
	var per: Dictionary = levels.get("perLevel", {})
	for key: String in per:
		s[key] = float(s.get(key, 0.0)) + float(per[key]) * float(n)
	var caps: Dictionary = k["statCaps"]
	s["dodgeCooldown"] = maxf(float(caps["dodgeCooldownMin"]), float(s["dodgeCooldown"]))
	s["critChance"] = minf(float(caps["critChanceMax"]), float(s["critChance"]))
	return s


## Rank multipliers of a skill (1-based, clamped).
static func skill_rank(def: Dictionary, rank: int) -> Dictionary:
	var ranks: Array = def.get("ranks", [])
	if ranks.is_empty():
		return {"damage": 1.0, "area": 1.0, "cooldown": 1.0, "duration": 1.0}
	return ranks[clampi(rank - 1, 0, ranks.size() - 1)]


## Well heal per second: maxHp of a level-1 default golem / well.fullSec.
func well_heal_per_sec() -> float:
	var w: Dictionary = village.get("well", {})
	if w.is_empty():
		return 0.0
	return float(compute_stats(GolemStats.DEFAULT_LOADOUT, 1)["maxHp"]) / float(w["fullSec"])


## Seconds from death until the respawn (world.json death).
func death_respawn_sec() -> float:
	return float(death.get("fadeOutAt", 1.5)) + float(death.get("fadeOut", 0.8)) + float(death.get("hold", 1.7))
