extends Node
## Screenshot setup (Aşama 23.5 art test; debug builds, `--shot bridge|village|camp` in user://bench_request):
## places the golem at a fixed spot so every theme is shot from the same camera position.
##   bridge   start position (on the bridge)
##   village  village edge, camera side (+x +z of the village), village in view
##   camp     6 u south of the west camp; the golem swings slowly (camp fight), HP kept full
## Same debug teleport as debug/smoke_probe.gd (sets the golem's position once; no sim code changed).

var main: Node
var spot: String = "bridge"
var _t: float = 0.0


func _ready() -> void:
	var dl: Object = main.get("debug_label")
	if dl is CanvasItem:
		(dl as CanvasItem).visible = false
	var p: SimEntity = Sim.player()
	var at: PackedFloat64Array = PackedFloat64Array()
	if spot == "village":
		var v: Dictionary = Sim.gen.world_def["village"]
		var d: float = float(v["r"]) * 0.55
		at = Sim.world.nearest_dry(float(v["x"]) + d, float(v["z"]) + d, p.radius)
	elif spot == "camp":
		for c: SimWorld.CampState in Sim.world.camps:
			if c.id == "west":
				at = Sim.world.nearest_dry(c.x + 2.0, c.z + 6.0, p.radius)
	if at.size() == 2:
		p.x = at[0]
		p.z = at[1]
		p.prev_x = p.x
		p.prev_z = p.z


func _process(dt: float) -> void:
	if spot != "camp":
		return
	_t += dt
	var p: SimEntity = Sim.player()
	p.hp = p.max_hp
	# Slow swings (one per 1.6 s) so the camp is still fighting when the shot is taken.
	if _t >= 1.6 and p.windup_ticks == 0 and p.cooldown_ticks == 0:
		_t = 0.0
		Sim.attack()
