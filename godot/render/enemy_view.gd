class_name EnemyView
extends Node3D
## Enemy render interface (Aşama 23; swap point for Aşama 23.5 skeletal / VAT animation). Contract:
##   sync(world, alpha, dt)   reads SimWorld entities (read only) every frame
##   on_events(events)        reads sim events (Sim.ticked): hit flash, nothing else
## No gameplay rules here. Placeholder look: ONE mesh per enemy type in one MultiMeshInstance3D per type (one
## draw call per type); states by transform + instance color only:
##   spawn rise, windup (lean + warm tint), hit flash (white), airborne (lift), knocked down / corpse (lying),
##   blind (grey), corpse sinking; at most render.json corpse.maxDrawn corpses (oldest hidden).
## Also: small HP bars over hurt enemies (one MultiMesh of camera-facing quads) and projectiles (one MultiMesh).
## Aşama 23.5: animated implementations override _prepare / _draw_enemy / _finish (same contract, same states):
##   SkinnedEnemyView (skinned mesh + AnimationPlayer, pooled), VatEnemyView (baked bone texture + MultiMesh).
##   EnemyView.create(kind) picks one: data/art/view.json enemyView, launch arg --enemy-view.

const COLORS: Dictionary = {"minion": Color("#e8e2d6"), "rogue": Color("#d6dce8"), "warrior": Color("#e8d8d0"), "mage": Color("#dcd0ec")}
const FLASH_SEC: float = 0.15
const HP_W: float = 0.9
const HP_H: float = 0.11

var _draw_list: Array[SimEntity] = []
var _dead_list: Array[SimEntity] = []
var _needed: Dictionary = {}
var _draw_counts: Dictionary = {}
var visible_count: int = 0
var corpses_drawn: int = 0
var _mmis: Dictionary = {}
var _mat: StandardMaterial3D
var _mesh: ArrayMesh
var _bars: MultiMeshInstance3D
var _proj: MultiMeshInstance3D
var _cam: Camera3D
## entity id -> seconds of flash left (render time; cleared on dt = 0 like FxTimer)
var _flash: Dictionary = {}
var _corpse: Dictionary = {}
## Animated views: entity id -> [clip key, seconds]; render-time playback state (not sim state).
var _anim: Dictionary = {}
var _anim_seen: Dictionary = {}
var _dt: float = 0.0
## Görev 12 bench A/B (death_bench noflash): hit flash off.
var flash_on: bool = true


static func create(kind: String) -> EnemyView:
	match kind:
		"skinned":
			return SkinnedEnemyView.new()
		"vat":
			return VatEnemyView.new()
	return EnemyView.new()


static func default_kind() -> String:
	return str(Data.json("art/view").get("enemyView", "placeholder"))


func _ready() -> void:
	_mat = MeshKit.material()
	var k: MeshKit = MeshKit.new()
	k.cyl(0.16, 0.22, 0.75, 6, MeshKit.at(0, 0.45, 0), Color(1, 1, 1))
	k.ball(0.2, MeshKit.at(0, 1.38, 0), Color(1, 1, 1), 6, 4)
	k.box(Vector3(0.1, 0.45, 0.1), MeshKit.at(-0.12, 0.22, 0), Color(0.92, 0.92, 0.92))
	k.box(Vector3(0.1, 0.45, 0.1), MeshKit.at(0.12, 0.22, 0), Color(0.92, 0.92, 0.92))
	k.box(Vector3(0.08, 0.5, 0.08), MeshKit.rot_x(-0.5, 0.3, 0.95, 0.1), Color(0.9, 0.88, 0.85))
	_mesh = k.commit()
	_corpse = Data.json("render").get("corpse", {"maxDrawn": 8, "visibleSec": 1.2, "sinkSec": 0.4})
	_bars = _multi("hp_bars", _quad(), _unshaded(), true)
	var pm: MeshKit = MeshKit.new()
	pm.ball(1.0, MeshKit.at(0, 0, 0), Color(1, 1, 1), 8, 6)
	var pmat: StandardMaterial3D = MeshKit.material()
	pmat.emission_enabled = true
	pmat.emission = Color("#b48cff") * 0.6
	_proj = _multi("projectiles", pm.commit(), pmat, true)


func set_camera(c: Camera3D) -> void:
	_cam = c


func _quad() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [Vector3(0, -0.5, 0), Vector3(1, -0.5, 0), Vector3(1, 0.5, 0), Vector3(0, -0.5, 0), Vector3(1, 0.5, 0), Vector3(0, 0.5, 0)]:
		st.set_normal(Vector3(0, 0, 1))
		st.add_vertex(v)
	return st.commit()


func _unshaded() -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = true
	m.render_priority = 2
	return m


func _multi(n: String, mesh: Mesh, mat: Material, colors: bool) -> MultiMeshInstance3D:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = mesh
	mm.instance_count = 16
	mm.visible_instance_count = 0
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = n
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Instances move: a world-size AABB keeps the MultiMesh from being culled by a stale box.
	mmi.custom_aabb = MeshKit.WORLD_AABB
	add_child(mmi)
	return mmi


func _mmi(type: String) -> MultiMeshInstance3D:
	if not _mmis.has(type):
		_mmis[type] = _multi("enemies_" + type, _mesh, _mat, true)
	return _mmis[type]


## Build every look's draw data up front (Aşama 23.8 walkthrough: a look seen for the first time baked its VAT on the
## main thread, ~120 ms). Called once at load behind the loading screen (main.gd); placeholder view: no-op.
## Görev 20i: looks to bake on the loading screen, one per frame (prewarm_one); none for the plain view.
func prewarm_keys() -> Array[String]:
	return []


func prewarm_one(_look: String) -> void:
	pass


func prewarm_looks() -> void:
	pass


static func _ensure(mm: MultiMesh, n: int) -> void:
	if n > mm.instance_count:
		mm.instance_count = nearest_po2(n)


## Sim events (read only): damage -> hit flash.
func on_events(events: Array[Dictionary]) -> void:
	for ev: Dictionary in events:
		if ev["type"] == "damage" and flash_on:
			_flash[int(ev["target"])] = FLASH_SEC


## Draw enemies, corpses, HP bars and projectiles from the sim (interpolated by alpha).
## anim_dt >= 0: animation clock (0 during hit-stop, Aşama 23.9); dt keeps flashes / corpses on real time.
func sync(world: SimWorld, alpha: float, dt: float = 0.0, anim_dt: float = -1.0) -> void:
	_dt = maxf(0.0, anim_dt if anim_dt >= 0.0 else dt)
	if dt <= 0.0:
		_flash.clear()
	else:
		for id: int in _flash.keys():
			_flash[id] = float(_flash[id]) - dt
			if float(_flash[id]) <= 0.0:
				_flash.erase(id)
	# Corpses: newest maxDrawn by death age (dead_ticks small = recent).
	var max_c: int = mini(int(_corpse["maxDrawn"]), int(ArtDirector.quality_settings().get("maxCorpses", 99)))  # Görev 09: graphics cap
	var vis_ticks: float = float(_corpse["visibleSec"]) * float(SimWorld.TICK_RATE)
	var sink_ticks: float = float(_corpse["sinkSec"]) * float(SimWorld.TICK_RATE)
	_draw_list.clear()
	_dead_list.clear()
	_needed.clear()
	_draw_counts.clear()
	var planes: Array[Plane] = []
	if _cam != null and _cam.is_inside_tree():
		planes = _cam.get_frustum()
	var warm: int = int(ArtDirector.quality_settings().get("maxEnemies", 0))
	var corpses: Array[SimEntity] = _dead_list
	var need: Dictionary = _needed
	var hurt: int = 0
	var projs: int = 0
	for eid: int in world.entities:
		var e: SimEntity = world.entities[eid]
		if e.kind == "projectile":
			_draw_list.append(e)
			projs += 1
			continue
		if e.kind != "enemy":
			continue
		var margin: float = crowd_margin(planes, Vector3(lerpf(e.prev_x, e.x, alpha), lerpf(e.prev_y, e.y, alpha) + e.lift + 1.0, lerpf(e.prev_z, e.z, alpha))) - maxf(4.0, e.radius * 3.0)
		if margin > 0.0:
			if margin > 3.0 or warm <= 0 or e.dead_ticks > 0:
				continue
			warm -= 1
		if e.dead_ticks > 0:
			if float(e.dead_ticks) <= vis_ticks:
				corpses.append(e)
			continue
		_draw_list.append(e)
		var key: String = _key(e)
		need[key] = int(need.get(key, 0)) + 1
		if e.hp < e.max_hp:
			hurt += 1
	corpses.sort_custom(func(a: SimEntity, b: SimEntity) -> bool: return a.dead_ticks < b.dead_ticks)
	if corpses.size() > max_c:
		corpses.resize(max_c)
	for e: SimEntity in corpses:
		var key: String = _key(e)
		need[key] = int(need.get(key, 0)) + 1
	_prepare(need)
	_ensure(_bars.multimesh, hurt * 2)
	_ensure(_proj.multimesh, projs)

	var counts: Dictionary = _draw_counts
	visible_count = 0
	var cam_b: Basis = _cam.global_transform.basis if _cam != null else Basis()
	var bars: MultiMesh = _bars.multimesh
	var nb: int = 0
	var np: int = 0
	for e: SimEntity in _draw_list:
		if e.kind == "projectile":
			var px: float = lerpf(e.prev_x, e.x, alpha)
			var pz: float = lerpf(e.prev_z, e.z, alpha)
			_proj.multimesh.set_instance_transform(np, Transform3D(Basis().scaled(Vector3.ONE * e.radius), Vector3(px, lerpf(e.prev_y, e.y, alpha) + 1.0, pz)))
			_proj.multimesh.set_instance_color(np, Color("#d8c4ff"))
			np += 1
			continue
		_draw_enemy(e, alpha, counts, 0.0)
		visible_count += 1
		if e.hp < e.max_hp:
			var top: Vector3 = Vector3(lerpf(e.prev_x, e.x, alpha), lerpf(e.prev_y, e.y, alpha) + 2.0 + e.lift, lerpf(e.prev_z, e.z, alpha))
			var left: Vector3 = top - cam_b.x * (HP_W * 0.5)
			var frac: float = clampf(e.hp / e.max_hp, 0.0, 1.0)
			bars.set_instance_transform(nb, Transform3D(Basis(cam_b.x * HP_W, cam_b.y * HP_H, cam_b.z), left))
			bars.set_instance_color(nb, Color(0.15, 0.17, 0.2, 0.85))
			bars.set_instance_transform(nb + 1, Transform3D(Basis(cam_b.x * HP_W * frac, cam_b.y * HP_H * 0.7, cam_b.z), left + cam_b.z * 0.01))
			bars.set_instance_color(nb + 1, Color("#e0574f"))
			nb += 2
	corpses_drawn = corpses.size()
	for e: SimEntity in corpses:
		var left_t: float = vis_ticks - float(e.dead_ticks)
		var sink: float = clampf(1.0 - left_t / maxf(1.0, sink_ticks), 0.0, 1.0)
		_draw_enemy(e, alpha, counts, sink)
	_finish(counts)
	bars.visible_instance_count = nb
	_proj.multimesh.visible_instance_count = np


## Grow per-type buffers for need[type] enemies (living + drawn corpses).
## Draw-batch key of an enemy (type; the VAT view: look, Aşama 23.7).
func _key(e: SimEntity) -> String:
	return e.def_id


func _prepare(need: Dictionary) -> void:
	for type: String in need:
		_ensure(_mmi(type).multimesh, int(need[type]))


## counts[type] enemies were drawn this frame.
func _finish(counts: Dictionary) -> void:
	for type: String in _mmis:
		var mmi: MultiMeshInstance3D = _mmis[type]
		mmi.multimesh.visible_instance_count = int(counts.get(type, 0))


func _draw_enemy(e: SimEntity, alpha: float, counts: Dictionary, sink: float) -> void:
	var mm: MultiMesh = _mmi(e.def_id).multimesh
	var i: int = int(counts.get(e.def_id, 0))
	if i >= mm.instance_count:
		return
	var x: float = lerpf(e.prev_x, e.x, alpha)
	var z: float = lerpf(e.prev_z, e.z, alpha)
	var y: float = lerpf(e.prev_y, e.y, alpha) + e.lift
	var rise: float = 1.0 - float(e.spawn_ticks) / float(SimWorld.TICK_RATE)
	var b: Basis = Basis(Vector3.UP, lerp_angle(e.prev_facing, e.facing, alpha))
	var col: Color = COLORS.get(e.def_id, Color(1, 1, 1))
	if e.dead_ticks > 0 or e.is_down():
		# Lying on its back; a corpse also sinks and darkens.
		b = b * Basis(Vector3.RIGHT, -PI * 0.5)
		y += 0.25 - sink * 0.6
		col = col.darkened(0.25 if e.dead_ticks > 0 else 0.05)
	elif e.windup_ticks > 0:
		var k: float = 1.0 - float(e.windup_ticks) / float(maxi(1, e.windup_total))
		b = b * Basis(Vector3.RIGHT, -0.35 * k)
		col = col.lerp(Color("#f0a070"), 0.5 * k)
	if e.is_blind():
		col = col.lerp(Color("#8a8f96"), 0.5)
	if _flash.has(e.id):
		col = Color(1.6, 1.6, 1.6)
	b = b.scaled(Vector3.ONE * 1.1)
	mm.set_instance_transform(i, Transform3D(b, Vector3(x, y - (1.0 - rise) * 1.4, z)))
	mm.set_instance_color(i, col)
	counts[e.def_id] = i + 1


## Animated views: clip key + time (seconds) for e. Keys: idle walk attack hit death lie air spawn (art/view.json).
## Death and spawn follow sim time exactly; attack is phase-locked to the windup (strike frame at windup end) and
## then finishes; hit plays once on a flash while idle/walking; loops (idle walk lie air) wrap in the view.
func _anim_state(e: SimEntity, length: Callable, strike: float, walk_speed: float) -> Array:
	var cur: Array = _anim.get(e.id, ["", 0.0])
	_anim_seen[e.id] = true
	var key: String
	var t: float = 0.0
	if e.dead_ticks > 0:
		key = "death"
		t = float(e.dead_ticks) / float(SimWorld.TICK_RATE)
	elif e.spawn_ticks > 0:
		key = "spawn"
		t = (1.0 - float(e.spawn_ticks) / float(SimWorld.TICK_RATE)) * float(length.call(key))
	elif e.is_down():
		key = "lie"
	elif e.is_airborne() or e.lift > 0.05:
		key = "air"
	elif e.windup_ticks > 0:
		key = "attack"
		var k: float = 1.0 - float(e.windup_ticks) / float(maxi(1, e.windup_total))
		t = k * strike * float(length.call(key))
	else:
		var speed: float = Vector2(e.x - e.prev_x, e.z - e.prev_z).length() * float(SimWorld.TICK_RATE)
		key = "walk" if speed > 0.3 else "idle"
		var c: String = cur[0]
		if (c == "attack" or c == "hit") and float(cur[1]) < float(length.call(c)):
			# Finish a one-shot before going back to idle/walk.
			key = c
			t = float(cur[1]) + _dt
		elif _flash.has(e.id) and c != "hit":
			key = "hit"
		elif key == c:
			var rate: float = clampf(speed / walk_speed, 0.6, 1.8) if key == "walk" else 1.0
			t = fposmod(float(cur[1]) + _dt * rate, float(length.call(key)))
	if key == "lie" or key == "air":
		t = fposmod((float(cur[1]) + _dt) if key == cur[0] else 0.0, float(length.call(key)))
	_anim[e.id] = [key, t]
	return [key, t]


## Drop playback state of entities not drawn this frame.
func _anim_sweep() -> void:
	if _anim.size() == _anim_seen.size():
		_anim_seen.clear()
		return
	for id: int in _anim.keys():
		if not _anim_seen.has(id):
			_anim.erase(id)
	_anim_seen.clear()


## Camera planes point outwards. Only the extra offscreen band consumes the warm budget.
static func crowd_margin(planes: Array[Plane], center: Vector3) -> float:
	var outside: float = 0.0
	for plane: Plane in planes:
		outside = maxf(outside, plane.distance_to(center))
	return outside
