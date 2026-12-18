class_name MapMarkers
extends RefCounted
## Görev 16 map marker layer (data only, drawn by WinMap with data/port/ui.json mapMarkers styles):
##   settlements (regions.json, kind village / town / city / capital; position + radius from their villages.json
##   record), dungeon entrances (regions.json dungeons[].entrance {x, z}), region borders (regions.json regions with a
##   "border" kind, e.g. kingdom: their rect), quest targets (active quests: objectives naming a village, or giving
##   x / z). Every marker: {kind, id, x, z, r, rect (PackedFloat64Array or empty), label}. Nothing is invented:
##   kinds without data simply produce no markers.

static func collect(space: WorldSpace, villages: Array, world_village: Dictionary, quests: Array, player: SimEntity) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var vpos: Dictionary = {}
	for v: Dictionary in villages:
		vpos[str(v["id"])] = v
	if space != null:
		for s: Dictionary in space.settlements:
			var v: Dictionary = vpos.get(str(s.get("village", "")), {})
			if v.is_empty():
				# Görev 17: a settlement slot without a village record (frontier's ruined home): its own position
				if s.has("x") and s.has("z"):
					out.append({"kind": str(s.get("kind", "village")), "id": str(s["id"]), "x": float(s["x"]), "z": float(s["z"]), "r": float(s.get("r", 0.0)),
						"rect": PackedFloat64Array(), "label": str(s.get("labelKey", s.get("name", "")))})
				continue
			var own: bool = world_village.has("r") and float(world_village.get("x", INF)) == float(v["x"]) and float(world_village.get("z", INF)) == float(v["z"])
			var r: float = float(world_village["r"]) if own else float(v.get("safeRadius", 12.0))
			out.append({"kind": str(s.get("kind", "village")), "id": str(s["id"]), "x": float(v["x"]), "z": float(v["z"]), "r": r,
				"rect": PackedFloat64Array(), "label": str(s.get("name", ""))})
		for d: Dictionary in space.dungeons:
			var e: Dictionary = d.get("entrance", {})
			if e.has("x") and e.has("z"):
				out.append({"kind": "dungeon", "id": str(d["id"]), "x": float(e["x"]), "z": float(e["z"]), "r": 0.0, "rect": PackedFloat64Array(), "label": str(d.get("labelKey", d.get("name", "")))})
		for g: Dictionary in space.regions:
			if str(g.get("border", "")) == "":
				continue
			var rc: PackedFloat64Array = g.get("rect", PackedFloat64Array())
			if rc.size() == 4:
				out.append({"kind": "border", "id": str(g["id"]), "x": (rc[0] + rc[2]) * 0.5, "z": (rc[1] + rc[3]) * 0.5, "r": 0.0, "rect": rc, "label": str(g.get("name", ""))})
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
					out.append({"kind": "quest", "id": str(q["id"]), "x": at["x"], "z": at["z"], "r": 0.0, "rect": PackedFloat64Array(), "label": ""})
					break
	return out
