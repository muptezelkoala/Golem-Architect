class_name GroundLayers
extends RefCounted
## Ground layer weights (Aşama 29; 30: 9 layers), render only: terrain.gdshader layers 0 packed earth, 1 mud,
## 2 green grass, 3 rotten leaves, 4 gravel earth, 5 stone paving, 6 rocky scree, 7 dry grass, 8 sparse grass. Shared
## by the chunk worker (world_view.gd, per vertex: COLOR = 0-3, CUSTOM0 = 4-7, CUSTOM1.r = 8) and debug/map_audit.gd. Thread-safe (reads only its own fields).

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


## Aşama 30: hollow / ridge measure at (x, z) from 4 height samples 4 m away (+ = hollow, - = ridge, ~ -1..1).
## Uses (and overwrites) the given Terrain's sample outputs: call before sampling the vertex itself.
static func concavity(t: Terrain, x: float, z: float) -> float:
	var s: float = 0.0
	for o: Vector2 in [Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]:
		t.sample(x + o.x, z + o.y)
		s += t.out_h
	t.sample(x, z)
	return clampf((s * 0.25 - t.out_h) * 1.2, -1.0, 1.0)


## Ground layer weights (sum 1, sharpened) from slope, wetness, road, village, camps, cliffs, hollows and noise:
## 0 packed earth, 1 mud, 2 green grass, 3 rotten leaves, 4 gravel earth, 5 stone paving, 6 rocky scree, 7 dry grass,
## 8 sparse grass. Aşama 30: one "greenness" field g (wet ground, hollows, shade under cliffs: green; ridges, roads,
## camp and village surroundings: bare) with wide low-frequency noise; the grass layers follow it as a chain
## (green grass -> sparse grass -> dry grass -> bare earth) with overlapping bands, so no green meets bare soil.
func weights(v: Vector3, nrm: Vector3, path: float, wet: float, road_d: float, cliff: float, conc: float = 0.0) -> PackedFloat32Array:
	var x: float = v.x
	var z: float = v.z
	var slope: float = 1.0 - clampf(nrm.y, 0.0, 1.0)
	var na: float = ValueNoise.noise2(x * 0.05, z * 0.05, 91)
	var nb: float = ValueNoise.noise2(x * 0.09 + 13.0, z * 0.09 - 7.0, 17)
	var nc: float = ValueNoise.noise2(x * 0.022 - 5.0, z * 0.022 + 3.0, 23)
	var nw: float = ValueNoise.noise2(x * 0.016 + 31.0, z * 0.016 - 11.0, 57)
	var vil: float = 1.0 - smoothstep(0.55, 1.3, Vector2(x - _vx, z - _vz).length() / maxf(1.0, _vr))
	var camp: float = 0.0
	for c: Vector2 in _camp_xz:
		camp = maxf(camp, 1.0 - smoothstep(6.0, 17.0, Vector2(x - c.x, z - c.y).length()))
	var edge: float = 4.0 * path * (1.0 - path)
	var g: float = 0.6 + 0.8 * wet + 0.55 * conc + 0.3 * cliff * (1.0 - slope) + (nw - 0.5) * 1.0 + (nb - 0.5) * 0.3
	g -= path * 1.1 + vil * 0.6 + camp * 0.8 + slope * 0.4
	g = clampf(g, 0.0, 1.0)
	var bare: float = 1.0 - smoothstep(0.06, 0.3, g)
	var dry: float = smoothstep(0.08, 0.28, g) * (1.0 - smoothstep(0.42, 0.62, g))
	var sparse: float = smoothstep(0.34, 0.54, g) * (1.0 - smoothstep(0.64, 0.84, g))
	var green: float = smoothstep(0.58, 0.84, g)
	var w: PackedFloat32Array = PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0])
	w[0] = 0.08 + 0.8 * bare + path * 0.9 + vil * 0.35 + camp * 0.45
	w[1] = smoothstep(0.45, 0.95, wet) * 1.5 + camp * 0.35 * na + path * 0.25 * smoothstep(0.55, 0.75, nc)
	w[2] = green * (1.0 - path) * (1.0 - smoothstep(0.6, 0.9, wet) * 0.5)
	w[3] = smoothstep(0.45, 0.65, nc) * (1.0 - path) * (1.0 - vil) * (1.0 - camp) * (0.35 + 0.65 * (1.0 - bare))
	w[4] = edge * 1.1 + smoothstep(0.55, 0.75, nb) * smoothstep(0.5, 0.3, na) * 0.6 * bare + smoothstep(0.12, 0.4, wet) * (1.0 - smoothstep(0.65, 0.92, wet)) * (0.6 + 0.5 * nb) + camp * 0.35
	w[5] = path * (vil * 1.8 + smoothstep(0.62, 0.8, nb) * 0.9) * (1.0 - smoothstep(1.2, 2.0, road_d) * 0.5)
	w[6] = smoothstep(0.15, 0.45, slope) * 1.6 + cliff * 0.45 + smoothstep(0.78, 0.92, na) * 0.35
	w[7] = dry * 0.95 * (1.0 - path) * (1.0 - cliff * 0.6)
	w[8] = sparse * 0.95 * (1.0 - path)
	var sum: float = 0.0
	for k: int in 9:
		w[k] = w[k] * w[k]
		sum += w[k]
	for k: int in 9:
		w[k] /= maxf(sum, 0.0001)
	return w
