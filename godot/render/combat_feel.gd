class_name CombatFeel
extends RefCounted
## Combat feel (Aşama 23.9; render / animation only — reads sim events, never writes the sim, tick timing unchanged):
## hit-stop (the golem's and enemies' animation clocks pause for a few frames when the golem lands a hit), camera
## shake (Settings toggle shake_on), and per-enemy hit reactions (stagger along the hit direction, knockdown on a
## crit, crumple on death). Values: data/art/feel.json.

static var cfg: Dictionary = {}
static var shake_on: bool = true
static var _stop: float = 0.0
static var _shake_t: float = 0.0
static var _shake_amp: float = 0.0
static var _shake_seed: float = 0.0
## enemy id -> [dir_x, dir_z, age s, heavy (crit)]
static var react: Dictionary = {}


static func setup() -> void:
	cfg = Data.json("art/feel")
	_stop = 0.0
	_shake_t = 0.0
	react.clear()


static func on_events(events: Array[Dictionary], player_id: int) -> void:
	if cfg.is_empty():
		return
	for ev: Dictionary in events:
		var t: String = ev["type"]
		if t == "damage":
			var crit: bool = bool(ev.get("crit", false))
			var src: int = int(ev.get("source", -1))
			var tgt: int = int(ev["target"])
			if src == player_id and tgt != player_id:
				_stop = maxf(_stop, float(cfg["hitstopCritMs" if crit else "hitstopMs"]) / 1000.0)
				kick(float(cfg["shake"]["crit" if crit else "hit"]))
				var p: SimEntity = Sim.world.get_entity(src)
				var dx: float = float(ev["x"]) - (p.x if p != null else float(ev["x"]))
				var dz: float = float(ev["z"]) - (p.z if p != null else float(ev["z"]) - 1.0)
				var l: float = maxf(0.001, sqrt(dx * dx + dz * dz))
				react[tgt] = [dx / l, dz / l, 0.0, crit]
			elif tgt == player_id:
				kick(float(cfg["shake"]["hurt"]))
		elif t == "skill":
			kick(float(cfg["shake"]["skill"]))


static func kick(amp: float) -> void:
	if not shake_on:
		return
	_shake_amp = maxf(_shake_amp * maxf(0.0, _shake_t), amp)
	_shake_t = 1.0


## Animation dt for this frame (0 during hit-stop) and advance the timers with the real dt.
static func step(dt: float) -> float:
	if cfg.is_empty() or dt <= 0.0:
		return dt
	for id: int in react.keys():
		var r: Array = react[id]
		r[2] = float(r[2]) + dt
		if float(r[2]) > 1.2:
			react.erase(id)
	if _shake_t > 0.0:
		_shake_t = maxf(0.0, _shake_t - dt / float(cfg["shake"]["sec"]))
		_shake_seed += dt * 60.0
	if _stop > 0.0:
		_stop -= dt
		return 0.0
	return dt


static func hitstop_active() -> bool:
	return _stop > 0.0


## Camera offset (screen-ish shake, decays).
static func shake_offset() -> Vector3:
	if _shake_t <= 0.0 or not shake_on:
		return Vector3.ZERO
	var a: float = _shake_amp * _shake_t * _shake_t
	return Vector3(sin(_shake_seed * 1.7) * a, sin(_shake_seed * 2.3 + 1.0) * a * 0.6, cos(_shake_seed * 1.9) * a)


## Render-only offset / tilt / squash of an enemy this frame: [offset Vector3, tilt angle (rad, backward from the hit),
## tilt axis Vector3, scale Vector3].
static func enemy_pose(e: SimEntity) -> Array:
	var off: Vector3 = Vector3.ZERO
	var tilt: float = 0.0
	var axis: Vector3 = Vector3.RIGHT
	var sc: Vector3 = Vector3.ONE
	if cfg.is_empty():
		return [off, tilt, axis, sc]
	if e.dead_ticks > 0:
		var d: Dictionary = cfg["death"]
		var k: float = clampf(float(e.dead_ticks) / float(SimWorld.TICK_RATE) / float(d["crumple"]), 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		var spread: float = lerpf(1.0, float(d["spread"]), k)
		sc = Vector3(spread, lerpf(1.0, float(d["squash"]), k), spread)
		return [off, tilt, axis, sc]
	if react.has(e.id):
		var r: Array = react[e.id]
		var age: float = r[2]
		var dir: Vector3 = Vector3(float(r[0]), 0.0, float(r[1]))
		axis = Vector3(dir.z, 0.0, -dir.x)
		var st: Dictionary = cfg["stagger"]
		if bool(r[3]):
			var kd: Dictionary = cfg["knockdown"]
			var fall: float = float(kd["fall"])
			var lie: float = float(kd["lie"])
			var rise: float = float(kd["rise"])
			var f: float = 0.0
			if age < fall:
				f = age / fall
			elif age < fall + lie:
				f = 1.0
			else:
				f = 1.0 - clampf((age - fall - lie) / rise, 0.0, 1.0)
			tilt = f * 1.35
			off = dir * float(st["dist"]) * 1.6 * minf(1.0, age / fall)
		else:
			var u: float = clampf(age / float(st["sec"]), 0.0, 1.0)
			var bump: float = sin(u * PI) * (1.0 - u * 0.4)
			off = dir * float(st["dist"]) * bump
			tilt = float(st["tilt"]) * bump
	elif e.windup_ticks > 0:
		# Telegraph: lean back while winding up, snap forward at the strike.
		var k2: float = 1.0 - float(e.windup_ticks) / float(maxi(1, e.windup_total))
		var fwd: Vector3 = Vector3(sin(e.facing), 0.0, cos(e.facing))
		axis = Vector3(fwd.z, 0.0, -fwd.x)
		tilt = float(cfg["telegraph"]["lean"]) * sin(minf(1.0, k2 / 0.85) * PI * 0.5) * (1.0 if k2 < 0.85 else -0.6)
	return [off, tilt, axis, sc]


## Telegraph glow 0..1 (enemy winding up an attack).
static func telegraph(e: SimEntity) -> float:
	if cfg.is_empty() or e.windup_ticks <= 0 or e.dead_ticks > 0:
		return 0.0
	var k: float = 1.0 - float(e.windup_ticks) / float(maxi(1, e.windup_total))
	return float(cfg["telegraph"]["glow"]) * smoothstep(0.2, 0.9, k)
