class_name AutoTier
extends Node
## Görev 20i automatic graphics tier (the tier VALUES are untouched, user decision; only which tier is picked). Runs
## once, behind the loading screen, after the pre-warm of a normal start while no tier was chosen yet (first start,
## settings from before Görev 20i, or Settings → Auto-detect): the start view is drawn for warmSec + sampleSec at the
## tier the world was built with, the median GPU frame time is scaled to each tier by graphics.json autoDetect.cost
## and the highest tier whose GPU time holds ~30 FPS (targetMs) is picked. No GPU timing (or too few samples) = Low.
## The choice is stored (Settings.gfx_auto = true, never measured again); a different tier rebuilds the world once.

var was_paused: bool = false
## The world being measured is a fresh new game (rebuilt as a new game, the opening story kept).
var new_game: bool = false
var built_tier: int = 1
var _t: float = 0.0
var _samples: PackedFloat32Array = []
var _cfg: Dictionary = {}
var _vp: RID


static func cfg() -> Dictionary:
	return Graphics.cfg().get("autoDetect", {})


## Pure choice (tests): gpu_ms measured at built_tier -> tier 0..2. gpu_ms <= 0 = no measurement = Low.
static func choose(gpu_ms: float, p_built: int, c: Dictionary) -> int:
	if gpu_ms <= 0.0:
		return 0
	var cost: Dictionary = c.get("cost", {})
	var target: float = float(c.get("targetMs", 34.5))
	var base: float = float(cost.get(Graphics.TIERS[Graphics.clamp_tier(p_built)], 1.0))
	var best: int = 0
	for t: int in Graphics.TIERS.size():
		var predicted: float = gpu_ms * float(cost.get(Graphics.TIERS[t], 1.0)) / maxf(0.001, base)
		if predicted <= target:
			best = t
	return best


static func median(v: PackedFloat32Array) -> float:
	if v.is_empty():
		return 0.0
	var s: PackedFloat32Array = v.duplicate()
	s.sort()
	return s[s.size() / 2]


func _ready() -> void:
	_cfg = cfg()
	Sim.paused = true
	LoadScreen.stage("load.detect", 0.95)
	_vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)


func _process(dt: float) -> void:
	_t += dt
	var warm: float = float(_cfg.get("warmSec", 1.0))
	var total: float = warm + float(_cfg.get("sampleSec", 5.0))
	if _t > warm:
		var g: float = RenderingServer.viewport_get_measured_render_time_gpu(_vp)
		if g > 0.0:
			_samples.append(g)
	LoadScreen.progress(lerpf(0.95, 1.0, clampf(_t / total, 0.0, 1.0)))
	if _t < total:
		return
	set_process(false)
	var enough: bool = _samples.size() >= int(_cfg.get("minSamples", 30))
	var ms: float = median(_samples) if enough else 0.0
	var tier: int = choose(ms, built_tier, _cfg)
	print("GOLEM_AUTOTIER gpu_ms=%.2f samples=%d built=%s chosen=%s" % [ms, _samples.size(), Graphics.TIERS[built_tier], Graphics.TIERS[tier]])
	Settings.set_tier(tier)
	Settings.gfx_auto = true
	Settings.apply()
	if tier != built_tier:
		# one rebuild at the chosen tier (the loading screen stays up through the reload)
		if new_game:
			GameUi.restart(get_tree(), "", false)
		elif SettingsWindow.reload_world(get_tree()) == OK:
			pass
		queue_free()
		return
	Sim.paused = was_paused
	LoadScreen.close()
	queue_free()
