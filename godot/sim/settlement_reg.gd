class_name SettlementReg
extends RefCounted
## Görev 18a settlement records (regions.json settlements, per world through WorldSpace). Every settlement is its
## own record {id, world, region, kind, state, npcs, village, x, z, label, tier, faction} (Görev 19 tier / faction:
## sim/polity.gd):
##   kind village: its villages.json record runs the VillageSys state machine (invaded -> cleared -> repairing ->
##     repaired); state is that machine's state, npcs the npcs.json people of that village (listed in the record).
##   kind ruin: a fixed state (the home village: destroyed), no NPCs, no village record, so no events.
## Two settlements never share a village record (CAMPAIGN §2). A meeting point is not a settlement: it is a
## WorldSpace marker on a dungeon id (regions.json markers). Pure data, no engine randomness: the save form is keyed
## by settlement id (schema 6, world.settlements); older saves (world.villages keyed by village id, or the single
## villageState flag of schema 1 / 2) are moved onto the record of that village (Orin's village = "start").

const KINDS: PackedStringArray = ["village", "ruin"]
const MARKER_KINDS: PackedStringArray = ["meeting"]


## Village id -> state of the running villages (VillageSys).
static func village_states(w: SimWorld) -> Dictionary:
	var out: Dictionary = {}
	for v: SimWorld.VillageSim in w.villages:
		out[v.id] = v.state
	return out


## The settlement records of a world. `states`: village id -> current state (missing: the village's defaultState).
static func records(space: WorldSpace, villages_by_id: Dictionary, states: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if space == null:
		return out
	for s: Dictionary in space.settlements:
		var vid: String = str(s.get("village", ""))
		var def: Dictionary = villages_by_id.get(vid, {})
		var r: Dictionary = {"id": str(s["id"]), "world": space.id, "region": str(s.get("region", "")), "kind": str(s.get("kind", "village")),
			"village": vid, "npcs": PackedStringArray(s.get("npcs", [])), "label": str(s.get("labelKey", s.get("name", ""))),
			"tier": str(s.get("tier", "")), "faction": str(s.get("faction", ""))}
		if not def.is_empty():
			r["state"] = str(states.get(vid, def.get("defaultState", "invaded")))
			r["x"] = float(def["x"])
			r["z"] = float(def["z"])
		else:
			r["state"] = str(s.get("state", ""))
			r["x"] = float(s.get("x", 0.0))
			r["z"] = float(s.get("z", 0.0))
		out.append(r)
	return out


## Settlement id of a village id ("" when no settlement of this world names it).
static func of_village(space: WorldSpace, vid: String) -> String:
	if space != null:
		for s: Dictionary in space.settlements:
			if str(s.get("village", "")) == vid:
				return str(s["id"])
	return ""


## Problems with the records ([] = valid): kinds, ruin rules, shared village records, NPC lists vs npcs.json.
static func validate(space: WorldSpace, villages_by_id: Dictionary, npcs: Array) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var used: Dictionary = {}
	for s: Dictionary in space.settlements:
		var sid: String = str(s["id"])
		var kind: String = str(s.get("kind", "village"))
		var vid: String = str(s.get("village", ""))
		if not KINDS.has(kind):
			out.append("unknown settlement kind: " + sid)
		if kind == "ruin":
			if vid != "" or not (s.get("npcs", []) as Array).is_empty() or str(s.get("state", "")) != "destroyed":
				out.append("a ruin has no village, no NPCs and state destroyed: " + sid)
			continue
		if not villages_by_id.has(vid):
			out.append("village settlement without a villages.json record: " + sid)
			continue
		if used.has(vid):
			out.append("two settlements share village " + vid)
		used[vid] = true
		var want: PackedStringArray = PackedStringArray()
		for n: Dictionary in npcs:
			if str(n.get("village", "")) == vid:
				want.append(str(n["id"]))
		var have: PackedStringArray = PackedStringArray(s.get("npcs", []))
		have.sort()
		want.sort()
		if have != want:
			out.append("NPC list differs from npcs.json: " + sid)
	for m: Dictionary in space.markers:
		if not MARKER_KINDS.has(str(m.get("kind", ""))):
			out.append("unknown marker kind: " + str(m["id"]))
	return out


## Save form (schema 6): settlement id -> {state, sec?, dead?}. Villages no settlement names keep their village id.
static func save(w: SimWorld) -> Dictionary:
	var vs: Dictionary = VillageSys.save_villages(w)
	var out: Dictionary = {}
	var done: Dictionary = {}
	if w.space != null:
		for s: Dictionary in w.space.settlements:
			var vid: String = str(s.get("village", ""))
			if vs.has(vid):
				out[str(s["id"])] = vs[vid]
				done[vid] = true
			else:
				out[str(s["id"])] = {"state": str(s.get("state", ""))}
	for vid: String in vs:
		if not done.has(vid) and not out.has(vid):
			out[vid] = vs[vid]
	return out


## Görev 18b: marker flags in the save (world.markers, no schema change: older saves have none = defaults). revealed
## (regions.json markers, default true): the map shows the marker only while it is true (Görev 35 reveals by letter).
static func save_markers(space: WorldSpace) -> Dictionary:
	var out: Dictionary = {}
	if space != null:
		for m: Dictionary in space.markers:
			out[str(m["id"])] = {"revealed": m.get("revealed", true) != false}
	return out


static func apply_markers(space: WorldSpace, saved: Variant) -> void:
	if space == null or not saved is Dictionary:
		return
	for m: Dictionary in space.markers:
		var e: Variant = (saved as Dictionary).get(str(m["id"]))
		if e is Dictionary and (e as Dictionary).has("revealed"):
			m["revealed"] = (e as Dictionary)["revealed"] != false


## A save's settlement states (schema 6), or an older save's village states moved onto their records:
## world.villages {village id: ...} (schema 3-5) -> the settlement naming that village. {} when the save has neither
## (schema 1 / 2 single flag: see legacy_state).
static func migrate(world_save: Dictionary, space: WorldSpace) -> Dictionary:
	if world_save.get("settlements") is Dictionary:
		return world_save["settlements"]
	var out: Dictionary = {}
	if world_save.get("villages") is Dictionary:
		var old: Dictionary = world_save["villages"]
		for vid: String in old:
			var sid: String = of_village(space, vid)
			out[sid if sid != "" else vid] = old[vid]
	return out


## Put saved settlement states onto the built world (village kinds through VillageSys; ruins are data).
static func apply(w: SimWorld, saved: Dictionary) -> void:
	var vdict: Dictionary = {}
	for key: String in saved:
		var vid: String = key
		if w.space != null:
			var e: Dictionary = w.space.entry(key)
			if w.space.settlements.has(e):
				vid = str(e.get("village", ""))
		if vid != "":
			vdict[vid] = saved[key]
	VillageSys.apply_saved(w, vdict)
