extends Node
## Screenshot setup (Aşama 23.5 art test; debug builds, `--shot bridge|village|camp` in user://bench_request):
## places the golem at a fixed spot so every theme is shot from the same camera position.
##   bridge   start position (on the bridge)
##   village  village edge, camera side (+x +z of the village), village in view
##   road     close-up of a road (texture check), trail = nature road, normal zoom
##   camp     6 u south of the west camp; the golem swings slowly (camp fight), HP kept full
##   face     golem close-up at the bridge spawn, turned toward the camera (Aşama 23.8 stone face)
## --fx groundSlam|stoneDust|headbutt|quake|hit|death (Aşama 23.7, with camp): level 15, the effect is triggered
## at 5 s and the frame is frozen (Sim.paused: render dt 0 stops effect time) shortly after its event, so the
## screenshot shows the effect mid-flight.
## Same debug teleport as debug/smoke_probe.gd (sets the golem's position once; no sim code changed).

var main: Node
var spot: String = "bridge"
var fx: String = ""
var _t: float = 0.0
var _fx_t: float = 0.0
var _fired: bool = false
var _freeze_in: float = -1.0
const FX_SLOT: Dictionary = {"groundSlam": 0, "stoneDust": 1, "headbutt": 2, "quake": 3}
const FX_DELAY: Dictionary = {"groundSlam": 0.2, "stoneDust": 1.2, "headbutt": 0.1, "quake": 0.55, "hit": 0.06, "death": 0.35}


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
	elif spot == "road" or spot == "trail":
		at = road_point(Sim.gen, 45.0 if spot == "road" else 25.0)
	elif spot == "falls" and not Sim.gen.terrain.falls.is_empty():
		var f: PackedFloat64Array = Sim.gen.terrain.falls[0]
		at = Sim.world.nearest_dry(f[3] - 14.0, f[4] + 8.0, p.radius)
	elif spot.begins_with("at:"):
		var xz: PackedStringArray = spot.substr(3).split(",")
		at = Sim.world.nearest_dry(xz[0].to_float(), xz[1].to_float(), p.radius)
	elif spot == "camp":
		for c: SimWorld.CampState in Sim.world.camps:
			if c.id == "west":
				at = Sim.world.nearest_dry(c.x + 2.0, c.z + 6.0, p.radius)
	# Görev 08 (H6): a shot never ends in a death + respawn at the bridge (invaded village: the golem stands among the
	# raiders); same debug flag as --invulnerable (pc-shot)
	Sim.world.debug_invulnerable = true
	if at.size() == 2:
		p.x = at[0]
		p.z = at[1]
		p.prev_x = p.x
		p.prev_z = p.z
	if spot == "face":
		p.facing = PI * 0.25
		p.prev_facing = p.facing
	if fx != "":
		p.level = 15
		p.facing = PI
		p.prev_facing = PI
		Sim.ticked.connect(_on_ticked)


## First road point (path mask > 0.75) on a fixed 3 u grid at least min_d from the village and the spawn.
static func road_point(gen: WorldGen, min_d: float) -> PackedFloat64Array:
	var v: Dictionary = gen.world_def["village"]
	var h: float = gen.half_size - 20.0
	var z: float = -h
	while z <= h:
		var x: float = -h
		while x <= h:
			gen.terrain.sample(x, z)
			if gen.terrain.out_path > 0.75 and gen.terrain.out_wet < 0.05:
				var dv: float = Vector2(x - float(v["x"]), z - float(v["z"])).length()
				var ds: float = Vector2(x - float(gen.spawn["x"]), z - float(gen.spawn["z"])).length()
				if dv > min_d and ds > 30.0:
					return PackedFloat64Array([x, z])
			x += 3.0
		z += 3.0
	return PackedFloat64Array()


func _process(dt: float) -> void:
	if spot == "road":
		# Close-up for the road texture (before/after); golem moved 3 u aside so the road is in the middle.
		(main.get("camera") as IsoCamera).debug_zoom = 0.38
	if spot == "face":
		var cam: IsoCamera = main.get("camera")
		cam.debug_zoom = 0.23
		cam.v_offset = 0.55
		var pl: SimEntity = Sim.player()
		pl.facing = PI * 0.25
		pl.prev_facing = pl.facing
	if spot == "talk":
		_t += dt
		if _t > 2.5 and not main.get("game_ui").is_open() and _t < 4.0:
			_t = 5.0
			main.call("_on_interact")
		return
	# Görev 20a: --shot map = the world map window (settlement / tier / meeting markers) on the device.
	if spot == "map":
		_t += dt
		if _t > 2.5 and _t < 4.0:
			_t = 5.0
			main.get("game_ui").call("open", "map")
		return
	if spot != "camp":
		return
	if fx != "":
		_fx_step(dt)
		return
	_t += dt
	var p: SimEntity = Sim.player()
	p.hp = p.max_hp
	# Slow swings (one per 1.6 s) so the camp is still fighting when the shot is taken.
	if _t >= 1.6 and p.windup_ticks == 0 and p.cooldown_ticks == 0:
		_t = 0.0
		Sim.attack()


func _fx_step(dt: float) -> void:
	var p: SimEntity = Sim.player()
	p.hp = p.max_hp
	_fx_t += dt
	if _freeze_in >= 0.0:
		_freeze_in -= dt
		if _freeze_in < 0.0:
			Sim.paused = true
		return
	if _fired or _fx_t < 5.0:
		return
	_fired = true
	if FX_SLOT.has(fx):
		Sim.use_skill(int(FX_SLOT[fx]))
	else:
		if fx == "death":
			# Weaken the nearest enemy so the next swing kills it.
			var best: SimEntity = null
			for e: SimEntity in Sim.world.entities.values():
				if e.kind == "enemy" and e.dead_ticks == 0 and (best == null or absf(e.x - p.x) + absf(e.z - p.z) < absf(best.x - p.x) + absf(best.z - p.z)):
					best = e
			if best != null:
				best.hp = 1.0
		Sim.attack()


func _on_ticked(events: Array[Dictionary]) -> void:
	if not _fired or _freeze_in >= 0.0 or Sim.paused:
		return
	for ev: Dictionary in events:
		var t: String = ev["type"]
		var hit: bool = (fx == "hit" and t == "damage" and int(ev["target"]) != Sim.player_id) or (fx == "death" and t == "death" and int(ev["id"]) != Sim.player_id) or (FX_SLOT.has(fx) and t == "skill")
		if hit:
			_freeze_in = float(FX_DELAY.get(fx, 0.2))
			return
