extends Node
## Görev 20h visual check (debug builds; tools/visual-check on PC through tools/pc-godot, on the tablet through
## bench_request): `--visual-check SPOTS OUTDIR` visits fixed spots of the running world in order, waits until the
## ground streaming around the golem has settled (or TIMEOUT s), saves the frame OUTDIR/<world>_<tier>_<spot>.png
## and checks it:
##   spawn / orin / far / camp: ground render state (every ring chunk has a mesh, the GPU ground window covers
##     SPLAT_SAFE m), ground pixels in the lower half (8 px blocks with texture, not one flat colour: the void /
##     sky colour is flat), the frame not empty / not one colour;
##   camp (the farthest camp: inside it): every live enemy within NEAR m of the golem is in the enemy view's draw list
##     and projects inside the screen = the sim count of near enemies;
##   map: the map window over the explored world is not empty.
## One line per spot `GOLEM_VISUAL {json}` (ok / fail + reasons), then `GOLEM_VISUAL_DONE ok|fail N` and quit
## (exit code 0 / 1). The golem is invulnerable (debug flag); the sim keeps running (camps wake as in play).

const TIMEOUT: float = 40.0
const MIN_WAIT: float = 2.0
const NEAR: float = 22.0
## Lower-half 8 px blocks that must show texture (not a flat colour).
const GROUND_MIN: float = 0.85

const VS := preload("res://debug/visual_stats.gd")

var main: Node
var spots: PackedStringArray = []
var out_dir: String = "user://visual"
var _i: int = -1
var _t: float = 0.0
var _phase: int = 0
var _fails: int = 0
var _at: Vector2 = Vector2.ZERO


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	Sim.world.debug_invulnerable = true
	var dl: Object = main.get("debug_label")
	if dl is CanvasItem:
		(dl as CanvasItem).visible = false
	_next()


func _world() -> String:
	return str(Sim.gen.world_def.get("id", "meadow"))


func _tier() -> String:
	return Graphics.TIERS[ArtDirector.tier]


func _spot_xz(spot: String) -> Vector2:
	var wd: Dictionary = Sim.gen.world_def
	match spot:
		"spawn":
			return Vector2(float(Sim.gen.spawn["x"]), float(Sim.gen.spawn["z"]))
		"orin":
			var v: Dictionary = wd["village"]
			return Vector2(float(v["x"]) + 6.0, float(v["z"]) + 6.0)
		"far":
			var h: float = float(Sim.gen.half_size)
			return Vector2(-0.6 * h, 0.6 * h)
		"camp":
			var best: SimWorld.CampState = null
			for c: SimWorld.CampState in Sim.world.camps:
				if best == null or Vector2(c.x, c.z).length() > Vector2(best.x, best.z).length():
					best = c
			if best != null:
				return Vector2(best.x + 2.0, best.z + 4.0)
	return Vector2(float(Sim.gen.spawn["x"]), float(Sim.gen.spawn["z"]))


func _next() -> void:
	_i += 1
	_t = 0.0
	_phase = 0
	if _i >= spots.size():
		print("GOLEM_VISUAL_DONE %s %d" % ["ok" if _fails == 0 else "fail", _fails])
		get_tree().quit(0 if _fails == 0 else 1)
		return
	var spot: String = spots[_i]
	var gu: Object = main.get("game_ui")
	if spot == "map":
		if gu != null:
			gu.call("open", "map")
		return
	if gu != null and bool(gu.call("is_open")):
		gu.call("close")
	var xz: Vector2 = _spot_xz(spot)
	var p: SimEntity = Sim.player()
	var at: PackedFloat64Array = Sim.world.nearest_dry(xz.x, xz.y, p.radius)
	if at.size() == 2:
		xz = Vector2(at[0], at[1])
	p.x = xz.x
	p.z = xz.y
	p.prev_x = p.x
	p.prev_z = p.z
	p.hp = p.max_hp
	_at = xz


func _process(dt: float) -> void:
	if _i < 0 or _i >= spots.size() or _phase != 0:
		return
	_t += dt
	var p: SimEntity = Sim.player()
	if p != null:
		p.hp = p.max_hp
	if _t < MIN_WAIT:
		return
	var spot: String = spots[_i]
	if spot != "map":
		var wv: WorldView = main.get("world_view")
		var gs: Dictionary = wv.ground_state(p.x, p.z)
		if not bool(gs["settled"]) and _t < TIMEOUT:
			return
		if spot == "camp" and _t < MIN_WAIT + 3.0:
			return
	_phase = 1
	_capture(spot)


func _capture(spot: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path: String = out_dir.path_join("%s_%s_%s.png" % [_world(), _tier(), spot])
	img.save_png(path)
	var r: Dictionary = {"world": _world(), "tier": _tier(), "spot": spot, "t": snappedf(_t, 0.1), "png": path}
	var why: PackedStringArray = []
	var st: Dictionary = VS.image_stats(img)
	r.merge(st)
	if float(st["std"]) < 0.02 or int(st["colors"]) < 16:
		why.append("empty or one-colour frame")
	if spot != "map":
		var p: SimEntity = Sim.player()
		var wv: WorldView = main.get("world_view")
		var gs: Dictionary = wv.ground_state(p.x, p.z)
		r["chunks"] = "%d/%d" % [int(gs["built"]), int(gs["want"])]
		r["splat_margin"] = snappedf(float(gs["splat_margin"]), 0.1)
		r["settled"] = gs["settled"]
		if int(gs["built"]) < int(gs["want"]):
			why.append("ground chunks missing %d/%d" % [int(gs["built"]), int(gs["want"])])
		if float(gs["splat_margin"]) >= 0.0 and float(gs["splat_margin"]) < WorldView.SPLAT_SAFE:
			why.append("ground window margin %.1f m" % float(gs["splat_margin"]))
		if float(st["ground"]) < GROUND_MIN:
			why.append("ground pixels %.2f < %.2f" % [float(st["ground"]), GROUND_MIN])
	if spot == "camp":
		var ec: Dictionary = enemy_counts(main.get("enemy_view"), get_viewport().get_camera_3d(), get_viewport().get_visible_rect())
		r.merge(ec)
		if int(ec["near"]) == 0:
			why.append("no live enemy near the golem in the camp")
		if int(ec["drawn"]) != int(ec["near"]):
			why.append("enemies drawn %d != sim near %d" % [int(ec["drawn"]), int(ec["near"])])
	r["ok"] = why.is_empty()
	r["why"] = ", ".join(why)
	if not why.is_empty():
		_fails += 1
	print("GOLEM_VISUAL " + JSON.stringify(r))
	_next()


## Sim enemies alive within NEAR m of the golem vs the ones the enemy view draws this frame inside the screen.
static func enemy_counts(view: EnemyView, cam: Camera3D, rect: Rect2) -> Dictionary:
	var p: SimEntity = Sim.player()
	var drawn_ids: Dictionary = {}
	for e: SimEntity in view._draw_list:
		drawn_ids[e.id] = true
	var near: int = 0
	var drawn: int = 0
	var offscreen: int = 0
	for eid: int in Sim.world.entities:
		var e: SimEntity = Sim.world.entities[eid]
		if e.kind != "enemy" or e.dead_ticks > 0 or e.hp <= 0.0:
			continue
		if Vector2(e.x - p.x, e.z - p.z).length() > NEAR:
			continue
		near += 1
		var pos: Vector3 = Vector3(e.x, e.y + 1.0, e.z)
		var on: bool = cam != null and not cam.is_position_behind(pos) and rect.has_point(cam.unproject_position(pos))
		if not on:
			offscreen += 1
		if drawn_ids.has(e.id) and on:
			drawn += 1
	return {"near": near, "drawn": drawn, "near_offscreen": offscreen}


