class_name GroundLayers
extends RefCounted
## Ground layer weights (Aşama 29), render only: terrain.gdshader layers 0 packed earth, 1 mud, 2 moss, 3 rotten
## leaves, 4 gravel earth, 5 stone paving, 6 rocky scree, 7 dry grass. Shared by the chunk worker (world_view.gd,
## per vertex: COLOR = 0-3, CUSTOM0 = 4-7) and debug/map_audit.gd. Thread-safe (reads only its own fields).

var _vx: float = 0.0
var _vz: float = 0.0
var _vr: float = 1.0
var _camp_xz: PackedVector2Array = PackedVector2Array()


func _init(gen: WorldGen) -> void:
	var wv: Dictionary = gen.world_def["village"]
	_vx = float(wv["x"])
	_vz = float(wv["z"])
	_vr = float(wv["r"])
	for c: Dictionary in gen.camps:
		_camp_xz.append(Vector2(float(c["x"]), float(c["z"])))


## Ground layer weights (sum 1, sharpened) from slope, wetness, road, village, camps, cliffs and noise patches:
## 0 packed earth, 1 mud, 2 moss, 3 rotten leaves, 4 gravel earth, 5 stone paving, 6 rocky scree, 7 dry grass.
func weights(v: Vector3, nrm: Vector3, path: float, wet: float, road_d: float, cliff: float) -> PackedFloat32Array:
	var x: float = v.x
	var z: float = v.z
	var slope: float = 1.0 - clampf(nrm.y, 0.0, 1.0)
	var na: float = ValueNoise.noise2(x * 0.05, z * 0.05, 91)
	var nb: float = ValueNoise.noise2(x * 0.09 + 13.0, z * 0.09 - 7.0, 17)
	var nc: float = ValueNoise.noise2(x * 0.022 - 5.0, z * 0.022 + 3.0, 23)
	var vil: float = 1.0 - smoothstep(0.55, 1.15, Vector2(x - _vx, z - _vz).length() / maxf(1.0, _vr))
	var camp: float = 0.0
	for c: Vector2 in _camp_xz:
		camp = maxf(camp, 1.0 - smoothstep(6.0, 13.0, Vector2(x - c.x, z - c.y).length()))
	var edge: float = 4.0 * path * (1.0 - path)
	var w: PackedFloat32Array = PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
	w[0] = 0.12 + 0.4 * smoothstep(0.35, 0.65, 1.0 - nb) + path * 0.9 + vil * 0.5 + camp * 0.6
	w[1] = wet * 1.5 + camp * 0.35 * na + path * 0.25 * smoothstep(0.55, 0.75, nc)
	w[2] = smoothstep(0.5, 0.72, na) * 0.95 * (1.0 - path) * (1.0 - vil * 0.7) + cliff * 0.5 * (1.0 - slope) + wet * 0.35
	w[3] = smoothstep(0.45, 0.65, nc) * 1.0 * (1.0 - path) * (1.0 - vil) * (1.0 - camp)
	w[4] = edge * 1.1 + smoothstep(0.55, 0.75, nb) * smoothstep(0.5, 0.3, na) * 0.6 + smoothstep(0.15, 0.5, wet) * (1.0 - smoothstep(0.6, 0.9, wet)) * 0.7 + camp * 0.45
	w[5] = path * (vil * 1.8 + smoothstep(0.62, 0.8, nb) * 0.9) * (1.0 - smoothstep(1.2, 2.0, road_d) * 0.5)
	w[6] = smoothstep(0.15, 0.45, slope) * 1.6 + cliff * 0.45 + smoothstep(0.78, 0.92, na) * 0.35
	w[7] = (1.0 - wet) * (1.0 - path) * (0.25 + 0.9 * smoothstep(0.42, 0.62, nb)) * (1.0 - cliff * 0.6) * (1.0 - vil * 0.6) * (1.0 - camp)
	var sum: float = 0.0
	for k: int in 8:
		w[k] = w[k] * w[k]
		sum += w[k]
	for k: int in 8:
		w[k] /= maxf(sum, 0.0001)
	return w
