class_name BagModel
extends RefCounted
## Bag list / detail rules (Aşama 24, TS-approved): a text list without pictures, "Name ... ×count"; limbs first
## (rarity: legendary -> common, then slot order) in their rarity colour, then materials (materials.json order).
## Detail strip: a limb shows its stats (+ difference to the equipped limb of its slot) and Equip / Unequip; a
## material shows name, count and source (enemies that drop it, nodes that give it); never a "no stats" line.

const RARITY_ORDER: Dictionary = {"legendary": 0, "epic": 1, "rare": 2, "common": 3}


## [{kind: "limb", id, index, rarity, slot} ..., {kind: "material", id, count} ...]
static func rows(inv: Array[String], mats: Dictionary, data: SimData) -> Array[Dictionary]:
	var limbs: Array[Dictionary] = []
	for i: int in inv.size():
		var l: Dictionary = data.limbs_by_id.get(inv[i], {})
		if l.is_empty():
			continue
		limbs.append({"kind": "limb", "id": inv[i], "index": i, "rarity": str(l["rarity"]), "slot": str(l["slot"])})
	limbs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: int = int(RARITY_ORDER.get(a["rarity"], 9))
		var rb: int = int(RARITY_ORDER.get(b["rarity"], 9))
		if ra != rb:
			return ra < rb
		var sa: int = GolemStats.SLOTS.find(a["slot"])
		var sb: int = GolemStats.SLOTS.find(b["slot"])
		return sa < sb if sa != sb else int(a["index"]) < int(b["index"]))
	var out: Array[Dictionary] = limbs
	for id: String in data.materials:
		var n: int = int(mats.get(id, 0))
		if n > 0:
			out.append({"kind": "material", "id": id, "count": n})
	return out


## Stat lines of a limb: [[key, value]] in statOrder, non-zero only.
static func limb_stats(limb: Dictionary, order: Array) -> Array:
	var out: Array = []
	var st: Dictionary = limb.get("stats", {})
	for key: Variant in order:
		if st.has(key) and absf(float(st[key])) > 1e-9:
			out.append([str(key), float(st[key])])
	return out


## Stat change if `limb_id` replaced the limb in its slot: {key: diff} (non-zero only).
static func equip_diff(data: SimData, loadout: Dictionary, level: int, limb_id: String) -> Dictionary:
	var l: Dictionary = data.limbs_by_id.get(limb_id, {})
	if l.is_empty():
		return {}
	var before: Dictionary = data.compute_stats(loadout, level)
	var lo: Dictionary = loadout.duplicate()
	lo[str(l["slot"])] = limb_id
	var after: Dictionary = data.compute_stats(lo, level)
	var out: Dictionary = {}
	for key: String in after:
		var d: float = float(after[key]) - float(before.get(key, 0.0))
		if absf(d) > 1e-9:
			out[key] = d
	return out


## Where a material comes from: {enemies: [enemy ids], nodes: [node type ids]}.
static func sources(id: String, data: SimData, nodes: Dictionary) -> Dictionary:
	var en: Array = []
	var drops: Dictionary = data.loot.get("drops", {})
	for e: String in drops:
		for d: Dictionary in drops[e]:
			if str(d.get("material", "")) == id and not en.has(e):
				en.append(e)
	if id == Loot.GOLD_ID:
		for e2: String in (data.loot.get("gold", {}) as Dictionary).get("drops", {}):
			if not en.has(e2):
				en.append(e2)
	var nd: Array = []
	var types: Dictionary = nodes.get("types", {})
	for t: String in types:
		if str((types[t] as Dictionary).get("material", "")) == id:
			nd.append(t)
	return {"enemies": en, "nodes": nd}


## Stat value as shown: chances in %, multipliers with ×, the rest rounded.
static func fmt(key: String, v: float, signed: bool = false) -> String:
	var s: String = "+" if signed and v > 0.0 else ""
	match key:
		"critChance":
			return s + "%d%%" % roundi(v * 100.0)
		"critMult", "attackSpeed":
			return s + "%.2f×" % v
		"moveSpeed", "range", "dodgeCooldown":
			return s + ("%.1f" % v)
	return s + str(roundi(v))
