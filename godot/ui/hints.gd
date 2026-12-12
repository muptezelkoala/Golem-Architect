class_name Hints
extends RefCounted
## Quest hints (TS src/sim/hints.ts, Aşama 26 parity): where a material comes from, for the dialogue "missing" block
## and the Quests window. Enemy types that drop it (most per kill first, at most two, ones with a camp first) with
## their camps, then the gathering node types that give it. Texts through tr().


## [{enemy, per_kill, camps: [id]}] best first (TS materialSources: per kill desc, then id).
static func material_sources(d: SimData, material: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var drops: Dictionary = d.loot["drops"]
	for enemy: String in drops:
		var per: float = 0.0
		for row: Dictionary in drops[enemy]:
			if str(row["material"]) == material:
				per += float(row["chance"]) * (float(row["min"]) + float(row["max"])) / 2.0
		if per <= 0.0:
			continue
		var camps: Array[String] = []
		for c: Dictionary in d.camps["camps"]:
			for m: Dictionary in c.get("members", []):
				if str(m["enemy"]) == enemy and int(m["count"]) > 0 and not camps.has(str(c["id"])):
					camps.append(str(c["id"]))
		out.append({"enemy": enemy, "per_kill": per, "camps": camps})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["per_kill"]) > float(b["per_kill"]) or (float(a["per_kill"]) == float(b["per_kill"]) and str(a["enemy"]) < str(b["enemy"])))
	return out


## Node type ids that give the material (nodes.json order).
static func node_sources(d: SimData, material: String) -> Array[String]:
	var out: Array[String] = []
	var types: Dictionary = d.nodes["types"]
	for id: String in types:
		if str(types[id]["material"]) == material:
			out.append(id)
	return out


## One line: "Skeleton Warrior – East Camp; Rock" (TS sourceLine without the counts, shown next to them).
static func source_line(d: SimData, material: String) -> String:
	var src: Array[Dictionary] = material_sources(d, material)
	var with_camp: Array[Dictionary] = src.filter(func(s: Dictionary) -> bool: return not (s["camps"] as Array).is_empty())
	var shown: Array[Dictionary] = (with_camp if not with_camp.is_empty() else src).slice(0, 2)
	var parts: PackedStringArray = PackedStringArray()
	for s: Dictionary in shown:
		var where: PackedStringArray = PackedStringArray()
		for c: String in s["camps"]:
			where.append(TranslationServer.translate("camp." + c))
		var w2: String = ", ".join(where) if not where.is_empty() else TranslationServer.translate("hint.no_camp")
		parts.append("%s – %s" % [TranslationServer.translate("enemy." + str(s["enemy"])), w2])
	for n: String in node_sources(d, material):
		parts.append(TranslationServer.translate("node." + n))
	return "; ".join(parts)
