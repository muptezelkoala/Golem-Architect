class_name I32
extends RefCounted
## 32-bit integer helpers matching JavaScript semantics (Math.imul, |0, >>>0).
## GDScript int is 64-bit: values are kept as unsigned 32-bit (0..2^32-1) unless noted.

const MASK: int = 0xFFFFFFFF
const TWO32: float = 4294967296.0


## Math.imul(a, b) as an unsigned 32-bit result (no 64-bit overflow: split into 16-bit halves).
static func imul(a: int, b: int) -> int:
	a &= MASK
	b &= MASK
	var lo: int = (a & 0xFFFF) * b
	var hi: int = ((a >> 16) * b) & 0xFFFF
	return (lo + (hi << 16)) & MASK


## x | 0 -> signed int32.
static func to_i32(v: int) -> int:
	v &= MASK
	return v - 0x100000000 if v >= 0x80000000 else v


## JavaScript ToInt32 of a float (truncation toward zero, wrap mod 2^32), as unsigned.
static func f_to_u32(x: float) -> int:
	if is_nan(x) or is_inf(x):
		return 0
	var t: float = x
	t = floor(t) if t >= 0.0 else ceil(t)
	return int(fposmod(t, TWO32)) & MASK


## Math.round (half up toward +infinity), unlike GDScript round() (half away from zero).
static func js_round(v: float) -> float:
	return floor(v + 0.5)
