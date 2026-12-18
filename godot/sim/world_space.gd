class_name WorldSpace
extends RefCounted
## Görev 12: the world's coordinate space and persistent ids, read from world.json (size, streaming grid) and
## regions.json (regions, settlements, dungeons). Pure data (no Node, no Vector): sim, render and save share it.
## Streaming cells: the world is cut into square region cells of region_size m (a whole number of chunk_size
## chunks); a cell is addressed by an int key (cell_key) that is stable across runs and platforms. Named regions
## are rectangles with persistent ids, independent of the streaming grid.

## Cell coordinates fit in 16 bits each (±32768 cells: far beyond any planned map).
const KEY_BIAS: int = 32768

var id: String = ""
var half_size: float = 0.0
var walk_half: float = 0.0
var chunk_size: float = 16.0
var region_size: float = 128.0
## Region cells kept resident around the player (Chebyshev radius) and the extra ring before one unloads.
var resident_radius: int = 1
var unload_slack: int = 1
## [{id, world, parent, rect: PackedFloat64Array(x0, z0, x1, z1)}] of this world, in file order.
var regions: Array[Dictionary] = []
var settlements: Array[Dictionary] = []
var dungeons: Array[Dictionary] = []
## Görev 18a: map markers that are not settlements (kind meeting: at a dungeon's entrance).
var markers: Array[Dictionary] = []
## Görev 19: societies / kingdoms of this world {id, nameKey, capital, settlements, relation} (regions.json factions;
## relation = the player's standing, int, default 0, saved in world.polity) and the settlement tier rules
## (regions.json settlementTiers: ladder of {id, population, prosperity, defense, capital?}, demoteMargin).
var factions: Array[Dictionary] = []
var tiers: Dictionary = {}
var _ids: Dictionary = {}


static func from_data(world_def: Dictionary, regions_def: Dictionary) -> WorldSpace:
	var s: WorldSpace = WorldSpace.new()
	s.id = str(world_def.get("id", "meadow"))
	s.half_size = float(world_def["halfSize"])
	s.walk_half = float(world_def.get("walkHalf", s.half_size))
	s.chunk_size = float(world_def.get("chunkSize", 16))
	s.region_size = float(world_def.get("regionSize", 128))
	s.resident_radius = int(world_def.get("regionResident", 1))
	s.unload_slack = int(world_def.get("regionUnloadSlack", 1))
	for r: Dictionary in regions_def.get("regions", []):
		if str(r.get("world", s.id)) != s.id:
			continue
		var rc: Array = r["rect"]
		s.regions.append({"id": str(r["id"]), "world": s.id, "parent": str(r.get("parent", "")),
			"rect": PackedFloat64Array([float(rc[0]), float(rc[1]), float(rc[2]), float(rc[3])]),
			"border": str(r.get("border", "")), "name": str(r.get("name", ""))})
	# Görev 17: entries tagged with another world are not this world's (untagged: every world, e.g. Orin's village)
	for t: Dictionary in regions_def.get("settlements", []):
		if str(t.get("world", s.id)) == s.id:
			s.settlements.append(t.duplicate())
	for d: Dictionary in regions_def.get("dungeons", []):
		if str(d.get("world", s.id)) == s.id:
			s.dungeons.append(d.duplicate())
	for m: Dictionary in regions_def.get("markers", []):
		if str(m.get("world", s.id)) == s.id:
			s.markers.append(m.duplicate())
	for f: Dictionary in regions_def.get("factions", []):
		if str(f.get("world", s.id)) == s.id:
			var fe: Dictionary = f.duplicate(true)
			fe["relation"] = int(fe.get("relation", 0))
			s.factions.append(fe)
	s.tiers = (regions_def.get("settlementTiers", {}) as Dictionary).duplicate(true)
	for list: Array[Dictionary] in [s.regions, s.settlements, s.dungeons, s.markers, s.factions]:
		for e: Dictionary in list:
			s._ids[str(e["id"])] = e
	return s


## Problems with the definition ([] = valid): grid sizes, duplicate / dangling ids, regions outside the world.
func validate() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if half_size <= 0.0 or walk_half <= 0.0 or walk_half > half_size:
		out.append("bad world size")
	if chunk_size <= 0.0 or region_size < chunk_size or fmod(region_size, chunk_size) != 0.0:
		out.append("regionSize must be a multiple of chunkSize")
	if half_size / region_size >= float(KEY_BIAS):
		out.append("world too large for cell keys")
	var seen: Dictionary = {}
	for list: Array[Dictionary] in [regions, settlements, dungeons, markers, factions]:
		for e: Dictionary in list:
			var eid: String = str(e.get("id", ""))
			if eid == "" or seen.has(eid):
				out.append("duplicate or empty id: " + eid)
			seen[eid] = true
	for r: Dictionary in regions:
		var rc: PackedFloat64Array = r["rect"]
		if rc[0] >= rc[2] or rc[1] >= rc[3] or rc[0] < -half_size or rc[1] < -half_size or rc[2] > half_size or rc[3] > half_size:
			out.append("region rect outside world: " + str(r["id"]))
		var par: String = str(r["parent"])
		if par != "" and not (_ids.has(par) and regions.has(_ids[par])):
			out.append("unknown parent region: " + par)
	for t: Dictionary in settlements:
		if not _ids.has(str(t.get("region", ""))):
			out.append("settlement in unknown region: " + str(t["id"]))
	for m: Dictionary in markers:
		var dg: Dictionary = _ids.get(str(m.get("dungeon", "")), {})
		if dg.is_empty() or not dungeons.has(dg):
			out.append("marker on unknown dungeon: " + str(m["id"]))
	return out


func has_id(p_id: String) -> bool:
	return _ids.has(p_id)


## Region, settlement or dungeon by persistent id ({} when unknown).
func entry(p_id: String) -> Dictionary:
	return _ids.get(p_id, {})


func in_world(x: float, z: float) -> bool:
	return absf(x) <= half_size and absf(z) <= half_size


## Innermost named region containing the point (the last match in file order: children follow parents), "" if none.
func region_at(x: float, z: float) -> String:
	var best: String = ""
	for r: Dictionary in regions:
		var rc: PackedFloat64Array = r["rect"]
		if x >= rc[0] and x < rc[2] and z >= rc[1] and z < rc[3]:
			best = str(r["id"])
	return best


static func cell_key(cx: int, cz: int) -> int:
	return ((cx + KEY_BIAS) << 16) | (cz + KEY_BIAS)


static func key_x(k: int) -> int:
	return (k >> 16) - KEY_BIAS


static func key_z(k: int) -> int:
	return (k & 0xFFFF) - KEY_BIAS


func region_cell(v: float) -> int:
	return floori(v / region_size)


func chunk_cell(v: float) -> int:
	return floori(v / chunk_size)


func region_key_at(x: float, z: float) -> int:
	return cell_key(region_cell(x), region_cell(z))


## Region-cell range that touches the world (inclusive): [c0, c1] on both axes (square world).
func cell_min() -> int:
	return region_cell(-half_size)


func cell_max() -> int:
	return region_cell(half_size - 0.001)


## World-space rect of a region cell: PackedFloat64Array(x0, z0, x1, z1), clipped to the world.
func cell_rect(k: int) -> PackedFloat64Array:
	var x0: float = float(key_x(k)) * region_size
	var z0: float = float(key_z(k)) * region_size
	return PackedFloat64Array([maxf(x0, -half_size), maxf(z0, -half_size), minf(x0 + region_size, half_size), minf(z0 + region_size, half_size)])


## Region-cell keys within Chebyshev `radius` cells of the point's cell, inside the world, sorted.
func cells_around(x: float, z: float, radius: int) -> PackedInt64Array:
	var out: PackedInt64Array = PackedInt64Array()
	var c0: int = cell_min()
	var c1: int = cell_max()
	var cx: int = clampi(region_cell(x), c0, c1)
	var cz: int = clampi(region_cell(z), c0, c1)
	for i: int in range(maxi(cx - radius, c0), mini(cx + radius, c1) + 1):
		for j: int in range(maxi(cz - radius, c0), mini(cz + radius, c1) + 1):
			out.append(cell_key(i, j))
	out.sort()
	return out


## Number of region cells in the whole world (for budget checks; the world is never loaded whole).
func cell_count() -> int:
	var n: int = cell_max() - cell_min() + 1
	return n * n
