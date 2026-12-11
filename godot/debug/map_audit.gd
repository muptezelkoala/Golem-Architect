class_name MapAudit
extends RefCounted
## World look consistency audit (Aşama 23.8, debug output + tests/test_map_audit.gd): which ground layers and which
## models appear in which region of the starting map. Regions: village (inside the village radius), camps (14 u
## around each camp), road (path mask > 0.5), riverbank (wet > 0.3), wild (the rest). Ground: dominant terrain
## layer per 2 u sample with the terrain shader's weights (base / earth / path / veg). Models: render kind of every
## decor instance and gathering node (ArtAssets.kind_for / node_kind). Rules checked: the four layers are the one
## ground set (ground_*), every decor kind maps to a generated model of an allowed family (no procedural
## fallback) or is hidden, and every region uses the same layer set and model families.
## Run: tools/map-audit (headless) -> logs/map-audit.md + the MAP_AUDIT lines.

const REGIONS: PackedStringArray = ["village", "camps", "road", "riverbank", "wild"]


static func region(gen: WorldGen, x: float, z: float) -> String:
	var v: Dictionary = gen.world_def["village"]
	if Vector2(x - float(v["x"]), z - float(v["z"])).length() < float(v["r"]):
		return "village"
	for c: Dictionary in gen.camps:
		if Vector2(x - float(c["x"]), z - float(c["z"])).length() < 14.0:
			return "camps"
	gen.terrain.sample(x, z)
	if gen.terrain.out_path > 0.5:
		return "road"
	if gen.terrain.out_wet > 0.3:
		return "riverbank"
	return "wild"


## Dominant ground layer at a point (terrain.gdshader weights without the per-pixel texture terms).
static func layer_at(gen: WorldGen, x: float, z: float) -> int:
	var t: Dictionary = ArtDirector.theme["terrain"]
	gen.terrain.sample(x, z)
	var nv: float = ValueNoise.noise2(x * 0.06, z * 0.06, 91)
	var nv2: float = ValueNoise.noise2(x * 0.045 + 13.0, z * 0.045 - 7.0, 17)
	var gb: Array = t["grassBand"]
	var eb: Array = t["earthBand"]
	var w: PackedFloat32Array = PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
	w[3] = smoothstep(float(gb[1]), float(gb[2]), nv) * float(gb[0])
	w[1] = clampf(smoothstep(float(eb[1]), float(eb[2]), nv2) * float(eb[0]) + gen.terrain.out_wet, 0.0, 1.0)
	w[2] = smoothstep(0.3, 0.7, gen.terrain.out_path)
	# Later layers cover earlier ones (shader mix order: base -> veg -> earth -> path).
	var cov: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var rest: float = 1.0
	for i: int in [2, 1, 3]:
		cov[i] = w[i] * rest
		rest -= cov[i]
	cov[0] = rest
	var best: int = 0
	for i: int in 4:
		if cov[i] > cov[best]:
			best = i
	return best


## Full audit: {regions: {name: {samples, layers[4], models{}}}, problems: []}.
static func run(gen: WorldGen) -> Dictionary:
	var out: Dictionary = {}
	for r: String in REGIONS:
		out[r] = {"samples": 0, "layers": [0, 0, 0, 0], "models": {}}
	var problems: Array[String] = []
	var t: Dictionary = ArtDirector.theme["terrain"]
	for l: String in t["layers"]:
		if not str(l).begins_with("ground_"):
			problems.append("terrain layer outside the ground set: " + str(l))
	var half: float = gen.half_size
	var z: float = -half
	while z < half:
		var x: float = -half
		while x < half:
			gen.terrain.sample(x, z)
			if true:
				var rg: String = region(gen, x, z)
				out[rg]["samples"] += 1
				var li: int = layer_at(gen, x, z)
				out[rg]["layers"][li] += 1
			x += 2.0
		z += 2.0
	var insts: Array[Layout.Inst] = gen.layout.instances.duplicate()
	insts.append_array(gen.village_looks["ruined"])
	for it: Layout.Inst in insts:
		var kind: String = DecorMeshes.kind_of(it.model)
		var rk: String = ArtAssets.kind_for(kind, it.x, it.z)
		_count(out, gen, it.x, it.z, rk, kind, problems)
	for n: Dictionary in gen.nodes:
		var td: Dictionary = Data.json("nodes")["types"][n["type"]]
		var rk2: String = ArtAssets.node_kind(DecorMeshes.kind_of(str(td["model"])))
		_count(out, gen, float(n["x"]), float(n["z"]), rk2, "node", problems)
	return {"regions": out, "problems": problems}


static func _count(out: Dictionary, gen: WorldGen, x: float, z: float, rk: String, kind: String, problems: Array[String]) -> void:
	var name: String = "(gizli)"
	if rk != ArtAssets.HIDE:
		if not ArtAssets.is_asset(rk):
			name = "PROSEDÜREL:" + rk
			if not problems.has("procedural fallback: " + kind):
				problems.append("procedural fallback: " + kind)
		else:
			name = rk.substr(6).get_slice("|", 0)
			if ArtAssets.family_of(name) == "":
				problems.append("model outside the families: " + name)
	var m: Dictionary = out[region(gen, x, z)]["models"]
	m[name] = int(m.get(name, 0)) + 1


## Markdown table of an audit.
static func markdown(a: Dictionary) -> String:
	var t: Dictionary = ArtDirector.theme["terrain"]
	var s: String = "| bölge | örnek | %s | %s | %s | %s | modeller (adet) |\n|---|---|---|---|---|---|---|\n" % t["layers"]
	for r: String in REGIONS:
		var d: Dictionary = a["regions"][r]
		var n: float = maxf(1.0, float(d["samples"]))
		var ms: Array = []
		var keys: Array = (d["models"] as Dictionary).keys()
		keys.sort()
		for k: String in keys:
			ms.append("%s %d" % [k, int(d["models"][k])])
		s += "| %s | %d | %d%% | %d%% | %d%% | %d%% | %s |\n" % [r, int(d["samples"]), roundi(100.0 * d["layers"][0] / n), roundi(100.0 * d["layers"][1] / n), roundi(100.0 * d["layers"][2] / n), roundi(100.0 * d["layers"][3] / n), ", ".join(ms)]
	s += "\nSorun: %s\n" % ("yok" if (a["problems"] as Array).is_empty() else "; ".join(a["problems"]))
	return s
