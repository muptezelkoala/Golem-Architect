class_name AutoScale
extends Node
## Görev 07 dynamic 3D resolution (render only): the measured GPU time of the viewport, averaged over WINDOW s, keeps
## under the quality's gpuBudget (view.json): above it the 3D scale steps down (toward the budget, 0.05 grid, not
## below scaleMin), well under it one step back up toward the quality scale. COOLDOWN s between changes (each change
## reallocates the 3D buffers once). The UI always draws at full resolution.

const WINDOW: float = 1.0
const COOLDOWN: float = 3.0
const STEP: float = 0.05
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


func _ready() -> void:
	changes = 0
	min_used = get_viewport().scaling_3d_scale
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _process(delta: float) -> void:
	var vp: Viewport = get_viewport()
	var g: float = RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid())
	_cool -= delta
	if g <= 0.0:
		return
	_acc += g
	_n += 1
	_t += delta
	if _t < WINDOW:
		return
	var avg: float = _acc / float(_n)
	_acc = 0.0
	_n = 0
	_t = 0.0
	if _cool > 0.0:
		return
	var s: float = vp.scaling_3d_scale
	var ns: float = s
	if avg > budget * 1.08:
		ns = clampf(snappedf(s * sqrt(budget / avg), STEP), scale_min, s - STEP)
	elif avg < budget * 0.65:
		ns = minf(scale_max, s + STEP)
	ns = clampf(ns, scale_min, scale_max)
	if absf(ns - s) > 0.001:
		vp.scaling_3d_scale = ns
		changes += 1
		min_used = minf(min_used, ns)
		_cool = COOLDOWN
