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

## Aşama 30.5+31: ground layers = the default biome's layers (data/biomes.json), names = library material names.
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
	for i: int in w.size():
		if w[i] > w[best]:
			best = i
	return best


## Full audit: {regions: {name: {samples, layers[8], models{}}}, problems: []}.
static func run(gen: WorldGen) -> Dictionary:
	var out: Dictionary = {}
	var gl: GroundLayers = GroundLayers.new(gen)
	for r: String in REGIONS:
		var zeros: Array = []
		zeros.resize(gl.layer_count())
		zeros.fill(0)
		out[r] = {"samples": 0, "layers": zeros, "models": {}}
	var problems: Array[String] = []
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
	var screens: Dictionary = {}
	for spot: String in SCREEN_SPOTS:
		var xz: Vector2 = SCREEN_SPOTS[spot]
		if spot == "village":
			xz = Vector2(float(gen.world_def["village"]["x"]), float(gen.world_def["village"]["z"]))
		screens[spot] = screen_layers(gen, gl, xz.x, xz.y)
	return {"regions": out, "problems": problems, "layers": gl.layer_names, "screens": screens}


## Aşama 30.5+31 (A2: 5-7 layers on one game screen in sensible places): screen-sized windows (36 x 22 m, the game
## camera's ground footprint) around fixed spots; a layer counts when it is dominant on >= 3 % of the samples.
const SCREEN_SPOTS: Dictionary = {"bridge": Vector2(-2, -40), "village": Vector2(17, -17), "wild": Vector2(-55, 40), "water": Vector2(47, -64), "forest": Vector2(-70, -20), "west_camp": Vector2(-21, 16), "east_camp": Vector2(23, 21)}


static func screen_layers(gen: WorldGen, gl: GroundLayers, cx: float, cz: float) -> Dictionary:
	var cnt: PackedInt32Array = PackedInt32Array()
	cnt.resize(gl.layer_count())
	var total: int = 0
	var z: float = cz - 11.0
	while z <= cz + 11.0:
		var x: float = cx - 18.0
		while x <= cx + 18.0:
			cnt[layer_at(gen, gl, x, z)] += 1
			total += 1
			x += 1.0
		z += 1.0
	var names: Array[String] = []
	for i: int in cnt.size():
		if cnt[i] >= total * 0.03:
			names.append("%s %d%%" % [gl.layer_names[i], roundi(100.0 * cnt[i] / total)])
	return {"count": names.size(), "layers": names}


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
	var LAYERS: PackedStringArray = a["layers"]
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
	s += "\nEkran (36 x 22 m, baskın katman >= %3): \n"
	for spot: String in (a.get("screens", {}) as Dictionary):
		var sc: Dictionary = a["screens"][spot]
		s += "- %s: %d katman (%s)\n" % [spot, int(sc["count"]), ", ".join(sc["layers"])]
	s += "\nSorun: %s\n" % ("yok" if (a["problems"] as Array).is_empty() else "; ".join(a["problems"]))
	return s
