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

const LAYERS: Array[String] = ["toprak", "çamur", "yeşil çimen", "yaprak", "çakıl", "döşeme", "kayalık", "kuru ot", "seyrek çimen"]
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


## Dominant ground layer at a point (GroundLayers vertex weights, normal from the height field).
static func layer_at(gen: WorldGen, gl: GroundLayers, x: float, z: float) -> int:
	var t: Terrain = gen.terrain
	var conc: float = GroundLayers.concavity(t, x, z)
	t.sample(x + 0.5, z)
	var hx: float = t.out_h
	t.sample(x, z + 0.5)
	var hz: float = t.out_h
	t.sample(x, z)
	var n: Vector3 = Vector3(t.out_h - hx, 0.5, t.out_h - hz).normalized()
	var cliff: float = t.cliff_f(x, z) if not t.cliffs.is_empty() else 0.0
	var w: PackedFloat32Array = gl.weights(Vector3(x, t.out_h, z), n, t.out_path, t.out_wet, t.out_road_d, cliff, conc)
	var best: int = 0
	for i: int in 9:
		if w[i] > w[best]:
			best = i
	return best


## Full audit: {regions: {name: {samples, layers[8], models{}}}, problems: []}.
static func run(gen: WorldGen) -> Dictionary:
	var out: Dictionary = {}
	for r: String in REGIONS:
		out[r] = {"samples": 0, "layers": [0, 0, 0, 0, 0, 0, 0, 0, 0], "models": {}}
	var problems: Array[String] = []
	var gl: GroundLayers = GroundLayers.new(gen)
	var half: float = gen.half_size
	var z: float = -half
	while z < half:
		var x: float = -half
		while x < half:
			gen.terrain.sample(x, z)
			if true:
				var rg: String = region(gen, x, z)
				out[rg]["samples"] += 1
				var li: int = layer_at(gen, gl, x, z)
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
	var s: String = "| bölge | örnek | " + " | ".join(LAYERS) + " | modeller (adet) |\n|---|---|" + "---|".repeat(LAYERS.size() + 1) + "\n"
	for r: String in REGIONS:
		var d: Dictionary = a["regions"][r]
		var n: float = maxf(1.0, float(d["samples"]))
		var ms: Array = []
		var keys: Array = (d["models"] as Dictionary).keys()
		keys.sort()
		for k: String in keys:
			ms.append("%s %d" % [k, int(d["models"][k])])
		var row: String = "| %s | %d |" % [r, int(d["samples"])]
		for i: int in LAYERS.size():
			row += " %d%% |" % roundi(100.0 * d["layers"][i] / n)
		s += row + " %s |\n" % ", ".join(ms)
	s += "\nSorun: %s\n" % ("yok" if (a["problems"] as Array).is_empty() else "; ".join(a["problems"]))
	return s
