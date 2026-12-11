class_name StickMath
extends RefCounted
## Stick (screen space, y up) -> world MoveDir for the isometric camera (port of TouchInput.update):
## same on-screen speed in every direction, direction quantized to π/64, magnitude to 0.01.

const ISO_PITCH_SIN: float = 0.5773502691896258
const INV_SQRT2: float = 0.7071067811865476
const ISO_SCREEN_SPEED: float = 0.8


static func to_world(jx: float, jy: float) -> PackedFloat64Array:
	var mag0: float = sqrt(jx * jx + jy * jy)
	var stick: float = minf(1.0, mag0)
	if stick <= 0.0:
		return PackedFloat64Array([0.0, 0.0])
	var sy: float = jy / ISO_PITCH_SIN
	var wx: float = (jx - sy) * INV_SQRT2
	var wz: float = (-jx - sy) * INV_SQRT2
	var k: float = (stick * ISO_SCREEN_SPEED) / mag0
	var x: float = wx * k
	var z: float = wz * k
	var mag: float = sqrt(x * x + z * z)
	var ang: float = I32.js_round(atan2(z, x) / (PI / 64.0)) * (PI / 64.0)
	var q: float = I32.js_round(mag * 100.0) / 100.0
	x = I32.js_round(cos(ang) * q * 1000.0) / 1000.0
	z = I32.js_round(sin(ang) * q * 1000.0) / 1000.0
	return PackedFloat64Array([x, z])
