extends Node
## PC screenshot + FPS (Windows dev, debug builds only): `--capture OUT.png [SEC]` on the command line
## (tools/art/pc-shot). Waits SEC seconds (default 10; shot spot / pre-warm settle), averages FPS over the
## last 4 s, saves the viewport image, prints "GOLEM_CAPTURE <path> fps=<avg> min=<worst> ... gpu=<ms>" and quits
## (Aşama 32.2: gpu = mean measured GPU render time of the viewport over the same window).
## Render read-only: no sim code, no game state is touched. PC FPS never stands in for device FPS.

var out_path: String = ""
var wait_s: float = 10.0
var _t: float = 0.0
var _frames: int = 0
var _acc: float = 0.0
var _worst: float = 0.0
var _gpu: float = 0.0
var _gpu_n: int = 0
# Aşama 32.3a: CPU frame time (measured viewport CPU render time + process), 1 % low, draw calls, primitives
var _dts: PackedFloat32Array = PackedFloat32Array()
var _cpu: float = 0.0
var _dc: int = 0
var _prims: int = 0


func _ready() -> void:
	# --capture-novsync: uncapped PC frame rate (GPU headroom); the image is the same.
	if "--capture-novsync" in OS.get_cmdline_user_args():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	# --capture-overdraw: Godot overdraw view (additive, brighter = more layers; Aşama 32.3a transparent cover cost)
	if "--capture-overdraw" in OS.get_cmdline_user_args():
		get_viewport().debug_draw = Viewport.DEBUG_DRAW_OVERDRAW


func _process(dt: float) -> void:
	_t += dt
	if _t >= wait_s - 4.0:
		_frames += 1
		_acc += dt
		_worst = maxf(_worst, dt)
		var g: float = RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
		if g > 0.0:
			_gpu += g
			_gpu_n += 1
		_dts.append(dt)
		_cpu += RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_dc = maxi(_dc, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		_prims = maxi(_prims, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)))
	if _t < wait_s:
		return
	set_process(false)
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var err: Error = img.save_png(out_path)
	var fps: float = float(_frames) / maxf(_acc, 0.001)
	var sorted: PackedFloat32Array = _dts.duplicate()
	sorted.sort()
	var n1: int = maxi(1, sorted.size() / 100)
	var worst1: float = 0.0
	for i: int in n1:
		worst1 += sorted[sorted.size() - 1 - i]
	worst1 /= float(n1)
	print("GOLEM_CAPTURE %s fps=%.1f min=%.1f size=%dx%d err=%d gpu=%.2f cpu=%.2f low1=%.1f dc=%d prims=%d tex_mb=%.1f vmem_mb=%.1f" % [out_path, fps, 1.0 / maxf(_worst, 0.001), img.get_width(), img.get_height(), err, _gpu / maxf(float(_gpu_n), 1.0),
		_cpu / maxf(float(_frames), 1.0), 1.0 / maxf(worst1, 0.001), _dc, _prims,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	get_tree().quit()
