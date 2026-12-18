class_name AutoScale
extends Node
## Görev 07 dynamic 3D resolution (render only): the measured GPU time of the viewport, averaged over WINDOW s, keeps
## under the quality's gpuBudget (view.json): above it the 3D scale steps down (toward the budget, 0.05 grid, not
## below scaleMin), well under it one step back up toward the quality scale. COOLDOWN s between changes (each change
## reallocates the 3D buffers once). The UI always draws at full resolution.

const WINDOW: float = 1.0
const COOLDOWN: float = 4.0
## Görev 09: windows in a row under the low mark before a step up (each change reallocates the 3D buffers: no flapping)
const UP_WINDOWS: int = 3
const STEP: float = 0.05
## Görev 11: the first WARMUP s of play (sim running) settle fast: WARM_COOLDOWN between changes and one window over
## the budget is enough to step down (route data: at COOLDOWN the High descent 0.75 -> 0.49 took ~16 s, the first
## road ran ~4 ms over budget). Same scale range and budget; only how soon it gets there.
const WARMUP: float = 12.0
const WARM_COOLDOWN: float = 1.0
## Changes so far and the lowest scale used (walkthrough result).
static var changes: int = 0
static var min_used: float = 1.0

var scale_max: float = 0.7
var scale_min: float = 0.5
var budget: float = 14.0
var _acc: float = 0.0
var _n: int = 0
var _t: float = 0.0
var _cool: float = COOLDOWN
var _high_run: int = 0
var _low_run: int = 0
var _age: float = 0.0


func _ready() -> void:
	changes = 0
	min_used = get_viewport().scaling_3d_scale
	_cool = WARM_COOLDOWN
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _process(delta: float) -> void:
	var vp: Viewport = get_viewport()
	var g: float = RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
	_cool -= delta
	if not Sim.paused:
		_age += delta
	if g <= 0.0:
		return
	_acc += minf(g, budget * 4.0) # Bound isolated compilation / upload stalls.
	_n += 1
	_t += delta
	# A sustained >2x overload can consume most of the worst percentile
	# in one window. React early only after enough frames and the normal cooldown.
	if _t < WINDOW and not severe_load(_t, _n, _acc):
		return
	var avg: float = _acc / float(_n)
	_acc = 0.0
	_n = 0
	_t = 0.0
	if _cool > 0.0:
		return
	var s: float = vp.scaling_3d_scale
	var ns: float = next_scale(s, avg)
	if absf(ns - s) > 0.001:
		vp.scaling_3d_scale = ns
		changes += 1
		min_used = minf(min_used, ns)
		_cool = WARM_COOLDOWN if warming() else COOLDOWN
		_high_run = 0
		_low_run = 0


func severe_load(seconds: float, samples: int, total_ms: float) -> bool:
	return _cool <= 0.0 and seconds >= 0.4 and samples >= 8 and total_ms >= 2.0 * budget * float(samples)


func next_scale(s: float, avg: float) -> float:
	var ns: float = s
	_low_run = _low_run + 1 if avg < budget * 0.65 else 0
	_high_run = _high_run + 1 if avg > budget * 1.08 else 0
	if _high_run >= (1 if warming() else 2) or avg > budget * 1.35:
		ns = clampf(snappedf(s * sqrt(budget / avg), STEP), scale_min, maxf(scale_min, s - STEP))
	elif _low_run >= UP_WINDOWS:
		ns = minf(scale_max, s + STEP)
		_low_run = 0
	return clampf(ns, scale_min, scale_max)


func warming() -> bool:
	return _age < WARMUP
