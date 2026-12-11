class_name SimMath
extends RefCounted
## src/sim/math.ts helpers (float64; never Vector2/Vector3 in the sim: those are float32).


## Round to 1e-4 (Math.round semantics) so state stays stable when serialized.
static func quantize(v: float) -> float:
	return I32.js_round(v * 10000.0) / 10000.0


static func angle_delta(from: float, to: float) -> float:
	var d: float = fmod(to - from, PI * 2.0)
	if d > PI:
		d -= PI * 2.0
	if d < -PI:
		d += PI * 2.0
	return d


static func hyp(x: float, z: float) -> float:
	return sqrt(x * x + z * z)
