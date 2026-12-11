class_name EnemyView
extends Node3D
## Enemies, variant A (Aşama 21 GO decision): one MultiMeshInstance3D per enemy type = one draw call per type.
## Placeholder model (standing skeleton-ish figure) until Aşama 23. Reads the sim; buffers resized as needed.

const COLORS: Dictionary = {"minion": Color("#e8e2d6"), "rogue": Color("#d6dce8"), "warrior": Color("#e8d8d0"), "mage": Color("#dcd0ec")}

var _mmis: Dictionary = {}
var _mat: StandardMaterial3D
var _mesh: ArrayMesh
var visible_count: int = 0


func _ready() -> void:
	_mat = MeshKit.material()
	var k: MeshKit = MeshKit.new()
	k.cyl(0.16, 0.22, 0.75, 6, MeshKit.at(0, 0.45, 0), Color(1, 1, 1))
	k.ball(0.2, MeshKit.at(0, 1.38, 0), Color(1, 1, 1), 6, 4)
	k.box(Vector3(0.1, 0.45, 0.1), MeshKit.at(-0.12, 0.22, 0), Color(0.92, 0.92, 0.92))
	k.box(Vector3(0.1, 0.45, 0.1), MeshKit.at(0.12, 0.22, 0), Color(0.92, 0.92, 0.92))
	k.box(Vector3(0.08, 0.5, 0.08), MeshKit.rot_x(-0.5, 0.3, 0.95, 0.1), Color(0.9, 0.88, 0.85))
	_mesh = k.commit()


func _mmi(type: String) -> MultiMeshInstance3D:
	if _mmis.has(type):
		return _mmis[type]
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _mesh
	mm.instance_count = 16
	mm.visible_instance_count = 0
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = "enemies_" + type
	mmi.multimesh = mm
	mmi.material_override = _mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Instances move: a world-size AABB keeps the MultiMesh from being culled by a stale box.
	mmi.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 40, 400))
	add_child(mmi)
	_mmis[type] = mmi
	return mmi


## Draw every living enemy from the sim (interpolated).
func sync(world: SimWorld, alpha: float) -> void:
	# Capacity first (resizing a MultiMesh clears it).
	var need: Dictionary = {}
	for e: SimEntity in world.entities.values():
		if e.kind == "enemy" and e.dead_ticks == 0:
			need[e.def_id] = int(need.get(e.def_id, 0)) + 1
	for type: String in need:
		var mm0: MultiMesh = _mmi(type).multimesh
		if int(need[type]) > mm0.instance_count:
			mm0.instance_count = nearest_po2(int(need[type]))
	var counts: Dictionary = {}
	visible_count = 0
	for e: SimEntity in world.entities.values():
		if e.kind != "enemy" or e.dead_ticks > 0:
			continue
		var mmi: MultiMeshInstance3D = _mmi(e.def_id)
		var mm: MultiMesh = mmi.multimesh
		var i: int = int(counts.get(e.def_id, 0))
		if i >= mm.instance_count:
			continue
		var x: float = lerpf(e.prev_x, e.x, alpha)
		var z: float = lerpf(e.prev_z, e.z, alpha)
		var y: float = lerpf(e.prev_y, e.y, alpha)
		var rise: float = 1.0 - float(e.spawn_ticks) / 30.0
		var b: Basis = Basis(Vector3.UP, lerp_angle(e.prev_facing, e.facing, alpha)).scaled(Vector3.ONE * 1.1)
		mm.set_instance_transform(i, Transform3D(b, Vector3(x, y - (1.0 - rise) * 1.4, z)))
		mm.set_instance_color(i, COLORS.get(e.def_id, Color(1, 1, 1)))
		counts[e.def_id] = i + 1
		visible_count += 1
	for type: String in _mmis:
		var mmi: MultiMeshInstance3D = _mmis[type]
		mmi.multimesh.visible_instance_count = int(counts.get(type, 0))
