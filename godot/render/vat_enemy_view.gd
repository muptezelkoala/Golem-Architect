class_name VatEnemyView
extends EnemyView
## Enemies as baked-animation MultiMeshes (Aşama 23.5): one MultiMeshInstance3D per look ("enemies_<type>_v<N>",
## Aşama 23.7: 2-3 looks per type, mixed in camps by SkeletonKit.look_of), the
## vertex shader skins from a bone-matrix texture (SkeletonKit.vat); per instance: transform, COLOR tint (blind,
## corpse, flash), CUSTOM.r = frame row. One draw call per type (+ shadow pass), no CPU skinning.

var _vats: Dictionary = {}
var _scale: float = 0.82
var _walk: float = 1.6
var _shadows: bool = false


func _ready() -> void:
	super._ready()
	var cfg: Dictionary = SkeletonKit.config()
	_scale = SkeletonKit.model_scale()
	_walk = float(cfg.get("walkSpeed", 1.6))
	_shadows = bool(cfg.get("shadows", false)) and ArtDirector.shadows_on(ArtDirector.quality) and not "noenemyshadow" in ArtDirector.diag


func _mmi(look: String) -> MultiMeshInstance3D:
	if _mmis.has(look):
		return _mmis[look]
	var v: Dictionary = SkeletonKit.vat_look(look)
	_vats[look] = v
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = v["mesh"]
	mm.instance_count = 16
	mm.visible_instance_count = 0
	var mat: ShaderMaterial = SkeletonKit.material_look(look, "res://render/shaders/enemy_vat.gdshader")
	mat.set_shader_parameter("bone_tex", v["tex"])
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = "enemies_" + look
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = MeshKit.WORLD_AABB
	add_child(mmi)
	_mmis[look] = mmi
	return mmi


## Görev 20i: one look per loading-screen frame (main.gd) instead of all in one frame.
func prewarm_keys() -> Array[String]:
	var out: Array[String] = []
	for type: String in (Data.json("art/enemies")["types"] as Dictionary):
		for look: String in SkeletonKit.looks(type):
			out.append(look)
	return out


func prewarm_one(look: String) -> void:
	_mmi(look)


func prewarm_looks() -> void:
	for type: String in (Data.json("art/enemies")["types"] as Dictionary):
		for look: String in SkeletonKit.looks(type):
			_mmi(look)


func _key(e: SimEntity) -> String:
	return SkeletonKit.look_of(e.def_id, e.id)


func _finish(counts: Dictionary) -> void:
	super._finish(counts)
	_anim_sweep()


func _draw_enemy(e: SimEntity, alpha: float, counts: Dictionary, sink: float) -> void:
	var look: String = SkeletonKit.look_of(e.def_id, e.id)
	var mm: MultiMesh = _mmi(look).multimesh
	var i: int = int(counts.get(look, 0))
	if i >= mm.instance_count:
		return
	var type: String = e.def_id
	var st: Array = _anim_state(e, func(k: String) -> float: return SkeletonKit.length(type, k), SkeletonKit.strike(type), _walk)
	var c: Array = _vats[look]["clips"][st[0]]
	var row: int = int(c[0]) + clampi(int(float(st[1]) * float(c[2]) + 0.5), 0, int(c[1]) - 1)
	var x: float = lerpf(e.prev_x, e.x, alpha)
	var z: float = lerpf(e.prev_z, e.z, alpha)
	var y: float = lerpf(e.prev_y, e.y, alpha) + e.lift - sink * 0.6
	var b: Basis = Basis(Vector3.UP, lerp_angle(e.prev_facing, e.facing, alpha)).scaled(Vector3.ONE * _scale * SkeletonKit.look_scale(look))
	# Combat feel (Aşama 23.9, render only): stagger / knockdown along the hit, telegraph lean, death crumple.
	var fp: Array = CombatFeel.enemy_pose(e)
	if float(fp[1]) != 0.0:
		b = Basis(fp[2] as Vector3, float(fp[1])) * b
	if fp[3] != Vector3.ONE:
		b = b * Basis.from_scale(fp[3] as Vector3)
	mm.set_instance_transform(i, Transform3D(b, Vector3(x, y, z) + (fp[0] as Vector3)))
	mm.set_instance_color(i, _tint(e))
	mm.set_instance_custom_data(i, Color(float(row), 0.0, 0.0, 0.0))
	counts[look] = i + 1


## Blind grey, corpse dark, hit flash white (> 1 = emission in enemy_common).
func _tint(e: SimEntity) -> Color:
	if _flash.has(e.id):
		return Color(1.5, 1.5, 1.5)
	var col: Color = Color(1, 1, 1)
	if e.dead_ticks > 0:
		col = Color(0.72, 0.7, 0.68)
	if e.is_blind():
		col = col.lerp(Color(0.55, 0.58, 0.62), 0.6)
	# Telegraph (Aşama 23.9): warm glow while winding up (> 1 = emission in enemy_common).
	var tg: float = CombatFeel.telegraph(e)
	if tg > 0.0:
		col = Color(col.r + tg * 1.1, col.g + tg * 0.55, col.b + tg * 0.3)
	return col
