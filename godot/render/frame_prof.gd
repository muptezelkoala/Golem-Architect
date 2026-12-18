class_name FrameProf
extends RefCounted
## Görev 12 (bench only): main-thread cost per item within the current frame, in microseconds. Off (normal play):
## callers check `on` once and skip the clock. lap(key, t0) adds now - t0 to key and returns now (next item's t0).

static var on: bool = false
static var cur: Dictionary = {}


static func now() -> int:
	return Time.get_ticks_usec() if on else 0


static func lap(key: String, t0: int) -> int:
	if not on:
		return 0
	var t: int = Time.get_ticks_usec()
	cur[key] = int(cur.get(key, 0)) + (t - t0)
	return t


## This frame's items (usec) and a fresh table for the next frame.
static func take() -> Dictionary:
	var d: Dictionary = cur
	cur = {}
	return d
