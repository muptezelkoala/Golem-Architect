class_name GolemPreview
extends SubViewportContainer
## Golem on its own small 3D stage (Aşama 24: Bag preview, main menu background): own World3D, one key light +
## a cold rim, drag to turn, slow turn when idle. Renders only while visible.

var auto_turn: float = 0.25
var yaw: float = -0.45
var bg: Color = UiTheme.BG
var cam_dist: float = 6.4
var _pivot: Node3D
var _dragging: bool = false
var _vp: SubViewport


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# Aşama 27: same stage language as the game at night: low cold ambient, warm fire key from the side, cold moon rim.
	env.ambient_light_color = Color("#5c6884")
	env.ambient_light_energy = 1.1
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.25
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)
	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, 32, 0)
	key.light_energy = 1.05
	key.light_color = Color("#e6c6a0")
	_vp.add_child(key)
	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 200, 0)
	rim.light_energy = 1.0
	rim.light_color = Color("#8ea4c8")
	_vp.add_child(rim)
	var cam: Camera3D = Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 1.55, cam_dist)
	_vp.add_child(cam)
	cam.look_at(Vector3(0, 1.2, 0))
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	_pivot.add_child(GolemView.new())
	var disc: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = 1.25
	cm.bottom_radius = 1.25
	cm.height = 0.04
	cm.radial_segments = 32
	disc.mesh = cm
	var dm: StandardMaterial3D = StandardMaterial3D.new()
	dm.albedo_color = Color("#22262e")
	dm.roughness = 1.0
	disc.material_override = dm
	disc.position.y = -0.02
	_vp.add_child(disc)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		yaw += (event as InputEventScreenDrag).relative.x * 0.012
		_dragging = true
		accept_event()
	elif event is InputEventScreenTouch:
		_dragging = (event as InputEventScreenTouch).pressed
		accept_event()
	elif not DisplayServer.is_touchscreen_available() and event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT != 0:
		yaw += (event as InputEventMouseMotion).relative.x * 0.012
		accept_event()


func _process(delta: float) -> void:
	if not _dragging:
		yaw += delta * auto_turn
	if _pivot != null:
		_pivot.rotation.y = yaw
