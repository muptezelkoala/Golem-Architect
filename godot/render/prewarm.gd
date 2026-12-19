class_name Prewarm
extends Node
## Shader / pipeline pre-warm (Aşama 23.8; walkthrough root cause: the first frames and the first view of the
## village stalled 120–150 ms on pipeline compilation). Behind the loading screen (ui/load_screen.gd, Görev 20i) the
## camera visits the key spots for FRAMES frames each with their chunks built at once, fire lights and one burst of
## every effect, so every material / light / particle variant is drawn once before the player gets control. main.gd
## reads focus() while active; the sim does not run (Sim.paused) until done. Bench / walkthrough timing starts after
## it (done_ms). When done it hands over to `after` (Görev 20i AutoTier) or closes the loading screen.

const FRAMES: int = 3
const HOLD_LAST: int = 20
## Görev 20i: spots farther than this from the start are not visited.
const NEAR_M: float = 120.0
const SPOT_TIMEOUT_MS: int = 20000
## Görev 20i: loading-bar span of the pre-warm (main.gd's stages fill the bar before it).
const BAR_FROM: float = 0.75
const BAR_TO: float = 0.95

var spots: Array[Vector3] = []
var done_ms: int = -1
## Görev 20i: called once when the pre-warm is done (Callable() = close the loading screen, resume the sim).
var after: Callable = Callable()
var _i: int = 0
var _f: int = 0
var _was_paused: bool = false
var _t_spot: int = 0


func _init(p_spots: Array[Vector3], was_paused: bool = false) -> void:
	spots = p_spots
	_was_paused = was_paused


func _ready() -> void:
	Sim.paused = true
	_t_spot = Time.get_ticks_msec()


func active() -> bool:
	return done_ms < 0


## Camera / chunk / light focus this frame (null = the golem).
func focus() -> Vector3:
	return spots[mini(_i, spots.size() - 1)]


## Görev 20i spots: the nearest camp and the village within NEAR_M of the start (their props, fire lights and enemies
## are the variants the start view lacks; far first, so the start ring is not rebuilt), then the start held HOLD_LAST
## frames. Far camps draw the same materials.
static func pick_spots(start: Vector3, village: Dictionary, camps: Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var v: Vector3 = Vector3(float(village.get("x", start.x)), 0.0, float(village.get("z", start.z)))
	var best: float = NEAR_M
	var camp: Vector3 = Vector3.INF
	for c: Variant in camps:
		var cp: Vector3 = Vector3(float(c.get("x")), 0.0, float(c.get("z")))
		# the village raiders camp sits in the village (already a spot): the nearest real camp
		if cp.distance_to(start) <= best and cp.distance_to(v) > 30.0:
			best = cp.distance_to(start)
			camp = cp
	if camp != Vector3.INF:
		out.append(camp)
	if v.distance_to(start) <= NEAR_M:
		out.append(v)
	out.append(start)
	return out


## Called once per frame by main.gd after the views synced; ready = the spot's chunks / decor are built (Görev 20i:
## frames count only then; a spot that never completes moves on after SPOT_TIMEOUT_MS). True on the first counted
## frame at a new spot.
func step(spot_ready: bool = true) -> bool:
	if not active():
		return false
	if not spot_ready and Time.get_ticks_msec() - _t_spot < SPOT_TIMEOUT_MS:
		return false
	var first: bool = _f == 0
	_f += 1
	# Aşama 31.1: the last spot (the start) is held HOLD_LAST frames: late pipelines (mist, new particle kinds, the
	# full light set) compile behind the panel, not in the first second of play.
	if _f >= (HOLD_LAST if _i == spots.size() - 1 else FRAMES):
		var now: int = Time.get_ticks_msec()
		print("GOLEM_LOAD warm_spot=%d at=%d,%d ms=%d" % [_i, roundi(spots[_i].x), roundi(spots[_i].z), now - _t_spot])
		_t_spot = now
		_f = 0
		_i += 1
		LoadScreen.progress(lerpf(BAR_FROM, BAR_TO, float(_i) / float(spots.size())))
		if _i >= spots.size():
			done_ms = Time.get_ticks_msec()
			print("GOLEM prewarm done: %d spots, %d ms since start" % [spots.size(), done_ms])
			if after.is_valid():
				after.call(_was_paused)
			else:
				Sim.paused = _was_paused
				LoadScreen.close()
			queue_free()
	return first


## Görev 20i: the current spot is the last one (the start: its full ring is waited for, earlier spots only the view).
func at_last() -> bool:
	return _i >= spots.size() - 1
