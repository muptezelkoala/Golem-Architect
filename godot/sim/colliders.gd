class_name Colliders
extends RefCounted
## Static collision baking, port of src/world/colliders.ts: decor instances + per-model shapes (colliders.json)
## -> world-space circles [x,z,r]... and oriented boxes [x,z,hw,hd,c,s]... (hw along (c,s), hd along (-s,c)).

const RAIL_TRIM: float = 1.3

var circles: PackedFloat64Array = PackedFloat64Array()
var boxes: PackedFloat64Array = PackedFloat64Array()


static func r3(v: float) -> float:
	return I32.js_round(v * 1000.0) / 1000.0


static func bake(instances: Array[Layout.Inst], defs: Dictionary, extra_boxes: PackedFloat64Array, walk_half: float) -> Colliders:
	var out: Colliders = Colliders.new()
	out.boxes.append_array(extra_boxes)
	var lim: float = walk_half + 4.0
	for it: Layout.Inst in instances:
		if not defs.has(it.model) or absf(it.x) > lim or absf(it.z) > lim:
			continue
		var shapes: Array = defs[it.model]
		var c: float = cos(it.rot_y)
		var s: float = -sin(it.rot_y)
		for sh: Dictionary in shapes:
			var is_circle: bool = sh.has("circle")
			var p: Array = sh["circle"] if is_circle else sh["box"]
			var lx: float = p[0]
			var lz: float = p[1]
			var wx: float = it.x + (lx * c - lz * s) * it.scale
			var wz: float = it.z + (lx * s + lz * c) * it.scale
			if is_circle:
				out.circles.append_array([r3(wx), r3(wz), r3(float(p[2]) * it.scale)])
			else:
				out.boxes.append_array([r3(wx), r3(wz), r3(float(p[2]) * it.scale), r3(float(p[3]) * it.scale), r3(c), r3(s)])
	return out


## Bridge rails: two thin boxes along the side edges, shorter than the mesh (RAIL_TRIM each end).
static func bridge_rail_boxes(bridges: Array[Terrain.Bridge]) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	for b: Terrain.Bridge in bridges:
		for side: float in [-1.0, 1.0]:
			var across: float = side * (b.half_wid + 0.12)
			out.append_array([r3(b.x - b.dz * across), r3(b.z + b.dx * across), r3(b.half_len + 0.1 - RAIL_TRIM), 0.1, r3(b.dx), r3(b.dz)])
	return out


func append(o: Colliders) -> void:
	circles.append_array(o.circles)
	boxes.append_array(o.boxes)
