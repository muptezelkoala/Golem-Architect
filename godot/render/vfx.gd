class_name VfxView
extends Node3D
## Effect particles (Aşama 23.7; render only, reads sim events / world state, never writes them). Two pooled ring
## buffers (MultiMesh, fixed capacity): additive (sparks, flames, embers, glow, shafts, motes, shock rings) and alpha
## (smoke, dust, bone dust, chips, cracks, scorch, fog panels) = at most 2 draw calls. Particles move on the GPU
## (render/shaders/vfx_common.gdshaderinc): the CPU writes one slot when a particle is born, nothing per frame.
## Sprites: assets/gen/tex/vfx_atlas.png (tools/art/make_vfx.gd). Effect parameters: data/art/vfx.json.
## Effect time runs on render dt (frozen while paused).

const CELL_DOT: int = 0
const CELL_SPARK: int = 1
const CELL_SMOKE: int = 2
const CELL_DUST: int = 3
const CELL_FLAME: int = 4
const CELL_RING: int = 5
const CELL_CRACKS: int = 6
const CELL_GLOW: int = 7
const CELL_SHAFT: int = 8
const CELL_CHIP: int = 9
const CELL_FOG: int = 10
const CELL_EMBER: int = 11
const CELL_SCORCH: int = 12
const CELL_SMOKE2: int = 13
const CELL_DUST2: int = 14
const CELL_CRACKS2: int = 15

const MODE_BILLBOARD: int = 0
const MODE_DECAL: int = 1
const MODE_STREAK: int = 2
const MODE_UPRIGHT: int = 3

var time: float = 0.0
## Particles born since start (bench), live estimate per buffer.
var emitted: int = 0
var cfg: Dictionary = {}
var _add: MultiMeshInstance3D
var _alpha: MultiMeshInstance3D
var _add_mat: ShaderMaterial
var _alpha_mat: ShaderMaterial
var _until: Array[float] = [0.0, 0.0]
var _head: PackedInt32Array = PackedInt32Array([0, 0])
var _cap: PackedInt32Array = PackedInt32Array([0, 0])
var _terrain: Terrain
var _seed: int = 1
## Continuous sources (campfires, village fires) [x, y, z, kind]; emitted only near the focus point.
var _sources: Array[Dictionary] = []
var _acc: Dictionary = {}
var _focus: Vector3 = Vector3.ZERO
var _ambient: Dictionary = {}
## Rate multiplier per ambient layer (DayNight: motes by time of day).
var ambient_scale: Dictionary = {}
var _zone_acc: float = 0.0
var enabled: bool = true
## End time of every ring slot (add ring first): alive() for the bench, no per-frame cost.
var _ends: PackedFloat32Array = PackedFloat32Array()
## Görev 12: CPU copy of both ring buffers (add ring first, 20 floats per slot: 3x4 transform rows, colour, custom);
## emit() writes here, one upload per buffer and frame (deferred flush) instead of three server calls per particle.
var _buf: PackedFloat32Array = PackedFloat32Array()
var _dirty: PackedInt32Array = PackedInt32Array([0, 0])
var _flush_queued: bool = false


func setup(terrain: Terrain, quality: int) -> void:
	_terrain = terrain
	cfg = Data.json("art/vfx")
	var caps: Array = cfg["capacity"][["low", "medium", "high"][clampi(quality, 0, 2)]]
	var atlas: Texture2D = load("res://assets/gen/tex/vfx_atlas.png")
	_add_mat = ShaderMaterial.new()
	_add_mat.shader = load("res://render/shaders/vfx_add.gdshader")
	_add_mat.set_shader_parameter("atlas", atlas)
	_alpha_mat = ShaderMaterial.new()
	_alpha_mat.shader = load("res://render/shaders/vfx_alpha.gdshader")
	_alpha_mat.set_shader_parameter("atlas", atlas)
	_add = _make("vfx_add", _add_mat, int(caps[0]))
	_alpha = _make("vfx_alpha", _alpha_mat, int(caps[1]))
	_cap[0] = int(caps[0])
	_cap[1] = int(caps[1])
	_ends.resize(_cap[0] + _cap[1])
	_buf.resize((_cap[0] + _cap[1]) * 20)
	_buf.fill(0.0)
	for i: int in _cap[0] + _cap[1]:
		_buf[i * 20 + 16] = 1.0e9
		_buf[i * 20 + 17] = 1.0


func _make(n: String, mat: Material, cap: int) -> MultiMeshInstance3D:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var q: QuadMesh = QuadMesh.new()
	q.size = Vector2(1, 1)
	mm.mesh = q
	mm.instance_count = cap
	mm.visible_instance_count = 0
	# Every slot unborn: birth far in the future.
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(cap * 20)
	buf.fill(0.0)
	for i: int in cap:
		buf[i * 20 + 16] = 1.0e9
		buf[i * 20 + 17] = 1.0
	mm.buffer = buf
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = n
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 150, 800))
	add_child(mmi)
	return mmi


## Light-dependent look of the lit particles and ambient effects (theme, ArtDirector.lighting()).
func set_ambient(l: Dictionary) -> void:
	_ambient = l.get("ambientFx", {})
	_alpha_mat.set_shader_parameter("light_tint", Color(str(l.get("particleTint", "#ffffff"))))


## Static light / fire sources from SceneLights: [{x, y, z, kind}] (campfire, villageFire).
func set_sources(list: Array[Dictionary]) -> void:
	_sources.clear()
	for source: Dictionary in list:
		var s: Dictionary = source.duplicate()
		var effects: Array = cfg["sources"].get(s["kind"], [])
		var keys := PackedStringArray()
		for j: int in effects.size():
			keys.append("%s:%d" % [s["id"], j])
		s["effects"] = effects
		s["keys"] = keys
		_sources.append(s)


func _h(a: int) -> float:
	_seed = (_seed * 1103515245 + 12345 + a) & 0x7fffffff
	return float(_seed & 0xffff) / 65535.0


func _y(x: float, z: float) -> float:
	return _terrain.height_at(x, z) if _terrain != null else 0.0


## One particle. add = additive buffer; size0 / size1 at birth / death; g = (gravity or decal flicker, drag, aspect).
func emit(add: bool, cell: int, mode: int, p: Vector3, vel: Vector3, col: Color, life: float, size0: float, size1: float, g: Vector3 = Vector3(0, 0, 1), rot: float = 0.0) -> void:
	var b: int = 0 if add else 1
	var mm: MultiMesh = (_add if add else _alpha).multimesh
	if _until[b] <= time:
		_head[b] = 0
		mm.visible_instance_count = 0
	_until[b] = maxf(_until[b], time + life)
	var i: int = _head[b]
	if i >= mm.visible_instance_count:
		mm.visible_instance_count = mini(i + 32, _cap[b])
	_head[b] = (i + 1) % _cap[b]
	# Basis(vel, g, size) columns as rows of the 3x4 transform, origin p (same layout as set_instance_transform).
	var j: int = (i + b * _cap[0]) * 20
	_buf[j] = vel.x
	_buf[j + 1] = g.x
	_buf[j + 2] = size0
	_buf[j + 3] = p.x
	_buf[j + 4] = vel.y
	_buf[j + 5] = g.y
	_buf[j + 6] = size1
	_buf[j + 7] = p.y
	_buf[j + 8] = vel.z
	_buf[j + 9] = g.z
	_buf[j + 10] = float(mode)
	_buf[j + 11] = p.z
	_buf[j + 12] = col.r
	_buf[j + 13] = col.g
	_buf[j + 14] = col.b
	_buf[j + 15] = col.a
	_buf[j + 16] = time
	_buf[j + 17] = life
	_buf[j + 18] = float(cell)
	_buf[j + 19] = rot
	_dirty[b] = 1
	if not _flush_queued:
		_flush_queued = true
		_flush.call_deferred()
	_ends[i + b * _cap[0]] = time + life
	emitted += 1


## Upload the rings written this frame (once per buffer, before the frame draws).
func _flush() -> void:
	_flush_queued = false
	if _dirty[0] != 0:
		_add.multimesh.buffer = _buf.slice(0, _cap[0] * 20)
	if _dirty[1] != 0:
		_alpha.multimesh.buffer = _buf.slice(_cap[0] * 20)
	_dirty[0] = 0
	_dirty[1] = 0


## Live particles now (bench; O(capacity)).
func alive() -> int:
	var n: int = 0
	for t: float in _ends:
		if t > time:
			n += 1
	return n


## hdr > 1 (additive only): colour above 1 so the glow pass picks it up (threshold 1.25; sparks, embers, spells).
func _rgb(hex: String, a: float, hdr: float = 1.0) -> Color:
	var c: Color = Color(hex)
	c.r *= hdr
	c.g *= hdr
	c.b *= hdr
	c.a = a
	return c


## Görev 12: an effect entry parsed once (the JSON lookups and colour parse per particle were the main cost of a
## mass kill's bone dust); cached in the entry under "_c" (scaled copies in play() drop it and parse their own).
class Burst:
	extends RefCounted
	var n: int = 8
	var spread: float = TAU
	var sp0: float = 0.0
	var sp1: float = 0.0
	var up0: float = 0.0
	var up1: float = 0.0
	var radius: float = 0.0
	var y: float = 0.0
	var life0: float = 0.0
	var life1: float = 0.0
	var size0: float = 0.0
	var size1: float = 0.0
	var add: bool = false
	var cell: int = 0
	var mode: int = 0
	var col: Color = Color.WHITE
	var g: Vector3 = Vector3(0, 0, 1)
	var spin: bool = true


func _compile(e: Dictionary) -> Burst:
	var c: Burst = Burst.new()
	c.n = int(e.get("count", 8))
	c.spread = deg_to_rad(float(e.get("spread", 360.0)))
	c.sp0 = float(e["speed"][0])
	c.sp1 = float(e["speed"][1])
	var up: Array = e.get("up", [0.0, 0.0])
	c.up0 = float(up[0])
	c.up1 = float(up[1])
	c.radius = float(e.get("radius", 0.0))
	c.y = float(e.get("y", 0.0))
	c.life0 = float(e["life"][0])
	c.life1 = float(e["life"][1])
	c.size0 = float(e["size"][0])
	c.size1 = float(e["size"][1])
	c.add = bool(e.get("add", false))
	c.cell = int(e["cell"])
	c.mode = int(e.get("mode", MODE_BILLBOARD))
	c.col = _rgb(str(e["color"]), float(e.get("alpha", 1.0)), float(e.get("hdr", 1.0)))
	c.g = Vector3(float(e.get("gravity", 0.0)), float(e.get("drag", 0.0)), float(e.get("aspect", 1.0)))
	c.spin = bool(e.get("spin", true))
	return c


func _burst(e: Dictionary, x: float, z: float, y: float, dir: float = 0.0) -> void:
	var c: Burst = e.get("_c") as Burst
	if c == null:
		c = _compile(e)
		e["_c"] = c
	# Same random draws in the same order as before (identical look).
	for i: int in c.n:
		var a: float = dir + (_h(i) - 0.5) * c.spread if c.spread < TAU else _h(i) * TAU
		var sp: float = c.sp0 + _h(i + 7) * (c.sp1 - c.sp0)
		var up: float = c.up0 + _h(i + 3) * (c.up1 - c.up0)
		var r0: float = c.radius * sqrt(_h(i + 11))
		var a0: float = _h(i + 13) * TAU if r0 > 0.0 else a
		var p: Vector3 = Vector3(x + sin(a0) * r0, y + c.y, z + cos(a0) * r0)
		var v: Vector3 = Vector3(sin(a) * sp, up, cos(a) * sp)
		var life: float = c.life0 + _h(i + 5) * (c.life1 - c.life0)
		var s0: float = c.size0 * (0.75 + _h(i + 9) * 0.5)
		var s1: float = c.size1 * (0.75 + _h(i + 9) * 0.5)
		emit(c.add, c.cell, c.mode, p, v, c.col, life, s0, s1, c.g, _h(i + 17) * TAU if c.spin else 0.0)


## Named effect from data/art/vfx.json at (x, z): a list of bursts.
func play(name: String, x: float, z: float, dir: float = 0.0, scale: float = 1.0) -> void:
	if not enabled or not cfg["effects"].has(name):
		return
	var y: float = _y(x, z)
	for e: Dictionary in cfg["effects"][name]:
		var ee: Dictionary = e
		if scale != 1.0 and e.has("radius"):
			ee = e.duplicate()
			ee.erase("_c")
			ee["radius"] = float(e["radius"]) * scale
			ee["size"] = [float(e["size"][0]) * (scale if bool(e.get("scaleSize", false)) else 1.0), float(e["size"][1]) * (scale if bool(e.get("scaleSize", false)) else 1.0)]
		_burst(ee, x, z, y, dir)


## Effect names (data/art/vfx.json effects; Prewarm plays each once behind the loading screen).
func effect_names() -> Array:
	return (cfg["effects"] as Dictionary).keys()


## Sim events -> effects.
func on_events(events: Array[Dictionary], world: SimWorld) -> void:
	for ev: Dictionary in events:
		match str(ev["type"]):
			"skill":
				var k: String = ev["kind"]
				if k == "groundSlam":
					play("groundSlam", ev["x"], ev["z"], 0.0, float(ev["radius"]) / 3.0)
				elif k == "headbutt":
					play("headbutt", float(ev["x"]) + sin(float(ev["facing"])) * 1.0, float(ev["z"]) + cos(float(ev["facing"])) * 1.0, float(ev["facing"]))
				elif k == "dustField":
					play("stoneDustStart", ev["x"], ev["z"])
				elif k == "quake":
					play("quake", ev["x"], ev["z"], 0.0, float(ev["radius"]) / 4.0)
			"damage":
				if world != null:
					var t: SimEntity = world.get_entity(int(ev["target"]))
					if t != null and t.kind == "enemy":
						play("hitCrit" if bool(ev.get("crit", false)) else "hit", ev["x"], ev["z"], randf() * TAU)
			"death":
				if world != null:
					var d: SimEntity = world.get_entity(int(ev["id"]))
					if d != null and d.kind == "enemy":
						play("boneDust", ev["x"], ev["z"])


## Per frame: time, lasting zones (dust cloud, quake dust), continuous fire sources and ambient fog / motes near
## the focus (golem).
func sync(world: SimWorld, dt: float, focus: Vector3) -> void:
	if dt <= 0.0:
		return
	time += dt
	for b: int in 2:
		var mm: MultiMesh = (_add if b == 0 else _alpha).multimesh
		if _until[b] <= time:
			if mm.visible_instance_count != 0:
				mm.visible_instance_count = 0
		else:
			(_add_mat if b == 0 else _alpha_mat).set_shader_parameter("fx_time", time)
	_focus = focus
	if not enabled:
		return
	for zn: SimWorld.Zone in world.zones:
		var rate: float = float(cfg["zones"].get(zn.kind, {}).get("rate", 0.0))
		var key: String = "zone%d" % zn.owner + zn.kind
		var acc: float = float(_acc.get(key, 0.0)) + rate * dt
		while acc >= 1.0:
			acc -= 1.0
			var a: float = _h(3) * TAU
			var r: float = zn.r * sqrt(_h(5))
			var e: Dictionary = cfg["zones"][zn.kind]
			_burst(e, zn.x + sin(a) * r, zn.z + cos(a) * r, _y(zn.x + sin(a) * r, zn.z + cos(a) * r))
		_acc[key] = acc
	var near: float = float(cfg.get("sourceRange", 34.0))
	for s: Dictionary in _sources:
		var dx: float = float(s["x"]) - focus.x
		var dz: float = float(s["z"]) - focus.z
		if dx * dx + dz * dz > near * near:
			continue
		var list: Array = s["effects"]
		for j: int in list.size():
			var e: Dictionary = list[j]
			var key2: String = s["keys"][j]
			var acc2: float = (float(_acc[key2]) if _acc.has(key2) else _h(j)) + float(e["rate"]) * float(s.get("k", 1.0)) * dt
			while acc2 >= 1.0:
				acc2 -= 1.0
				_burst(e, float(s["x"]), float(s["z"]), float(s["y"]))
			_acc[key2] = acc2
	_trails(world, dt)
	_ambient_fx(dt)


## Glowing trail behind projectiles (mage bolts; Aşama 23.9): one additive glow every TRAIL_DT per projectile.
const TRAIL_DT: float = 0.035
var _trail_acc: float = 0.0


func _trails(world: SimWorld, dt: float) -> void:
	var e: Dictionary = cfg.get("trail", {})
	if e.is_empty():
		return
	_trail_acc += dt
	if _trail_acc < TRAIL_DT:
		return
	_trail_acc = 0.0
	for pid: int in world.entities:
		var p: SimEntity = world.entities[pid]
		if p.kind != "projectile":
			continue
		var y: float = _y(p.x, p.z) + float(e.get("y", 1.0))
		emit(true, int(e["cell"]), MODE_BILLBOARD, Vector3(p.x, y, p.z), Vector3.ZERO, _rgb(str(e["color"]), float(e.get("alpha", 1.0)), float(e.get("hdr", 1.0))),
			float(e["life"]), float(e["size"][0]), float(e["size"][1]))


## Ambient layers around the focus (theme ambientFx × ambient_scale; Aşama 23.9: dust motes only — the fog panels and
## light-shaft cards showed their edges and lit wrongly, depth fog does the haze).
func _ambient_fx(dt: float) -> void:
	for kind: String in _ambient:
		var a: Dictionary = _ambient[kind]
		var key: String = "amb_" + kind
		var acc: float = float(_acc.get(key, 0.0)) + float(a["rate"]) * float(ambient_scale.get(kind, 1.0)) * dt
		while acc >= 1.0:
			acc -= 1.0
			var ang: float = _h(1) * TAU
			var r: float = float(a.get("inner", 2.0)) + _h(2) * (float(a["radius"]) - float(a.get("inner", 2.0)))
			var x: float = _focus.x + sin(ang) * r
			var z: float = _focus.z + cos(ang) * r
			_burst(a, x, z, _y(x, z))
		_acc[key] = acc


## Fill the ambient layers at once (screenshots / first frame): simulate their emission for `sec` seconds.
func prewarm(sec: float) -> void:
	var steps: int = int(sec / 0.1)
	for i: int in steps:
		time += 0.1
		_ambient_fx(0.1)
	_add_mat.set_shader_parameter("fx_time", time)
	_alpha_mat.set_shader_parameter("fx_time", time)
