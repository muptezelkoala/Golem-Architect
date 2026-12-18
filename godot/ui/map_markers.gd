class_name MapMarkers
extends RefCounted
## Görev 16 map marker layer (data only, drawn by WinMap with data/port/ui.json mapMarkers styles):
##   settlements (regions.json, kind village / town / city / capital; position + radius from their villages.json
##   record), dungeon entrances (regions.json dungeons[].entrance {x, z}), region borders (regions.json regions with a
##   "border" kind, e.g. kingdom: their rect), quest targets (active quests: objectives naming a village, or giving
##   x / z). Every marker: {kind, id, x, z, r, rect (PackedFloat64Array or empty), label}. Nothing is invented:
##   kinds without data simply produce no markers.
##   Görev 18a: settlements come from their records (sim/settlement_reg.gd): kind ruin (home village), kind village
##   with its state (marker field "state", style by state), and meeting markers (regions.json markers, at their
##   dungeon's entrance; that dungeon gets no plain dungeon marker).
##   Görev 19: settlement markers also carry tier and faction (WinMap draws the tier with the ui.json mapMarkers style
##   of that tier id: same dot set, no new art).

## states: village id -> current state (SettlementReg.village_states; missing: the village's defaultState).
static func collect(space: WorldSpace, villages: Array, world_village: Dictionary, quests: Array, player: SimEntity, states: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var vpos: Dictionary = {}
	for v: Dictionary in villages:
		vpos[str(v["id"])] = v
	if space != null:
		for r: Dictionary in SettlementReg.records(space, vpos, states):
			var v: Dictionary = vpos.get(str(r["village"]), {})
			var rad: float = 0.0
			if not v.is_empty():
				var own: bool = world_village.has("r") and float(world_village.get("x", INF)) == float(v["x"]) and float(world_village.get("z", INF)) == float(v["z"])
				rad = float(world_village["r"]) if own else float(v.get("safeRadius", 12.0))
			elif not space.entry(str(r["id"])).has("x"):
				continue  # a slot without a village record or a position of its own
			else:
				rad = float(space.entry(str(r["id"])).get("r", 0.0))
			out.append({"kind": str(r["kind"]), "id": str(r["id"]), "x": float(r["x"]), "z": float(r["z"]), "r": rad,
				"rect": PackedFloat64Array(), "label": str(r["label"]), "state": str(r["state"]), "tier": str(r["tier"]), "faction": str(r["faction"])})
		var met: Dictionary = {}
		for mk: Dictionary in space.markers:
			var dg: Dictionary = space.entry(str(mk.get("dungeon", "")))
			var at: Dictionary = dg.get("entrance", {})
			if at.has("x") and at.has("z"):
				met[str(dg["id"])] = true
				if mk.get("revealed", true) == false:
					continue  # Görev 18b: not revealed yet: no marker, and no plain dungeon marker either
				out.append({"kind": str(mk["kind"]), "id": str(mk["id"]), "x": float(at["x"]), "z": float(at["z"]), "r": 0.0, "rect": PackedFloat64Array(),
					"label": str(mk.get("labelKey", dg.get("labelKey", ""))), "state": ""})
		for d: Dictionary in space.dungeons:
			var e: Dictionary = d.get("entrance", {})
			if e.has("x") and e.has("z") and not met.has(str(d["id"])):
				out.append({"kind": "dungeon", "id": str(d["id"]), "x": float(e["x"]), "z": float(e["z"]), "r": 0.0, "rect": PackedFloat64Array(), "label": str(d.get("labelKey", d.get("name", ""))), "state": ""})
		for g: Dictionary in space.regions:
			if str(g.get("border", "")) == "":
				continue
			var rc: PackedFloat64Array = g.get("rect", PackedFloat64Array())
			if rc.size() == 4:
				out.append({"kind": "border", "id": str(g["id"]), "x": (rc[0] + rc[2]) * 0.5, "z": (rc[1] + rc[3]) * 0.5, "r": 0.0, "rect": rc, "label": str(g.get("name", "")), "state": ""})
	if player != null and not player.quests.is_empty():
		var log: Dictionary = player.quests.get("q", {})
		for q: Dictionary in quests:
			var st: Dictionary = log.get(str(q["id"]), {})
			if str(st.get("s", "")) != "active":
				continue
			for o: Dictionary in q.get("objectives", []):
				var at: Dictionary = {}
				if o.has("x") and o.has("z"):
					at = {"x": float(o["x"]), "z": float(o["z"])}
				elif vpos.has(str(o.get("village", ""))):
					var v2: Dictionary = vpos[str(o["village"])]
					at = {"x": float(v2["x"]), "z": float(v2["z"])}
				if not at.is_empty():
					out.append({"kind": "quest", "id": str(q["id"]), "x": at["x"], "z": at["z"], "r": 0.0, "rect": PackedFloat64Array(), "label": "", "state": ""})
					break
	return out
