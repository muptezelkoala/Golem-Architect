class_name IsoCamera
extends Camera3D
## Game camera locked onto a target. Aşama 29: narrow-FOV perspective at a lower angle (data/art/view.json "camera":
## fov, pitch, yaw) instead of the true-isometric ortho of the TS port: depth toward the horizon, foreground
## silhouettes, distant layers fade in the fog. The distance is derived so the view height at the target stays the
## old framing (width clamp(13·aspect, 21, 25)): combat around the golem reads the same.

const BASE_HEIGHT: float = 13.0
const MIN_WIDTH: float = 21.0
const MAX_WIDTH: float = 25.0
## Fallback camera-to-target distance (fog depth before the camera exists); the live value is `distance`.
const DISTANCE: float = 30.0

## Camera-to-target distance of the current framing (fog depth offset, ArtDirector / DayNight).
static var distance: float = DISTANCE

var offset: Vector3 = Vector3.ZERO
var view_width: float = 21.0
var view_height: float = 13.0
## Aşama 27 dialogue close-up: 1 = normal, < 1 = closer (distance scale).
var zoom: float = 1.0
## Debug (--zoom Z, screenshots): extra scale on top of zoom.
var debug_zoom: float = 1.0
var _dir: Vector3 = Vector3.ONE.normalized()
var _tan_half: float = 0.25
var _macro_dist: float = -1.0


func _ready() -> void:
	var cfg: Dictionary = Data.json("art/view").get("camera", {})
	projection = PROJECTION_PERSPECTIVE
	keep_aspect = KEEP_HEIGHT
	fov = float(cfg.get("fov", 28.0))
	near = float(cfg.get("near", 1.0))
	far = float(cfg.get("far", 220.0))
	var yaw: float = deg_to_rad(float(cfg.get("yaw", 45.0)))
	var pitch: float = deg_to_rad(float(cfg.get("pitch", 30.0)))
	_dir = Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	StickMath.pitch_sin = sin(pitch)
	_tan_half = tan(deg_to_rad(fov) * 0.5)
	get_viewport().size_changed.connect(_resize)
	_resize()


func _resize() -> void:
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = vs.x / maxf(1.0, vs.y)
	view_width = clampf(BASE_HEIGHT * aspect, MIN_WIDTH, MAX_WIDTH)
	view_height = view_width / aspect
	_update_offset()


func _update_offset() -> void:
	var d: float = view_height * 0.5 / _tan_half
	distance = d
	offset = _dir * d * zoom * debug_zoom
	# Görev 06: the terrain's near (full blend) / far (baked macro) split follows the live framing distance
	var md: float = d * zoom * debug_zoom
	if ArtDirector.terrain_mat != null and not is_equal_approx(md, _macro_dist):
		_macro_dist = md
		ArtDirector.terrain_mat.set_shader_parameter("macro_dist", md)


## Görev 32a scripted scene override (render only): while a scene drives the camera, it frames the scene point at
## the scene zoom (ScenePlayer eases the path between camera steps); after the scene it eases back to the follow
## target over SCENE_RETURN_S.
const SCENE_RETURN_S: float = 0.8
var _scene_pt: Vector3 = Vector3.ZERO
var _scene_zoom: float = 1.0
var _scene_w: float = 0.0


func set_scene(point: Vector3, z: float) -> void:
	_scene_pt = point
	_scene_zoom = z
	_scene_w = 1.0


## 0..1 (eased) share of the scene framing.
func scene_weight() -> float:
	return _scene_w * _scene_w * (3.0 - 2.0 * _scene_w)


## The follow target blended toward the scene point (sets zoom); `active` = a scene camera step is in control.
func scene_target(target: Vector3, dt: float, active: bool) -> Vector3:
	if not active:
		_scene_w = move_toward(_scene_w, 0.0, dt / SCENE_RETURN_S)
	if _scene_w <= 0.0:
		return target
	var e: float = scene_weight()
	zoom = lerpf(zoom, _scene_zoom, e)
	return target.lerp(_scene_pt, e)


func follow(target: Vector3, lift: float = 0.0) -> void:
	_update_offset()
	global_position = target + offset
	look_at(target, Vector3.UP)
	# lift > 0 moves the subject up the screen (fraction of the view height at the target), e.g. above the dialogue panel.
	if lift != 0.0:
		global_position -= global_transform.basis.y * view_height * zoom * debug_zoom * lift
