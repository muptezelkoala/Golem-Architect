class_name Rng
extends RefCounted
## Seeded PRNG (mulberry32), bit-exact with src/sim/rng.ts. The simulation must never use randf()/randi().

## Signed 32-bit state, same value as the TS `state` (save compatible).
var state: int = 0


func _init(seed: int = 1) -> void:
	state = I32.to_i32(seed)


## Raw 32-bit output (unsigned); next() = next_u32() / 2^32.
func next_u32() -> int:
	var s: int = (state + 0x6D2B79F5) & I32.MASK
	state = I32.to_i32(s)
	var t: int = s
	t = I32.imul(t ^ (t >> 15), t | 1)
	t = (t ^ ((t + I32.imul(t ^ (t >> 7), t | 61)) & I32.MASK)) & I32.MASK
	return (t ^ (t >> 14)) & I32.MASK


func next() -> float:
	return float(next_u32()) / I32.TWO32


func range_f(lo: float, hi: float) -> float:
	return lo + (hi - lo) * next()
