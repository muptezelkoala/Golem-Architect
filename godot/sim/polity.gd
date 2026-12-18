class_name Polity
extends RefCounted
## Görev 19 settlement tiers and societies / kingdoms (data model only; regions.json settlementTiers + factions,
## WorldSpace.tiers / factions). Every settlement record carries tier (ruin, or a ladder id: hamlet / village / town /
## city / capital), faction ("" = independent, e.g. Orin's village) and population / prosperity / defense. The tier
## rule is a pure function (next_tier); nothing in the game calls it yet (Görev 42). A faction {id, nameKey, capital,
## settlements} has the player's relation (int, default 0); no diplomacy or war here (Görev 43-44). Capital is a
## political role: only the settlement a faction names as its capital may hold the capital tier. Save form (schema 7,
## world.polity): {settlements: {id: {tier, population, prosperity, defense}}, relations: {faction id: int}}; older
## saves have none = the regions.json values.

const RUIN: String = "ruin"
const STATS: PackedStringArray = ["population", "prosperity", "defense"]


## Ladder ids in order (hamlet .. capital).
static func ladder_ids(tiers: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for t: Dictionary in tiers.get("ladder", []):
		out.append(str(t["id"]))
	return out


## The tier after one evaluation (pure). Promotion: every stat meets the next tier's threshold (a capital-only tier
## also needs is_capital). Demotion: any stat under its own tier's threshold × demoteMargin, or a capital that is no
## longer one. One step at a time; hamlet never drops (plunder / destruction is separate), ruin and unknown ids stay.
static func next_tier(tier: String, stats: Dictionary, tiers: Dictionary, is_capital: bool) -> String:
	var ladder: Array = tiers.get("ladder", [])
	var i: int = ladder_ids(tiers).find(tier)
	if tier == RUIN or i < 0:
		return tier
	var cur: Dictionary = ladder[i]
	if cur.get("capital", false) == true and not is_capital:
		return str(ladder[i - 1]["id"]) if i > 0 else tier
	if i + 1 < ladder.size():
		var nx: Dictionary = ladder[i + 1]
		if (nx.get("capital", false) != true or is_capital) and _meets(stats, nx, 1.0):
			return str(nx["id"])
	if i > 0 and not _meets(stats, cur, float(tiers.get("demoteMargin", 1.0))):
		return str(ladder[i - 1]["id"])
	return tier


static func _meets(stats: Dictionary, t: Dictionary, k: float) -> bool:
	for s: String in STATS:
		if float(stats.get(s, 0)) < float(t.get(s, 0)) * k:
			return false
	return true


## Stats of a settlement entry {population, prosperity, defense}.
static func stats_of(s: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: String in STATS:
		out[k] = int(s.get(k, 0))
	return out


## Whether a faction of this world names the settlement as its capital.
static func is_capital(space: WorldSpace, sid: String) -> bool:
	for f: Dictionary in space.factions:
		if str(f.get("capital", "")) == sid:
			return true
	return false


## The player's relation with a faction (0 when unknown).
static func relation(space: WorldSpace, fid: String) -> int:
	var f: Dictionary = space.entry(fid)
	return int(f.get("relation", 0)) if space.factions.has(f) else 0


## Problems ([] = valid): ladder order, tiers, ruin rule, factions and their capitals / member lists.
static func validate(space: WorldSpace) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var ids: PackedStringArray = ladder_ids(space.tiers)
	if ids.is_empty():
		out.append("no settlement tier ladder")
	var prev: Dictionary = {}
	for t: Dictionary in space.tiers.get("ladder", []):
		if not prev.is_empty() and not _meets(t, prev, 1.0):
			out.append("tier thresholds decrease: " + str(t["id"]))
		prev = t
	for s: Dictionary in space.settlements:
		var sid: String = str(s["id"])
		var tier: String = str(s.get("tier", ""))
		if tier != RUIN and not ids.has(tier):
			out.append("unknown settlement tier: " + sid)
		if (str(s.get("kind", "village")) == RUIN) != (tier == RUIN):
			out.append("a ruin settlement and only it has tier ruin: " + sid)
		var fid: String = str(s.get("faction", ""))
		if fid != "" and not space.factions.has(space.entry(fid)):
			out.append("settlement of unknown faction: " + sid)
		var ti: int = ids.find(tier)
		if ti >= 0 and (space.tiers["ladder"][ti] as Dictionary).get("capital", false) == true and not is_capital(space, sid):
			out.append("capital tier without being a faction capital: " + sid)
	for f: Dictionary in space.factions:
		var fid: String = str(f["id"])
		var members: Array = f.get("settlements", [])
		if not members.has(str(f.get("capital", ""))):
			out.append("faction capital is not one of its settlements: " + fid)
		for m: Variant in members:
			var se: Dictionary = space.entry(str(m))
			if not space.settlements.has(se) or str(se.get("faction", "")) != fid:
				out.append("faction member is not a settlement of that faction: " + fid + "/" + str(m))
		for s: Dictionary in space.settlements:
			if str(s.get("faction", "")) == fid and not members.has(str(s["id"])):
				out.append("settlement missing from its faction list: " + str(s["id"]))
	return out


## Save form (schema 7, world.polity).
static func save(space: WorldSpace) -> Dictionary:
	var ss: Dictionary = {}
	var rel: Dictionary = {}
	if space != null:
		for s: Dictionary in space.settlements:
			var e: Dictionary = stats_of(s)
			e["tier"] = str(s.get("tier", ""))
			ss[str(s["id"])] = e
		for f: Dictionary in space.factions:
			rel[str(f["id"])] = int(f.get("relation", 0))
	return {"settlements": ss, "relations": rel}


## Put saved tiers / stats / relations onto the world's records; missing entries (older saves) keep the data values.
static func apply(space: WorldSpace, saved: Variant) -> void:
	if space == null or not saved is Dictionary:
		return
	var ss: Variant = (saved as Dictionary).get("settlements")
	if ss is Dictionary:
		for s: Dictionary in space.settlements:
			var e: Variant = (ss as Dictionary).get(str(s["id"]))
			if not e is Dictionary:
				continue
			if (e as Dictionary).has("tier"):
				s["tier"] = str(e["tier"])
			for k: String in STATS:
				if (e as Dictionary).has(k):
					s[k] = int(e[k])
	var rel: Variant = (saved as Dictionary).get("relations")
	if rel is Dictionary:
		for f: Dictionary in space.factions:
			if (rel as Dictionary).has(str(f["id"])):
				f["relation"] = int(rel[str(f["id"])])
