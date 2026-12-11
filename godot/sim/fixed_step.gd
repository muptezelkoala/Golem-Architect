class_name FixedStep
extends RefCounted
## Fixed 30 Hz simulation clock (port of src/game/GameLoop.ts): accumulator, max steps per frame
## (no spiral of death after a hitch), render interpolation factor alpha in [0, 1).

const TICK_RATE: int = 30
const DT: float = 1.0 / 30.0
const MAX_STEPS: int = 5
const MAX_FRAME_DT: float = 0.25

var acc: float = 0.0
## Ticks run by the last advance().
var steps: int = 0
## Interpolation factor for rendering (previous tick -> current tick).
var alpha: float = 0.0


## Feed one frame's real time; returns how many ticks to run now (the caller runs them).
func advance(frame_dt: float) -> int:
	var dt: float = minf(maxf(frame_dt, 0.0), MAX_FRAME_DT)
	acc += dt
	steps = 0
	while acc >= DT and steps < MAX_STEPS:
		acc -= DT
		steps += 1
	if steps == MAX_STEPS:
		acc = 0.0
	alpha = acc / DT
	return steps


func reset() -> void:
	acc = 0.0
	steps = 0
	alpha = 0.0
