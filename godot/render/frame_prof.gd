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


## Görev 20e (bench): the calling thread's [run ns, runqueue wait ns] from /proc/thread-self/schedstat (Linux /
## Android); empty when off or unreadable. Wall time - run - wait = blocked (lock, I/O, page fault, sleep).
static func sched() -> PackedInt64Array:
	if not on:
		return PackedInt64Array()
	var f: FileAccess = FileAccess.open("/proc/thread-self/schedstat", FileAccess.READ)
	if f == null:
		return PackedInt64Array()
	var p: PackedStringArray = f.get_line().split(" ", false)
	f.close()
	if p.size() < 2:
		return PackedInt64Array()
	return PackedInt64Array([p[0].to_int(), p[1].to_int()])


## Görev 20e (bench): add a thread's run / runqueue / blocked split since `s0` (taken with sched() at `t0`) under
## prefix_run / prefix_rq / prefix_blk (main thread only: `cur` is not locked).
static func add_sched(prefix: String, s0: PackedInt64Array, t0: int) -> void:
	var s1: PackedInt64Array = sched()
	if s0.size() < 2 or s1.size() < 2:
		return
	add_split(prefix, Time.get_ticks_usec() - t0, int((s1[0] - s0[0]) / 1000), int((s1[1] - s0[1]) / 1000))


static func add_split(prefix: String, wall_us: int, run_us: int, rq_us: int) -> void:
	if not on:
		return
	cur[prefix + "_run"] = int(cur.get(prefix + "_run", 0)) + run_us
	cur[prefix + "_rq"] = int(cur.get(prefix + "_rq", 0)) + rq_us
	cur[prefix + "_blk"] = int(cur.get(prefix + "_blk", 0)) + maxi(0, wall_us - run_us - rq_us)
