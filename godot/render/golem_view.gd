class_name GolemView
extends Node3D
## Golem: part model (stone body, head, arms, legs), one MeshInstance per part; parts are rock chunks from
## assets/gen/models/golem_<variant>.scn (tools/art/make_golem.gd; variant from data/art/choices.json)
## (swing animation). Position/facing interpolated between the last two sim ticks (alpha).

const PARTS: String = "res://assets/gen/models/golem_%s.scn"

var _mat: ShaderMaterial
var _meshes: Dictionary = {}
var _light: OmniLight3D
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
	var parts: Node = (load(PARTS % ArtAssets.variant("golem").to_lower()) as PackedScene).instantiate()
	for c: Node in parts.get_children():
		_meshes[c.name] = (c as MeshInstance3D).mesh
	parts.free()
	_body = _part(_meshes["body"], Vector3(0, 1.25, 0), self)
	_part(_meshes["head"], Vector3(0, 0.62, 0), _body)
	_arm_l = _limb(Vector3(-0.68, 1.55, 0), _meshes["arm"])
	_arm_r = _limb(Vector3(0.68, 1.55, 0), _meshes["arm"])
	_leg_l = _limb(Vector3(-0.28, 0.8, 0), _meshes["leg"])
	_leg_r = _limb(Vector3(0.28, 0.8, 0), _meshes["leg"])
	# Signature light: the golem's blue energy lights its surroundings (ART_DIRECTION; theme golem.light).
	_light = OmniLight3D.new()
	_light.position = Vector3(0, 2.9, 0.6)
	_light.shadow_enabled = false
	_light.omni_attenuation = 1.4
	add_child(_light)
	refresh_light()


func refresh_light() -> void:
	if _light == null or ArtDirector.theme.is_empty():
		return
	var l: Dictionary = (ArtDirector.theme["golem"] as Dictionary).get("light", {})
	_light.visible = not l.is_empty()
	if l.is_empty():
		return
	_light.light_color = Color(str(l["color"]))
	_light.light_energy = float(l["energy"])
	_light.omni_range = float(l["range"])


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


## Place from the sim entity (interpolated) and animate the walk / swing; lying down while dead.
func sync(e: SimEntity, alpha: float, dt: float) -> void:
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
	if e.windup_ticks > 0:
		var k: float = 1.0 - float(e.windup_ticks) / float(maxi(1, e.windup_total))
		_arm_r.rotation.x = -2.2 + k * 2.6
		_arm_l.rotation.x = -1.2 + k * 1.4
	rotation.x = -PI * 0.5 * minf(1.0, float(e.dead_ticks) / 12.0) if e.dead_ticks > 0 else 0.0
	var f: float = flash.update(dt)
	# Touch the material only when the flash state changes (setting it every frame dirties the material).
	if f > 0.0 or _flash_on:
		_mat.set_shader_parameter("flash", f)
		_flash_on = f > 0.0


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
