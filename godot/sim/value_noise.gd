class_name ValueNoise
extends RefCounted
## Deterministic integer-hash value noise, bit-exact with src/world/noise.ts.


static func hash2(x: int, y: int, seed: int) -> int:
	var h: int = (I32.imul(x, 374761393) + I32.imul(y, 668265263) + I32.imul(seed, 1442695041)) & I32.MASK
	h = I32.imul(h ^ (h >> 13), 1274126177)
	h ^= h >> 16
	return h & I32.MASK


static func hash2f(x: int, y: int, seed: int) -> float:
	return float(hash2(x, y, seed)) / I32.TWO32


static func _fade(t: float) -> float:
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


## Smooth value noise in [0,1).
static func noise2(x: float, y: float, seed: int = 0) -> float:
	var ix: int = floori(x)
	var iy: int = floori(y)
	var fx: float = _fade(x - float(ix))
	var fy: float = _fade(y - float(iy))
	var a: float = hash2f(ix, iy, seed)
	var b: float = hash2f(ix + 1, iy, seed)
	var c: float = hash2f(ix, iy + 1, seed)
	var d: float = hash2f(ix + 1, iy + 1, seed)
	return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy


static func smoothstep_js(e0: float, e1: float, x: float) -> float:
	var t: float = minf(1.0, maxf(0.0, (x - e0) / (e1 - e0)))
	return t * t * (3.0 - 2.0 * t)
