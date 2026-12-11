class_name SkinnedEnemyView
extends EnemyView
## Enemies as skinned meshes (Aşama 23.5): per enemy a pooled copy of the SkeletonKit template (Skeleton3D + one
## merged skinned surface + AnimationPlayer in manual mode, seeked to the view's clip time every frame); tint via
## instance uniform. One draw call per enemy (+ shadow pass) and engine skinning per enemy.

var _pools: Dictionary = {}
var _mats: Dictionary = {}
var _scale: float = 0.82
var _walk: float = 1.6
var _shadows: bool = false


func _ready() -> void:
	super._ready()
	var cfg: Dictionary = SkeletonKit.config()
	_scale = SkeletonKit.model_scale()
	_walk = float(cfg.get("walkSpeed", 1.6))
	_shadows = bool(cfg.get("shadows", false)) and ArtDirector.shadows_on(ArtDirector.quality) and not "noenemyshadow" in ArtDirector.diag


func _prepare(need: Dictionary) -> void:
	for type: String in need:
		var pool: Array = _pools.get(type, [])
		_pools[type] = pool
		while pool.size() < int(need[type]):
			pool.append(_spawn(type))


func _spawn(type: String) -> Array:
	if not _mats.has(type):
		_mats[type] = SkeletonKit.material(type, "res://render/shaders/enemy_skin.gdshader")
	var n: Node3D = SkeletonKit.template(type).duplicate() as Node3D
	n.name = "enemy_%s_%d" % [type, (_pools[type] as Array).size()]
	add_child(n)
	var body: MeshInstance3D = SkeletonKit.find_skeleton(n).get_node("Body")
	body.material_override = _mats[type]
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p: AnimationPlayer = SkeletonKit.find_player(n)
	p.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	n.visible = false
	return [n, body, p, ""]


func _finish(counts: Dictionary) -> void:
	for type: String in _pools:
		var pool: Array = _pools[type]
		for i: int in range(int(counts.get(type, 0)), pool.size()):
			var n: Node3D = pool[i][0]
			if n.visible:
				n.visible = false
	_anim_sweep()


func _draw_enemy(e: SimEntity, alpha: float, counts: Dictionary, sink: float) -> void:
	var type: String = e.def_id
	var pool: Array = _pools[type]
	var i: int = int(counts.get(type, 0))
	if i >= pool.size():
		return
	var slot: Array = pool[i]
	var st: Array = _anim_state(e, func(k: String) -> float: return SkeletonKit.length(type, k), SkeletonKit.strike(type), _walk)
	var p: AnimationPlayer = slot[2]
	var clip: String = SkeletonKit.clip_name(type, st[0])
	if slot[3] != clip:
		p.play(clip)
		slot[3] = clip
	p.seek(float(st[1]), true)
	var n: Node3D = slot[0]
	var x: float = lerpf(e.prev_x, e.x, alpha)
	var z: float = lerpf(e.prev_z, e.z, alpha)
	var y: float = lerpf(e.prev_y, e.y, alpha) + e.lift - sink * 0.6
	n.transform = Transform3D(Basis(Vector3.UP, lerp_angle(e.prev_facing, e.facing, alpha)).scaled(Vector3.ONE * _scale), Vector3(x, y, z))
	n.visible = true
	var tint: Color = Color(1, 1, 1)
	if _flash.has(e.id):
		tint = Color(1.5, 1.5, 1.5)
	else:
		if e.dead_ticks > 0:
			tint = Color(0.72, 0.7, 0.68)
		if e.is_blind():
			tint = tint.lerp(Color(0.55, 0.58, 0.62), 0.6)
	(slot[1] as MeshInstance3D).set_instance_shader_parameter("tint", tint)
	counts[type] = i + 1
