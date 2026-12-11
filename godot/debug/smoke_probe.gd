extends Node
## Device smoke probe (debug builds, `--smoke` in user://bench_request): every 0.5 s prints one
## `GOLEM_SMOKE {json}` line: golem position, dodges, touch event counts, and the control rects in
## screen pixels (what `adb shell input` uses). tools/device-smoke reads these lines.

var main: Node
var _acc: float = 0.0
var _t: float = 0.0


func _process(delta: float) -> void:
	_acc += delta
	_t += delta
	if _acc < 0.5:
		return
	_acc = 0.0
	var c: TouchControls = main.get("controls")
	var p: SimEntity = Sim.player()
	var vp: Viewport = get_viewport()
	var xf: Transform2D = vp.get_final_transform() * c.get_global_transform_with_canvas()
	var win: Vector2i = DisplayServer.window_get_position()
	var info: Dictionary = {
		"t": snappedf(_t, 0.01),
		"x": p.x, "z": p.z, "dodges": Sim.dodge_count,
		"touch": c.touch_events, "drag": c.drag_events,
		"stick": [c.stick.x, c.stick.y],
		"visible": c.is_visible_in_tree(),
		"size": [c.size.x, c.size.y],
		"vp": [vp.get_visible_rect().size.x, vp.get_visible_rect().size.y],
		"win_pos": [win.x, win.y],
		"win_size": [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
		"screen": [DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y],
		"joy": _rect(xf, c.joystick_rect(), win),
		"dodge": _rect(xf, c.dodge_rect(), win),
	}
	print("GOLEM_SMOKE ", JSON.stringify(info))


## Control-local rect -> screen pixels [x, y, w, h].
func _rect(xf: Transform2D, r: Rect2, win: Vector2i) -> Array[float]:
	var a: Vector2 = xf * r.position + Vector2(win)
	var b: Vector2 = xf * r.end + Vector2(win)
	return [roundf(a.x), roundf(a.y), roundf(b.x - a.x), roundf(b.y - a.y)]
