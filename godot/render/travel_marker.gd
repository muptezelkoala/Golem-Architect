class_name TravelMarker
extends Node3D
## Destination marker of the map "Go" walk (Aşama 25): a small glowing ring + post at the route's end while the
## golem travels. Render only (reads the golem's path); one unlit mesh, no light.

var _ring: MeshInstance3D
var _post: MeshInstance3D
var _t: float = 0.0


func _ready() -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#f2c94c")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.85
	mat.no_depth_test = false
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.56
	_ring = MeshInstance3D.new()
	_ring.mesh = tm
	_ring.material_override = mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 0.03
	cm.bottom_radius = 0.05
	cm.height = 1.6
	_post = MeshInstance3D.new()
	_post.mesh = cm
	_post.material_override = mat
	_post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_post.position.y = 0.8
	add_child(_post)
	visible = false


func sync(p: SimEntity, terrain: Terrain, dt: float) -> void:
	_t += dt
	visible = p != null and p.path.size() > 0
	if not visible:
		return
	position = Vector3(p.path_goal_x, terrain.height_at(p.path_goal_x, p.path_goal_z) + 0.08, p.path_goal_z)
	_ring.scale = Vector3.ONE * (1.0 + 0.12 * sin(_t * 4.0))
