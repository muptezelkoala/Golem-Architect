class_name GolemStats
extends RefCounted
## computeStats (src/sim/data.ts): limbs.json base + equipped limbs + levels.json perLevel, then caps.

const SLOTS: PackedStringArray = ["head", "chest", "arm_l", "arm_r", "leg_l", "leg_r"]
const DEFAULT_LOADOUT: Dictionary = {"head": "head_common", "chest": "chest_common", "arm_l": "arm_l_common", "arm_r": "arm_r_common", "leg_l": "leg_l_common", "leg_r": "leg_r_common"}


static func compute(limbs_json: Dictionary, levels_json: Dictionary, loadout: Dictionary, level: int, max_level: int = 99) -> Dictionary:
	var s: Dictionary = (limbs_json["base"] as Dictionary).duplicate()
	var by_id: Dictionary = {}
	for l: Dictionary in limbs_json["items"]:
		by_id[l["id"]] = l
	for slot: String in SLOTS:
		var limb: Dictionary = by_id.get(loadout.get(slot, ""), {})
		var stats: Dictionary = limb.get("stats", {})
		for k: String in stats:
			s[k] = float(s.get(k, 0.0)) + float(stats[k])
	var n: int = clampi(level, 1, max_level) - 1
	var per: Dictionary = levels_json.get("perLevel", {})
	for k: String in per:
		s[k] = float(s.get(k, 0.0)) + float(per[k]) * float(n)
	s["dodgeCooldown"] = maxf(0.4, float(s["dodgeCooldown"]))
	s["critChance"] = minf(0.75, float(s["critChance"]))
	return s
