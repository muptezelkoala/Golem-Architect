class_name GolemView
extends Node3D
## Golem: part model (stone body, head, arms, legs), one MeshInstance per part (swing animation). Aşama 28: fitted
## cut-stone blocks and plates from assets/gen/pbr/golem.glb (tools/art/blender/golem.py: own UV atlas, baked normal /
## AO / tone, PBR "golem" family material; no chains, no triplanar texture). No light of its own and no emission
## except the hit flash; the main menu uses this same view. Position/facing interpolated between the last two sim ticks (alpha).


var _mat: ShaderMaterial
var _meshes: Dictionary = {}
var _body: MeshInstance3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _phase: float = 0.0
## Hit flash (unused until combat, Aşama 23): reset on dt = 0 frames (FxTimer).
var flash: FxTimer = FxTimer.new(0.18)
var _flash_on: bool = false


func _ready() -> void:
	ArtDirector.ensure_materials()
	_mat = ArtDirector.golem_mat
	var parts: Node = (load(ArtAssets.path("golem")) as PackedScene).instantiate()
	for c: Node in parts.get_children():
		_meshes[c.name] = (c as MeshInstance3D).mesh
	parts.free()
	_body = _part(_meshes["body"], Vector3(0, 1.25, 0), self)
	# Aşama 27 bulkier parts: head sunk between the shoulder boulders, wider shoulders and hips.
	_part(_meshes["head"], Vector3(0, 0.66, 0.06), _body)
	_arm_l = _limb(Vector3(-0.9, 1.62, 0), _meshes["arm"])
	_arm_r = _limb(Vector3(0.9, 1.62, 0), _meshes["arm"])
	_leg_l = _limb(Vector3(-0.34, 0.82, 0), _meshes["leg"])
	_leg_r = _limb(Vector3(0.34, 0.82, 0), _meshes["leg"])



func _part(m: Mesh, pos: Vector3, parent: Node3D) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _mat
	mi.position = pos
	parent.add_child(mi)
	return mi


## A limb hangs from its pivot (top).
func _limb(pivot: Vector3, m: Mesh) -> Node3D:
	var p: Node3D = Node3D.new()
	p.position = pivot
	add_child(p)
	_part(m, Vector3.ZERO, p)
	return p


## Sim events: damage to the golem -> hit flash.
func on_events(events: Array[Dictionary], id: int) -> void:
	for ev: Dictionary in events:
		if ev["type"] == "damage" and int(ev["target"]) == id:
			flash.trigger()


## Attack chain (Aşama 23.9, visual only; damage and timing come from the sim): 0 right overhead, 1 left hook with a
## body twist, 2 two-handed slam. A new wind-up within chainSec of the last strike takes the next one. Anticipation in
## the first 60 % of the wind-up (pull back), fast strike in the rest (ends on the sim's hit tick), follow-through
## after it (FOLLOW s, eased back to the walk pose; frozen during hit-stop).
const FOLLOW: float = 0.32
var _chain: int = 0
var _was_winding: bool = false
var _since_strike: float = 99.0


## Place from the sim entity (interpolated) and animate the walk / swing; lying down while dead. dt = animation clock
## (0 during hit-stop), real_dt = frame time (flash).
func sync(e: SimEntity, alpha: float, dt: float, real_dt: float = -1.0) -> void:
	if real_dt < 0.0:
		real_dt = dt
	var x: float = lerpf(e.prev_x, e.x, alpha)
	var z: float = lerpf(e.prev_z, e.z, alpha)
	var y: float = lerpf(e.prev_y, e.y, alpha)
	position = Vector3(x, y, z)
	rotation.y = lerp_angle(e.prev_facing, e.facing, alpha)
	var moving: bool = (e.dir_x != 0.0 or e.dir_z != 0.0 or e.dodge_active > 0) and dt > 0.0
	if moving:
		_phase += dt * 9.0
	else:
		_phase = lerpf(_phase, roundf(_phase / PI) * PI, minf(1.0, dt * 8.0))
	var s: float = sin(_phase) * 0.55
	_leg_l.rotation.x = s
	_leg_r.rotation.x = -s
	_arm_l.rotation.x = -s * 0.8
	_arm_r.rotation.x = s * 0.8
	_body.position.y = 1.25 + absf(sin(_phase)) * 0.06
	_body.rotation = Vector3.ZERO
	var winding: bool = e.windup_ticks > 0
	if winding and not _was_winding:
		var chain_sec: float = float(CombatFeel.cfg.get("chainSec", 1.4))
		_chain = (_chain + 1) % 3 if _since_strike < chain_sec else 0
	if not winding and _was_winding:
		_since_strike = 0.0
	_was_winding = winding
	_since_strike += dt
	if winding:
		var k: float = 1.0 - float(e.windup_ticks) / float(maxi(1, e.windup_total))
		_swing(k)
	elif _since_strike < FOLLOW:
		# Follow-through: hold the end pose briefly, then ease back.
		var u: float = clampf((_since_strike - 0.06) / (FOLLOW - 0.06), 0.0, 1.0)
		var w: float = 1.0 - u * u * (3.0 - 2.0 * u)
		var arm_l: float = _arm_l.rotation.x
		var arm_r: float = _arm_r.rotation.x
		_swing(1.0)
		_arm_l.rotation.x = lerpf(arm_l, _arm_l.rotation.x, w)
		_arm_r.rotation.x = lerpf(arm_r, _arm_r.rotation.x, w)
		_body.rotation *= w
		_body.position.y = lerpf(1.25, _body.position.y, w)
	rotation.x = -PI * 0.5 * minf(1.0, float(e.dead_ticks) / 12.0) if e.dead_ticks > 0 else 0.0
	var f: float = flash.update(real_dt)
	# Touch the material only when the flash state changes (setting it every frame dirties the material).
	if f > 0.0 or _flash_on:
		_mat.set_shader_parameter("flash", f)
		_flash_on = f > 0.0


## Swing pose of the current chain step at wind-up progress k (0..1, 1 = hit). Anticipation then strike.
func _swing(k: float) -> void:
	var pull: float = sin(minf(1.0, k / 0.6) * PI * 0.5)
	var hit: float = clampf((k - 0.6) / 0.4, 0.0, 1.0)
	hit = hit * hit
	match _chain:
		0:
			_arm_r.rotation.x = lerpf(-0.4, -2.6, pull) + hit * 3.2
			_arm_l.rotation.x = lerpf(0.0, -0.6, pull) + hit * 0.9
			_body.rotation.x = -0.12 * pull + 0.3 * hit
		1:
			_arm_l.rotation.x = lerpf(0.0, -1.7, pull) + hit * 2.4
			_arm_l.rotation.z = 0.0
			_arm_r.rotation.x = 0.3 * pull
			_body.rotation.y = 0.45 * pull - 0.95 * hit
			_body.rotation.x = 0.18 * hit
		_:
			_arm_r.rotation.x = lerpf(-0.3, -2.8, pull) + hit * 3.5
			_arm_l.rotation.x = lerpf(-0.3, -2.8, pull) + hit * 3.5
			_body.rotation.x = -0.2 * pull + 0.42 * hit
			_body.position.y = 1.25 + 0.12 * pull - 0.22 * hit


## Static pose for the model sheet (debug/model_sheet.gd): walk phase (radians) and attack progress (0..1, < 0 = none).
func pose(phase: float, attack: float) -> void:
	var s: float = sin(phase) * 0.55
	_leg_l.rotation.x = s
	_leg_r.rotation.x = -s
	_arm_l.rotation.x = -s * 0.8
	_arm_r.rotation.x = s * 0.8
	_body.position.y = 1.25 + absf(sin(phase)) * 0.06
	if attack >= 0.0:
		_arm_r.rotation.x = -2.2 + attack * 2.6
		_arm_l.rotation.x = -1.2 + attack * 1.4
