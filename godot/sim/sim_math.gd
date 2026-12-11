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


## Math.hypot exactly as V8 computes it (max scaling + Kahan sum), so distances match TS bit for bit.
static func hypot(x: float, z: float) -> float:
	var ax: float = absf(x)
	var az: float = absf(z)
	var mx: float = maxf(ax, az)
	if mx == 0.0:
		return 0.0
	if is_inf(mx):
		return INF
	# Kahan sum of (x/max)² + (z/max)², unrolled (no array allocation on the hot path).
	var n: float = ax / mx
	var sum: float = n * n
	var comp: float = (sum - 0.0) - n * n
	n = az / mx
	var summand: float = n * n - comp
	var prelim: float = sum + summand
	return sqrt(prelim) * mx
