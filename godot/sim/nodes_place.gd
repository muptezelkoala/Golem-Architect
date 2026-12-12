class_name NodePlacement
extends RefCounted
## Gathering node placement, port of placeNodes() in src/sim/nodes.ts (seeded, groups + extra, ids n0..).
## ctx: {terrain: Terrain, villages: [{x,z,safeRadius}], camps: [{x,z,spread,clearing?}], campClearing, avoid: [{x,z}]}


static func r2(v: float) -> float:
	return I32.js_round(v * 100.0) / 100.0


static func _hyp(x: float, z: float) -> float:
	return sqrt(x * x + z * z)


static func site_problem(x: float, z: float, p: Dictionary, ctx: Dictionary) -> String:
	var terrain: Terrain = ctx["terrain"]
	var d: float = terrain.road_d(x, z)
	if d < terrain.road_half_w() + float(p["road"]):
		return "road"
	if terrain.near_water(x, z, float(p["water"])):
		return "water"
	# Aşama 27: not on / at the foot of the rock (cliffs).
	if terrain.cliff_f(x, z, 2.0) > 0.05:
		return "cliff"
	for v: Dictionary in ctx["villages"]:
		if _hyp(x - float(v["x"]), z - float(v["z"])) < float(v["safeRadius"]) + float(p["village"]):
			return "village"
	for c: Dictionary in ctx["camps"]:
		if _hyp(x - float(c["x"]), z - float(c["z"])) < float(c["spread"]) + float(c.get("clearing", ctx["campClearing"])) + float(p["camp"]):
			return "camp"
	for a: Dictionary in ctx["avoid"]:
		if _hyp(x - float(a["x"]), z - float(a["z"])) < float(p["placementPad"]):
			return "placement"
	return ""


## Returns [{id, type, x, z, rot}].
static func place(data: Dictionary, ctx: Dictionary, walk_half: float) -> Array[Dictionary]:
	var base: Dictionary = data["placement"]
	var out: Array[Dictionary] = []
	var groups: Array[Dictionary] = [base]
	for g: Dictionary in base.get("extra", []):
		var m: Dictionary = base.duplicate()
		m.merge(g, true)
		groups.append(m)
	for p: Dictionary in groups:
		_group(data, ctx, p, str(p.get("around", "")) == "camps", walk_half, out)
	return out


static func _group(data: Dictionary, ctx: Dictionary, p: Dictionary, around_camps: bool, walk_half: float, out: Array[Dictionary]) -> void:
	var rng: Rng = Rng.new(int(p["seed"]))
	var types_def: Dictionary = data["types"]
	var mix: Dictionary = p["mix"]
	var types: Array[String] = []
	for t: String in mix:
		if types_def.has(t) and float(mix[t]) > 0.0:
			types.append(t)
	var total: float = 0.0
	for t: String in types:
		total += float(mix[t])
	var order: Array[String] = []
	var done: Dictionary = {}
	for i: int in int(p["count"]):
		var best: String = types[0]
		var bs: float = -INF
		for t: String in types:
			var want: float = (float(i + 1) * float(mix[t])) / total - float(done.get(t, 0))
			if want > bs:
				bs = want
				best = t
		done[best] = int(done.get(best, 0)) + 1
		order.append(best)
	var camps: Array = ctx["camps"]
	var min_r: float = p["minR"]
	var max_r: float = p["maxR"]
	for k: int in order.size():
		var type: String = order[k]
		var cx: float = 0.0
		var cz: float = 0.0
		if around_camps and camps.size() > 0:
			var c: Dictionary = camps[k % camps.size()]
			cx = c["x"]
			cz = c["z"]
		for tries: int in 400:
			var a: float = rng.range_f(0.0, PI * 2.0)
			var rr: float = sqrt(rng.range_f(min_r * min_r, max_r * max_r))
			var x: float = r2(cx + cos(a) * rr)
			var z: float = r2(cz + sin(a) * rr)
			var rot: float = r2(rng.range_f(0.0, PI * 2.0))
			if absf(x) > walk_half - 4.0 or absf(z) > walk_half - 4.0:
				continue
			if site_problem(x, z, p, ctx) != "":
				continue
			var close: bool = false
			for n: Dictionary in out:
				if _hyp(float(n["x"]) - x, float(n["z"]) - z) < float(p["spacing"]):
					close = true
					break
			if close:
				continue
			out.append({"id": "n%d" % out.size(), "type": type, "x": x, "z": z, "rot": rot})
			break
