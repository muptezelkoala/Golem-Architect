class_name PropsPlace
extends RefCounted
## World props (Aşama 27; data/props.json): camp gear (tents, palisades, braziers, Legion banners, crates, barrels,
## carts, cages, torches), village gate torches and braziers, bridge-end torches, roadside torches / banners, gothic
## ruin clusters and far landmarks. Deterministic (no rng; a small integer hash jitters yaw), pure (no Node).
## Every spot must be dry, off the road centre, off the rock and clear of the colliders already placed.
## Output: instances (Layout.Inst, model = generated model name) + light sources + baked colliders.

## Placed props.
var instances: Array[Layout.Inst] = []
## Light / fire sources: {kind, x, z, model, state} (render/scene_lights.gd).
var lights: Array[Dictionary] = []
## Village-state visibility per instance index: "always" | "clean" | "ruined".
var states: PackedStringArray = PackedStringArray()
var colliders: Colliders = Colliders.new()

var _t: Terrain
var _grid: StaticGrid
var _defs: Dictionary = {}
var _walk: float = 137.0
## Placed collider circles of this pass (props must not overlap each other): x, z, r.
var _mine: PackedFloat64Array = PackedFloat64Array()


static func _hash(i: int, s: int) -> float:
	var n: int = (i * 73856093 ^ s * 19349663) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


## data: props.json; camps: [{x, z}]; village: {x, z, r}; grid: colliders placed so far.
func place(data: Dictionary, t: Terrain, grid: StaticGrid, camps: Array, village: Dictionary, walk_half: float) -> PropsPlace:
	_t = t
	_grid = grid
	_walk = walk_half
	_defs = data.get("colliders", {})
	var vx: float = float(village["x"])
	var vz: float = float(village["z"])
	var vr: float = float(village["r"])
	# Camps: around each camp, angle 0 = away from the village (the camp's back to the wilds).
	for ci: int in camps.size():
		var c: Dictionary = camps[ci]
		var cx: float = float(c["x"])
		var cz: float = float(c["z"])
		var base: float = atan2(cz - vz, cx - vx)
		for k: int in (data.get("camp", []) as Array).size():
			var e: Dictionary = data["camp"][k]
			var a: float = base + deg_to_rad(float(e["a"]))
			var r: float = float(e["r"])
			var x: float = cx + cos(a) * r
			var z: float = cz + sin(a) * r
			var yaw: float = atan2(cx - x, cz - z) + deg_to_rad(float(e.get("yaw", 0.0))) + (_hash(ci * 31 + k, 7) - 0.5) * 0.2
			_try(str(e["model"]), x, z, yaw, float(e.get("s", 1.0)), str(e.get("light", "")), "always", bool(data.get("campColliders", false)))
	var vd: Dictionary = data.get("village", {})
	# Village gates: where each road crosses the village edge, a torch on both sides.
	var gates: Dictionary = vd.get("gates", {})
	if not gates.is_empty():
		for road: Terrain.Polyline in t.roads:
			var gr: float = vr + float(gates["r"])
			for i: int in road.xs.size() - 1:
				var d0: float = Vector2(road.xs[i] - vx, road.zs[i] - vz).length()
				var d1: float = Vector2(road.xs[i + 1] - vx, road.zs[i + 1] - vz).length()
				if (d0 - gr) * (d1 - gr) > 0.0:
					continue
				var dx: float = road.xs[i + 1] - road.xs[i]
				var dz: float = road.zs[i + 1] - road.zs[i]
				var dl: float = maxf(0.001, sqrt(dx * dx + dz * dz))
				var px: float = -dz / dl
				var pz: float = dx / dl
				var off: float = road.half_w + float(gates["across"])
				for side: float in [-1.0, 1.0]:
					_try(str(gates["model"]), road.xs[i] + px * off * side, road.zs[i] + pz * off * side, atan2(dx, dz), 1.0, str(gates.get("light", "")), "always", bool(gates.get("collide", true)))
				break
	for e: Dictionary in vd.get("items", []):
		_try(str(e["model"]), vx + float(e["x"]), vz + float(e["z"]), deg_to_rad(float(e.get("yaw", 0.0))), float(e.get("s", 1.0)), str(e.get("light", "")), str(e.get("state", "always")))
	# Bridge ends.
	var bd: Dictionary = data.get("bridge", {})
	if not bd.is_empty():
		for b: Terrain.Bridge in t.bridges:
			for end: float in [-1.0, 1.0]:
				for side: float in [-1.0, 1.0]:
					var along: float = end * (b.half_len + float(bd["along"]))
					var across: float = side * (b.half_wid + float(bd["across"]))
					_try(str(bd["model"]), b.x + b.dx * along - b.dz * across, b.z + b.dz * along + b.dx * across, atan2(b.dx, b.dz), 1.0, str(bd.get("light", "")), "always")
	# Roadside torches and Legion banners.
	var rd: Dictionary = data.get("road", {})
	if not rd.is_empty():
		var n: int = 0
		for ri: int in t.roads.size():
			var road: Terrain.Polyline = t.roads[ri]
			var s: float = float(rd["start"])
			while s < road.length:
				var p: Array = _at_s(road, s)
				s += float(rd["every"])
				var x0: float = p[0]
				var z0: float = p[1]
				if Vector2(x0 - vx, z0 - vz).length() < vr + float(rd["skipVillage"]):
					continue
				var near_camp: bool = false
				for c: Dictionary in camps:
					if Vector2(x0 - float(c["x"]), z0 - float(c["z"])).length() < float(rd["skipCamp"]):
						near_camp = true
				var near_bridge: bool = false
				for b: Terrain.Bridge in t.bridges:
					if Vector2(x0 - b.x, z0 - b.z).length() < b.half_len + float(rd["skipBridge"]):
						near_bridge = true
				if near_camp or near_bridge:
					continue
				var side: float = 1.0 if n % 2 == 0 else -1.0
				var off: float = road.half_w + float(rd["offset"])
				var x: float = x0 + float(p[2]) * off * side
				var z: float = z0 + float(p[3]) * off * side
				var banner: bool = int(rd.get("bannerEvery", 0)) > 0 and n % int(rd["bannerEvery"]) == int(rd["bannerEvery"]) - 1
				var model: String = str(rd["banner"]) if banner else str(rd["model"])
				if _try(model, x, z, atan2(float(p[3]), -float(p[2])) * side, 1.0, "" if banner else str(rd.get("light", "")), "always"):
					n += 1
	# Gothic ruin clusters.
	for g: Dictionary in data.get("ruins", []):
		var gx: float = float(g["x"])
		var gz: float = float(g["z"])
		var rot: float = deg_to_rad(float(g.get("rot", 0.0)))
		for e: Dictionary in g["items"]:
			var lx: float = float(e["x"])
			var lz: float = float(e["z"])
			var x: float = gx + lx * cos(rot) + lz * sin(rot)
			var z: float = gz - lx * sin(rot) + lz * cos(rot)
			_try(str(e["model"]), x, z, rot + deg_to_rad(float(e.get("yaw", 0.0))), float(e.get("s", 1.0)), "", "always")
	# Landmarks: no checks (unreachable, on the rock), no collider.
	for e: Dictionary in data.get("landmarks", []):
		var it: Layout.Inst = Layout.Inst.new()
		it.model = str(e["model"])
		it.x = float(e["x"])
		it.z = float(e["z"])
		it.y = t.height_at(it.x, it.z)
		it.rot_y = deg_to_rad(float(e.get("yaw", 0.0)))
		it.scale = float(e.get("s", 1.0))
		instances.append(it)
		states.append("always")
	return self


## Point, unit perpendicular at arc length s along a road: [x, z, px, pz].
static func _at_s(road: Terrain.Polyline, s: float) -> Array:
	var i: int = 0
	while i < road.s.size() - 2 and road.s[i + 1] < s:
		i += 1
	var seg: float = maxf(0.001, road.s[i + 1] - road.s[i])
	var f: float = clampf((s - road.s[i]) / seg, 0.0, 1.0)
	var dx: float = road.xs[i + 1] - road.xs[i]
	var dz: float = road.zs[i + 1] - road.zs[i]
	var dl: float = maxf(0.001, sqrt(dx * dx + dz * dz))
	return [road.xs[i] + dx * f, road.zs[i] + dz * f, -dz / dl, dx / dl]


## Footprint radius of a model (largest collider extent, or 0.5).
func _radius(model: String, s: float) -> float:
	var r: float = 0.4
	for sh: Dictionary in _defs.get(model, []):
		if sh.has("circle"):
			var c: Array = sh["circle"]
			r = maxf(r, Vector2(float(c[0]), float(c[1])).length() + float(c[2]))
		else:
			var b: Array = sh["box"]
			r = maxf(r, Vector2(float(b[0]), float(b[1])).length() + Vector2(float(b[2]), float(b[3])).length() * 0.8)
	return r * s


## Place one prop if its spot passes the checks; adds its colliders. True when placed.
func _try(model: String, x: float, z: float, yaw: float, s: float, light: String, state: String, collide: bool = true) -> bool:
	if absf(x) > _walk - 3.0 or absf(z) > _walk - 3.0:
		return false
	var r: float = _radius(model, s)
	var check: float = minf(r, 1.2)
	if _t.near_water(x, z, 0.6) or _t.cliff_f(x, z, check) > 0.05:
		return false
	if _t.road_d(x, z) < _t.road_half_w() + 0.4:
		return false
	if _grid != null and _grid.hits(x, z, check * 0.8):
		return false
	var i: int = 0
	while i < _mine.size():
		if Vector2(x - _mine[i], z - _mine[i + 1]).length() < r * 0.7 + _mine[i + 2] * 0.7:
			return false
		i += 3
	var it: Layout.Inst = Layout.Inst.new()
	it.model = model
	it.x = x
	it.z = z
	it.y = _t.height_at(x, z)
	it.rot_y = yaw
	it.scale = s
	instances.append(it)
	states.append(state)
	_mine.append_array([x, z, r])
	if light != "":
		lights.append({"kind": light, "x": x, "z": z, "model": model, "state": state, "yaw": yaw, "scale": s})
	if collide and state == "always" and _defs.has(model):
		var one: Array[Layout.Inst] = [it]
		colliders.append(Colliders.bake(one, _defs, PackedFloat64Array(), _walk))
	return true
