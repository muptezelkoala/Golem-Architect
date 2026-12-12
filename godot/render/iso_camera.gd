class_name IsoCamera
extends Camera3D
## Orthographic isometric camera locked onto a target (port of src/render/IsoCamera.ts):
## yaw 45°, pitch atan(1/√2) (true isometric), distance 40; view width clamp(13·aspect, 21, 25).

const BASE_HEIGHT: float = 13.0
const MIN_WIDTH: float = 21.0
const MAX_WIDTH: float = 25.0
const DISTANCE: float = 40.0

var offset: Vector3 = Vector3.ZERO
var view_width: float = 21.0
var view_height: float = 13.0
## Aşama 27 dialogue close-up: 1 = normal, < 1 = closer (ortho size scale).
var zoom: float = 1.0
## Debug (--zoom Z, screenshots): extra scale on top of zoom.
var debug_zoom: float = 1.0


func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	keep_aspect = KEEP_HEIGHT
	near = 0.1
	far = 200.0
	var yaw: float = PI / 4.0
	var pitch: float = atan(1.0 / sqrt(2.0))
	offset = Vector3(sin(yaw) * cos(pitch) * DISTANCE, sin(pitch) * DISTANCE, cos(yaw) * cos(pitch) * DISTANCE)
	get_viewport().size_changed.connect(_resize)
	_resize()


func _resize() -> void:
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = vs.x / maxf(1.0, vs.y)
	view_width = clampf(BASE_HEIGHT * aspect, MIN_WIDTH, MAX_WIDTH)
	view_height = view_width / aspect
	size = view_height * zoom * debug_zoom


func follow(target: Vector3, lift: float = 0.0) -> void:
	size = view_height * zoom * debug_zoom
	global_position = target + offset
	look_at(target, Vector3.UP)
	# lift > 0 moves the subject up the screen (fraction of the view height), e.g. above the dialogue panel.
	if lift != 0.0:
		global_position -= global_transform.basis.y * size * lift
