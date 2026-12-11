class_name FxTimer
extends RefCounted
## Render-side effect countdown (hit flash, pulses). A frame with dt = 0 (paused: dialog / window / pause menu)
## RESETS the timer instead of freezing it: the TS "pink golem" bug was a flash frozen at full strength
## while paused (Aşama 20, render/golem/hitFlash.ts).

var duration: float = 0.2
var left: float = 0.0


func _init(p_duration: float = 0.2) -> void:
	duration = p_duration


func trigger() -> void:
	left = duration


## Advance by a render frame; returns the strength 0..1.
func update(dt: float) -> float:
	if dt <= 0.0:
		left = 0.0
		return 0.0
	left = maxf(0.0, left - dt)
	return left / duration if duration > 0.0 else 0.0


func active() -> bool:
	return left > 0.0
