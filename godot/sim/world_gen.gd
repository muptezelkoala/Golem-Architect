class_name WorldGen
extends RefCounted
## The starting map built from data (port of tools/world/bake.ts for "meadow" + the sim's static setup):
## terrain, nodes, decor layout, village looks, colliders, camp slot homes, NPC / well / spawn points.
## Deterministic: same data + seed -> same world (checked against docs/golden/world.json).

const LAYOUT_SEED: int = 1337

var data: Dictionary = {}
var world_def: Dictionary = {}
var terrain: Terrain
var layout: Layout
## village.json looks: {clean: Array[Inst], ruined: Array[Inst], glows}
var village_looks: Dictionary = {}
var village_def: Dictionary = {}
var nodes: Array[Dictionary] = []
var colliders: Colliders
## Aşama 27 world props (data/props.json): instances, light sources, colliders.
var props: PropsPlace
var ruined_colliders: Colliders
var clean_colliders: Colliders
var grid: StaticGrid
var walk_half: float = 0.0
var half_size: float = 0.0
## [{id, x, z, slots: [{enemy, x, z}], def}]
var camps: Array[Dictionary] = []
## [{id, x, z}] absolute
var npcs: Array[Dictionary] = []
var well: Dictionary = {}
var spawn: Dictionary = {}
var seed: int = LAYOUT_SEED
## Görev 12: coordinate space, streaming grid and persistent region / settlement ids (world.json + regions.json).
var space: WorldSpace
## Görev 14: regional content (world.json regionGen.mode "procedural": decor, nodes and their colliders per region
## cell, streamed by SimWorld / WorldView); null = whole-world layout (the 300 m map). base_colliders: the
## whole-world colliders (village, props, gates, bridges) every grid starts from.
var regions: RegionGen
var base_colliders: Colliders
## Görev 14 debug (Sim autoload, --region-gen): treat the world as regionGen procedural.
static var force_procedural: bool = false


## json_of: Callable(name: String) -> Dictionary (Data.json in game, DataStore.load_json in tests).
func build(json_of: Callable, p_seed: int = LAYOUT_SEED) -> WorldGen:
	seed = p_seed
	world_def = json_of.call("world")
	half_size = world_def["halfSize"]
	walk_half = float(world_def.get("walkHalf", half_size))
	space = WorldSpace.from_data(world_def, json_of.call("regions"))
	for err: String in space.validate():
		push_error("world space: " + err)
	terrain = Terrain.new(world_def["terrain"])
	var themes: Dictionary = json_of.call("themes")
	var theme: Dictionary = themes[world_def["theme"]]
	var camps_json: Dictionary = (json_of.call("camps") as Dictionary).duplicate()
	# Görev 17: a world may list its own camps (frontier: the meadow's + its slots); camps.json keeps the defaults
	if world_def.has("camps"):
		camps_json["camps"] = _resolve_types(world_def["camps"], camps_json.get("types", {}))
	var villages_json: Dictionary = json_of.call("villages")
	var nodes_json: Dictionary = json_of.call("nodes")
	var avoid: Array = []
	for q: Dictionary in theme.get("placements", []):
		avoid.append({"x": q["x"], "z": q["z"]})
	var ctx: Dictionary = {
		"terrain": terrain,
		"villages": villages_json["villages"],
		"camps": camps_json["camps"],
		"campClearing": camps_json["defaults"]["clearing"],
		"avoid": avoid,
	}
	var procedural: bool = force_procedural or str((world_def.get("regionGen", {}) as Dictionary).get("mode", "")) == "procedural"
	# Görev 17: layoutHalf = an authored area (frontier: the meadow) laid out like its own world of that half size
	# (decor zones, nodes) while the rest of the world is regional
	var layout_half: float = float(world_def.get("layoutHalf", half_size))
	if procedural and not world_def.has("layoutHalf"):
		# world-anchored features (ponds, rivers, hand placements, gates) stay global; zone scatter and nodes are regional
		theme = theme.duplicate()
		theme["decor"] = []
	else:
		nodes = NodePlacement.place(nodes_json, ctx, walk_half)
	# Decor-free circles: camps (spread + clearing) then nodes (bakeClearings).
	var clearings: Array = []
	var cdef: float = camps_json["defaults"]["clearing"]
	for c: Dictionary in camps_json["camps"]:
		clearings.append({"x": c["x"], "z": c["z"], "r": float(c["spread"]) + float(c.get("clearing", cdef))})
	for n: Dictionary in nodes:
		clearings.append({"x": n["x"], "z": n["z"], "r": float(nodes_json["clearing"])})
	var wv: Dictionary = world_def["village"]
	var village: Dictionary = {"x": wv["x"], "z": wv["z"], "r": wv["r"], "layout": json_of.call("village")}
	layout = Layout.new()
	layout.generate(theme, terrain, layout_half, seed, clearings, village)
	var defs: Dictionary = json_of.call("colliders")["models"]
	var extra: PackedFloat64Array = layout.extra_boxes.duplicate()
	extra.append_array(Colliders.bridge_rail_boxes(terrain.bridges))
	colliders = Colliders.bake(layout.instances, defs, extra, walk_half)
	village_looks = Layout.village_instances(village, terrain, seed)
	var ruined: Array[Layout.Inst] = village_looks["ruined"]
	var clean: Array[Layout.Inst] = village_looks["clean"]
	ruined_colliders = Colliders.bake(ruined, defs, PackedFloat64Array(), walk_half)
	clean_colliders = Colliders.bake(clean, defs, PackedFloat64Array(), walk_half)
	# New game (village invaded): base + ruined village colliders (Game.ts before spawnCamps).
	var all: Colliders = Colliders.new()
	all.append(colliders)
	all.append(ruined_colliders)
	# Aşama 27 props (camp gear, torches, banners, ruins): placed clear of the colliders above, then added to them.
	props = PropsPlace.new().place(json_of.call("props"), terrain, StaticGrid.new(all), camps_json["camps"], wv, walk_half)
	all.append(props.colliders)
	base_colliders = all
	grid = StaticGrid.new(all)
	if procedural:
		regions = RegionGen.create(seed, space, terrain, themes[world_def["theme"]], nodes_json, defs, walk_half, clearings)
		regions.set_statics(all)
		regions.excludes = (world_def.get("regionGen", {}) as Dictionary).get("exclude", [])  # Görev 15: settlement / props / gate colliders stream by region too
	_camp_homes(camps_json, json_of.call("enemies"))
	village_def = villages_json["villages"][0]
	var vx: float = village_def["x"]
	var vz: float = village_def["z"]
	var npcs_json: Dictionary = json_of.call("npcs")
	for n: Dictionary in npcs_json["npcs"]:
		var v: Dictionary = village_def
		for q: Dictionary in villages_json["villages"]:
			if q["id"] == n["village"]:
				v = q
		npcs.append({"id": n["id"], "x": float(v["x"]) + float(n["x"]), "z": float(v["z"]) + float(n["z"])})
	var w: Dictionary = village_def["well"]
	well = {"x": vx + float(w["x"]), "z": vz + float(w["z"]), "radius": float(w["radius"])}
	var os: Dictionary = village_def["outsideSpawn"]
	spawn = {"x": vx + float(os["x"]), "z": vz + float(os["z"])}
	return self


## World.nearestDry: nearest dry, collider-free spot (spiral search), float64 [x, z].
func nearest_dry64(x: float, z: float, r: float) -> PackedFloat64Array:
	if _dry(x, z, r):
		return PackedFloat64Array([x, z])
	for ring: int in range(1, 21):
		for k: int in 16:
			var a: float = (float(k) / 16.0) * PI * 2.0
			var px: float = x + cos(a) * float(ring)
			var pz: float = z + sin(a) * float(ring)
			if absf(px) < walk_half - r and absf(pz) < walk_half - r and _dry(px, pz, r):
				return PackedFloat64Array([px, pz])
	return PackedFloat64Array([x, z])


func _dry(x: float, z: float, r: float) -> bool:
	return not terrain.is_solid(x, z) and not grid.hits(x, z, r)


## Görev 18b: a world camp with "type" takes its members (and other fields) from camps.json types; its own fields win.
static func _resolve_types(defs: Array, types: Dictionary) -> Array:
	var out: Array = []
	for d: Dictionary in defs:
		var r: Dictionary = d.duplicate(true)
		var t: String = str(r.get("type", ""))
		if t != "":
			if not types.has(t):
				push_error("unknown camp type: " + t)
			var base: Dictionary = (types.get(t, {}) as Dictionary).duplicate(true)
			base.merge(r, true)
			r = base
		out.append(r)
	return out


func _camp_homes(camps_json: Dictionary, enemies: Dictionary) -> void:
	camps.clear()
	for def: Dictionary in camps_json["camps"]:
		var total: int = 0
		for m: Dictionary in def["members"]:
			total += int(m["count"])
		var slots: Array[Dictionary] = []
		var spread: float = def["spread"]
		for m: Dictionary in def["members"]:
			var enemy: String = m["enemy"]
			var r: float = float((enemies.get(enemy, {}) as Dictionary).get("radius", 0.5))
			for i: int in int(m["count"]):
				var a: float = (float(slots.size()) / float(maxi(1, total))) * PI * 2.0
				var pts: Array = def.get("points", [])
				var hx: float = float(def["x"]) + cos(a) * spread
				var hz: float = float(def["z"]) + sin(a) * spread
				if slots.size() < pts.size():
					hx = pts[slots.size()][0]
					hz = pts[slots.size()][1]
				var home: PackedFloat64Array = nearest_dry64(hx, hz, r)
				slots.append({"enemy": enemy, "x": SimMath.quantize(home[0]), "z": SimMath.quantize(home[1])})
		camps.append({"id": def["id"], "x": float(def["x"]), "z": float(def["z"]), "slots": slots, "def": def})
