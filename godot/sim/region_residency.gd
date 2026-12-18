class_name RegionResidency
extends RefCounted
## Görev 12: which region cells (WorldSpace streaming grid) are resident around a point, and what changed. A cell
## loads when it comes within space.resident_radius cells of the point's cell and unloads only beyond
## resident_radius + unload_slack (hysteresis: walking along a cell edge does not thrash). Pure, deterministic:
## sorted key lists, no engine calls. Consumers (region content, sim activity, render streaming) act on the diff.

var space: WorldSpace
## cell key -> true
var resident: Dictionary = {}
var _cx: int = 0x7FFFFFFF
var _cz: int = 0x7FFFFFFF


func _init(p_space: WorldSpace) -> void:
	space = p_space


## Move the centre to (x, z). Returns {load: PackedInt64Array, unload: PackedInt64Array} (sorted; both empty when
## the point stays in the same cell).
func update(x: float, z: float) -> Dictionary:
	var cx: int = space.region_cell(x)
	var cz: int = space.region_cell(z)
	var load: PackedInt64Array = PackedInt64Array()
	var unload: PackedInt64Array = PackedInt64Array()
	if cx == _cx and cz == _cz:
		return {"load": load, "unload": unload}
	_cx = cx
	_cz = cz
	for k: int in space.cells_around(x, z, space.resident_radius):
		if not resident.has(k):
			resident[k] = true
			load.append(k)
	var keep: int = space.resident_radius + space.unload_slack
	for k: int in resident.keys():
		if maxi(absi(WorldSpace.key_x(k) - cx), absi(WorldSpace.key_z(k) - cz)) > keep:
			unload.append(k)
	for k: int in unload:
		resident.erase(k)
	load.sort()
	unload.sort()
	return {"load": load, "unload": unload}


func is_resident(x: float, z: float) -> bool:
	return resident.has(space.region_key_at(x, z))


func keys() -> PackedInt64Array:
	var out: PackedInt64Array = PackedInt64Array(resident.keys())
	out.sort()
	return out
