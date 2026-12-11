class_name Layout
extends RefCounted
## World layout generation, port of src/world/layout.ts (generateLayout + villageInstances), same rng draw order.
## Pure: no Node / rendering. The renderer turns the instances into MultiMeshes, the sim uses the colliders.

const VILLAGE_STATES: PackedStringArray = ["clean", "ruined"]
const OLD_ZONES: Dictionary = {"any": [5.0, 37.0], "mid": [7.0, 26.0], "outer": [16.0, 36.0], "edge": [33.0, 39.0], "outside": [41.0, 58.0]}


## One placed object (everything random is decided here).
class Inst:
	extends RefCounted
	var model: String = ""
	var x: float = 0.0
	var z: float = 0.0
	var y: float = 0.0
	var rot_y: float = 0.0
	var tilt_x: float = 0.0
	var tilt_z: float = 0.0
	var scale: float = 1.0
	var bright: float = 1.0
	var warm: float = 0.0
	var shadow: float = 0.0
	var rank: float = 0.0
	## Village items only: index in village.json items (-1 = none).
	var item: int = -1


## Glow point (lamps, glowing flowers).
class Glow:
	extends RefCounted
	var x: float = 0.0
	var y: float = 0.0
	var z: float = 0.0
	var color: String = ""
	var size: float = 0.0
	var item: int = -1


## Output of generate().
var instances: Array[Inst] = []
var glows: Array[Glow] = []
## Invisible gate walls: x, z, hw, hd, c, s per box.
var extra_boxes: PackedFloat64Array = PackedFloat64Array()

var _rng: Rng
var _terrain: Terrain


static func zones_for(h: float) -> Dictionary:
	return {"any": [4.0, h - 3.0], "mid": [10.0, h * 0.7], "outer": [16.0, h - 4.0], "edge": [h - 12.0, h - 1.0], "outside": [h + 1.0, h + 18.0]}


static func ring_area(r: Array) -> float:
	var r0: float = r[0]
	var r1: float = r[1]
	return (2.0 * r1) * (2.0 * r1) - (2.0 * r0) * (2.0 * r0)


## Even thinning (themes.json decorKeep): keep item i when floor((i+1)·keep) > floor(i·keep). Consumes no rng.
static func keep_index(i: int, keep: float) -> bool:
	return floor(float(i + 1) * keep + 1e-9) > floor(float(i) * keep + 1e-9)


static func is_tree_id(id: String) -> bool:
	return id.contains("_tree_")


static func _road_margin(id: String) -> float:
	if id.contains("tree"):
		return 2.2
	for k: String in ["stone", "log", "stump", "bush", "mushroom"]:
		if id.contains(k):
			return 1.2
	return 0.35


static func _hyp(x: float, z: float) -> float:
	return sqrt(x * x + z * z)


## add(): t keys x, z, rot, scale and optionally y, tiltX, tiltZ (missing keys draw from the rng, in TS order).
func _add(model: String, t: Dictionary, shadow: float = 0.0, rank: float = -1.0) -> void:
	var it: Inst = Inst.new()
	it.model = model
	it.x = t["x"]
	it.z = t["z"]
	it.y = t["y"] if t.has("y") else _terrain.height_at(it.x, it.z)
	it.rot_y = t["rot"]
	it.tilt_x = t["tiltX"] if t.has("tiltX") else _rng.range_f(-0.05, 0.05)
	it.tilt_z = t["tiltZ"] if t.has("tiltZ") else _rng.range_f(-0.05, 0.05)
	it.scale = t["scale"]
	it.bright = _rng.range_f(0.86, 1.08)
	it.warm = _rng.range_f(-0.04, 0.08)
	it.shadow = shadow * it.scale if shadow != 0.0 else 0.0
	it.rank = rank if rank >= 0.0 else _rng.next()
	instances.append(it)


## generateLayout(theme, terrain, {halfSize, seed, mul: 1, clearings, village}) for the real map (no stress "uniform" mode).
func generate(theme: Dictionary, terrain: Terrain, half_size: float, seed: int, extra_clearings: Array, village: Dictionary) -> void:
	_terrain = terrain
	_rng = Rng.new(seed)
	instances.clear()
	glows.clear()
	extra_boxes.clear()
	var ponds: Array = terrain.def["ponds"]
	var clearings: Array = []
	clearings.append_array(theme.get("clearings", []))
	clearings.append_array(extra_clearings)
	for w: Dictionary in ponds:
		clearings.append({"x": float(w["x"]), "z": float(w["z"]), "r": float(w["radius"]) * 1.45})

	# Pond dressing.
	for w: Dictionary in ponds:
		var wx: float = w["x"]
		var wz: float = w["z"]
		var lilies: int = int(I32.js_round(float(w["radius"]) * 1.4))
		for i: int in lilies:
			var a: float = _rng.range_f(0.0, PI * 2.0)
			var r: float = Terrain.pond_radius(w, a) * _rng.range_f(0.25, 0.72)
			var id: String = "k_lily_large" if _rng.next() < 0.6 else "k_lily_small"
			var rot: float = _rng.range_f(0.0, 6.28)
			var sc: float = _rng.range_f(2.8, 3.8)
			_add(id, {"x": wx + cos(a) * r, "z": wz + sin(a) * r, "rot": rot, "scale": sc, "y": Terrain.pond_level(w) + 0.17})
		var shore: int = int(I32.js_round(float(w["radius"]) * 3.0))
		for i: int in shore:
			var a: float = _rng.range_f(0.0, PI * 2.0)
			var r: float = Terrain.pond_radius(w, a) * _rng.range_f(1.0, 1.22)
			var roll: float = _rng.next()
			var id: String = "k_stone_smallA" if roll < 0.3 else ("k_stone_smallFlatA" if roll < 0.45 else ("k_grass_large" if roll < 0.85 else "k_flower_purpleC"))
			var rot: float = _rng.range_f(0.0, 6.28)
			var sc: float = _rng.range_f(2.6, 3.6)
			_add(id, {"x": wx + cos(a) * r, "z": wz + sin(a) * r, "rot": rot, "scale": sc})

	# Riverbank dressing.
	for river: Terrain.Polyline in terrain.rivers:
		var i: int = 2
		while i < river.xs.size() - 2:
			var dx: float = river.xs[i + 1] - river.xs[i - 1]
			var dz: float = river.zs[i + 1] - river.zs[i - 1]
			var len: float = _hyp(dx, dz)
			if len == 0.0:
				len = 1.0
			var nx: float = -dz / len
			var nz: float = dx / len
			for side: float in [-1.0, 1.0]:
				if _rng.next() > 0.55:
					continue
				var off: float = river.half_w * _rng.range_f(1.2, 1.75) * side
				var x: float = river.xs[i] + nx * off
				var z: float = river.zs[i] + nz * off
				if terrain.road_d(x, z) < 2.6:
					continue
				var roll: float = _rng.next()
				var id: String = "k_stone_smallA" if roll < 0.22 else ("k_stone_smallFlatA" if roll < 0.34 else ("k_grass_large" if roll < 0.74 else ("k_flower_yellowC" if roll < 0.88 else "k_plant_bush")))
				var rot: float = _rng.range_f(0.0, 6.28)
				var sc: float = _rng.range_f(2.4, 3.4)
				_add(id, {"x": x, "z": z, "rot": rot, "scale": sc})
			if _rng.next() < 0.1:
				var near_bridge: bool = false
				for b: Terrain.Bridge in terrain.bridges:
					if _hyp(river.xs[i] - b.x, river.zs[i] - b.z) < 6.0:
						near_bridge = true
						break
				if not near_bridge:
					var wl: float = terrain.river_level(river, river.s[i])
					var rot: float = _rng.range_f(0.0, 6.28)
					var sc: float = _rng.range_f(2.6, 3.2)
					_add("k_lily_small", {"x": float(river.xs[i]), "z": float(river.zs[i]), "rot": rot, "scale": sc, "y": wl + 0.14})
			i += 2

	# Hand placements (rank 0); the village owns everything inside its radius.
	for pl: Dictionary in theme.get("placements", []):
		var px: float = pl["x"]
		var pz: float = pl["z"]
		if not village.is_empty() and _hyp(px - float(village["x"]), pz - float(village["z"])) < float(village["r"]) + 4.0:
			continue
		var sc: float = float(pl.get("scale", 1.0))
		_add(str(pl["id"]), {"x": px, "z": pz, "rot": float(pl.get("rot", 0.0)) * PI / 180.0, "scale": sc}, float(pl.get("shadow", 0.0)), 0.0)
		if pl.has("glow"):
			var g: Dictionary = pl["glow"]
			_glow(px, terrain.height_at(px, pz) + float(g["y"]) * sc, pz, str(g["color"]), float(g["size"]) * sc, -1)

	# Closed-region gates at the road ends.
	for road: Terrain.Polyline in terrain.roads:
		var kind: String = str(road.def.get("gate", ""))
		if kind == "":
			continue
		_gate(road, kind)

	# Scatter by zones.
	var zones: Dictionary = zones_for(half_size)
	var keep_def: Dictionary = theme.get("decorKeep", {})
	for d: Dictionary in theme["decor"]:
		var id: String = d["id"]
		var zr: Array = zones[d["zone"]]
		var r0: float = zr[0]
		var r1: float = zr[1]
		var area_scale: float = ring_area(zr) / ring_area(OLD_ZONES[d["zone"]])
		var n: int = maxi(1, int(I32.js_round(float(d["count"]) * 1.0 * 1.0 * area_scale)))
		var margin: float = _road_margin(id)
		var in_clear: bool = bool(d.get("inClearings", false))
		var sc_range: Array = d["scale"]
		var list: Array[Dictionary] = []
		if d.has("cluster"):
			var cl: Dictionary = d["cluster"]
			var sz: Array = cl["size"]
			var radius: float = cl["radius"]
			var guard: int = 0
			while list.size() < n and guard < n * 4:
				guard += 1
				var c: Variant = _pick_in_zone(r0, r1)
				if c == null:
					break
				var cxz: PackedFloat64Array = c
				var size: int = int(I32.js_round(_rng.range_f(float(sz[0]), float(sz[1]))))
				var k: int = 0
				while k < size and list.size() < n:
					var a: float = _rng.range_f(0.0, PI * 2.0)
					var rr: float = radius * sqrt(_rng.next())
					rr *= 0.4 + 0.6 * _rng.next()
					var x: float = cxz[0] + cos(a) * rr
					var z: float = cxz[1] + sin(a) * rr
					if _ok(x, z, r0, r1, margin, in_clear, clearings):
						list.append(_pushed(x, z, sc_range))
					k += 1
		else:
			for i: int in n:
				var c: Variant = _pick_in_zone(r0, r1)
				if c != null:
					var cxz: PackedFloat64Array = c
					if _ok(cxz[0], cxz[1], r0, r1, margin, in_clear, clearings):
						list.append(_pushed(cxz[0], cxz[1], sc_range))
		var kd: Variant = keep_def.get("tree" if is_tree_id(id) else "ground")
		var keep: float = clampf(float(kd) if kd != null else 1.0, 0.0, 1.0)
		var sh: float = float(d.get("shadow", 0.0))
		for li: int in list.size():
			var t: Dictionary = list[li]
			_add(id, t, sh)
			if not keep_index(li, keep):
				instances.pop_back()
				continue
			if d.has("glow"):
				var g: Dictionary = d["glow"]
				var ts: float = t["scale"]
				_glow(t["x"], terrain.height_at(t["x"], t["z"]) + float(g["y"]) * ts, t["z"], str(g["color"]), float(g["size"]) * ts, -1)


func _glow(x: float, y: float, z: float, color: String, size: float, item: int) -> void:
	var g: Glow = Glow.new()
	g.x = x
	g.y = y
	g.z = z
	g.color = color
	g.size = size
	g.item = item
	glows.append(g)


func _pushed(x: float, z: float, sc: Array) -> Dictionary:
	var rot: float = _rng.range_f(0.0, PI * 2.0)
	var s: float = _rng.range_f(float(sc[0]), float(sc[1]))
	return {"x": x, "z": z, "rot": rot, "scale": s}


static func _in_zone(x: float, z: float, r0: float, r1: float) -> bool:
	var cheb: float = maxf(absf(x), absf(z))
	return cheb >= r0 and cheb <= r1


func _pick_in_zone(r0: float, r1: float) -> Variant:
	if r0 > r1 * 0.5:
		var u: float = _rng.range_f(r0, r1)
		var v: float = _rng.range_f(-r1, r1)
		var side: int = floori(_rng.next() * 4.0)
		match side:
			0:
				return PackedFloat64Array([u, v])
			1:
				return PackedFloat64Array([-u, v])
			2:
				return PackedFloat64Array([v, u])
			_:
				return PackedFloat64Array([v, -u])
	for tries: int in 30:
		var x: float = _rng.range_f(-r1, r1)
		var z: float = _rng.range_f(-r1, r1)
		if _in_zone(x, z, r0, r1):
			return PackedFloat64Array([x, z])
	return null


func _ok(x: float, z: float, r0: float, r1: float, margin: float, in_clear: bool, clearings: Array) -> bool:
	if not _in_zone(x, z, r0, r1) or _terrain.near_water(x, z, 0.3):
		return false
	if not in_clear:
		for c: Dictionary in clearings:
			if not (_hyp(x - float(c["x"]), z - float(c["z"])) > float(c["r"])):
				return false
	var d: float = _terrain.road_d(x, z)
	return d > _terrain.road_half_w() + margin


func _gate(road: Terrain.Polyline, kind: String) -> void:
	var n: int = road.xs.size()
	var ex: float = road.xs[n - 1]
	var ez: float = road.zs[n - 1]
	var dx0: float = ex - road.xs[n - 4]
	var dz0: float = ez - road.zs[n - 4]
	var dl: float = _hyp(dx0, dz0)
	if dl == 0.0:
		dl = 1.0
	var dx: float = dx0 / dl
	var dz: float = dz0 / dl
	var px: float = -dz
	var pz: float = dx
	var yaw: float = atan2(dx, dz)
	var wall: Dictionary = _at(ex, ez, dx, dz, px, pz, 1.2, 0.0)
	extra_boxes.append_array([wall["x"], wall["z"], 9.0, 0.8, px, pz])
	if kind == "tree":
		var base: Dictionary = _at(ex, ez, dx, dz, px, pz, 1.5, -4.6)
		_add("k_tree_oak", {"x": base["x"], "z": base["z"], "rot": atan2(-px, -pz), "scale": 4.2, "tiltZ": -PI / 2.0 + 0.08, "tiltX": 0.0}, 0.0, 0.0)
		var p2: Dictionary = _at(ex, ez, dx, dz, px, pz, 2.4, 4.8)
		_add("k_tree_pineTallA_detailed", {"x": p2["x"], "z": p2["z"], "rot": atan2(px, pz), "scale": 3.6, "tiltZ": -PI / 2.0 + 0.1, "tiltX": 0.0}, 0.0, 0.0)
		_rock(ex, ez, dx, dz, px, pz, 1.0, 0.6, "k_stump_round", 3.2)
		_rock(ex, ez, dx, dz, px, pz, 2.4, -1.6, "k_plant_bushLarge", 3.4)
		_rock(ex, ez, dx, dz, px, pz, 0.6, 2.2, "k_stone_largeA", 2.6)
	elif kind == "rocks":
		_rock(ex, ez, dx, dz, px, pz, 1.4, 0.0, "k_stone_largeA", 4.6)
		_rock(ex, ez, dx, dz, px, pz, 1.0, -2.6, "k_stone_largeB", 4.2)
		_rock(ex, ez, dx, dz, px, pz, 1.2, 2.5, "k_stone_largeC", 4.4)
		_rock(ex, ez, dx, dz, px, pz, 3.0, -1.2, "k_stone_largeE", 3.8)
		_rock(ex, ez, dx, dz, px, pz, 2.6, 1.6, "k_stone_largeA", 3.4)
		_rock(ex, ez, dx, dz, px, pz, 0.2, -4.2, "k_stone_smallA", 3.2)
		_rock(ex, ez, dx, dz, px, pz, 0.3, 4.1, "k_stone_smallC", 3.2)
	else:
		for i: int in 4:
			var p: Dictionary = _at(ex, ez, dx, dz, px, pz, 1.4 + float(i % 2) * 0.3, -3.2 + float(i) * 2.1)
			p["rot"] = yaw + PI / 2.0 + _rng.range_f(-0.15, 0.15)
			p["scale"] = 3.6
			p["y"] = _terrain.height_at(ex + dx * 1.4, ez + dz * 1.4) + (0.45 if i % 2 == 1 else 0.0)
			_add("k_log_large", p, 1.2, 0.0)
		var q: Dictionary = _at(ex, ez, dx, dz, px, pz, 1.7, 0.1)
		q["rot"] = yaw + PI / 2.0
		q["scale"] = 3.6
		q["y"] = _terrain.height_at(ex + dx * 1.7, ez + dz * 1.7) + 1.0
		_add("k_log_large", q, 0.0, 0.0)
		_rock(ex, ez, dx, dz, px, pz, 2.6, -3.8, "k_stump_round", 3.4)
		_rock(ex, ez, dx, dz, px, pz, 2.4, 3.6, "k_stump_round", 3.4)


static func _at(ex: float, ez: float, dx: float, dz: float, px: float, pz: float, along: float, across: float) -> Dictionary:
	return {"x": ex + dx * along + px * across, "z": ez + dz * along + pz * across}


func _rock(ex: float, ez: float, dx: float, dz: float, px: float, pz: float, along: float, across: float, id: String, sc: float) -> void:
	var p: Dictionary = _at(ex, ez, dx, dz, px, pz, along, across)
	p["rot"] = _rng.range_f(0.0, 6.28)
	p["scale"] = sc
	_add(id, p, 1.4, 0.0)


## villageInstances(): both looks of the village (own rng, the map does not shift). Returns {clean: [Inst], ruined: [Inst], glows_clean: [Glow]}.
static func village_instances(v: Dictionary, terrain: Terrain, seed: int) -> Dictionary:
	var out: Dictionary = {"clean": [] as Array[Inst], "ruined": [] as Array[Inst], "glows": [] as Array[Glow]}
	var rng: Rng = Rng.new(seed ^ 0x7a11a6e)
	var layout: Dictionary = v["layout"]
	var items: Array = layout["items"]
	var ruin_of: Dictionary = layout.get("ruinOf", {})
	for item: int in items.size():
		var it: Dictionary = items[item]
		var ix: float = it["x"]
		var iz: float = it["z"]
		var x: float = float(v["x"]) + ix
		var z: float = float(v["z"]) + iz
		var rv: Variant = it.get("rot", 0.0)
		var rot: float = atan2(-ix, -iz) if rv is String and rv == "center" else float(rv) * PI / 180.0
		var scale: float = float(it.get("scale", 1.0))
		var y: float = terrain.height_at(x, z)
		var t0: float = rng.range_f(-0.04, 0.04)
		var t1: float = rng.range_f(-0.04, 0.04)
		var bright: float = rng.range_f(0.9, 1.06)
		var warm: float = rng.range_f(-0.02, 0.06)
		for state: String in VILLAGE_STATES:
			if it.has("only") and str(it["only"]) != state:
				continue
			var model: String = ""
			if state == "clean":
				model = str(it["model"])
			elif not it.has("ruin"):
				model = str(ruin_of.get(str(it["model"]), it["model"]))
			else:
				model = "" if it["ruin"] == null else str(it["ruin"])
			if model == "":
				continue
			var ruined: bool = state == "ruined"
			var o: Inst = Inst.new()
			o.model = model
			o.x = x
			o.z = z
			o.y = y
			o.rot_y = rot + (t0 * 2.0 if ruined else 0.0)
			o.tilt_x = t0 * 2.5 if ruined else t0 * 0.5
			o.tilt_z = t1 * 2.5 if ruined else t1 * 0.5
			o.scale = scale
			o.bright = bright * 0.9 if ruined else bright
			o.warm = warm - 0.05 if ruined else warm
			o.shadow = float(it.get("shadow", 0.0)) * scale
			o.rank = 0.0
			o.item = item
			var arr: Array[Inst] = out[state]
			arr.append(o)
			if it.has("glow") and not ruined:
				var g: Dictionary = it["glow"]
				var gl: Glow = Glow.new()
				gl.x = x
				gl.y = y + float(g["y"]) * scale
				gl.z = z
				gl.color = str(g["color"])
				gl.size = float(g["size"]) * scale
				gl.item = item
				var ga: Array[Glow] = out["glows"]
				ga.append(gl)
	return out
