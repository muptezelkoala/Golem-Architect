extends Node3D
## Debug-only enemy load bench (variant A: one MultiMesh per enemy type). 32 / 64 / 128 / 256 enemies,
## 10 s each, walking in place; prints "GOLEM_ENEMY_BENCH n fps low1". Not in release exports (debug/*).

const COUNTS: PackedInt32Array = [32, 64, 128, 256]
const STEP_SEC: float = 10.0

var _view: EnemyView
var _world: SimWorld
var _idx: int = 0
var _t: float = 0.0
var _frames: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	var cam: IsoCamera = IsoCamera.new()
	add_child(cam)
	cam.current = true
	cam.follow(Vector3.ZERO)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, 30, 0)
	add_child(light)
	var ground: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(80, 80)
	ground.mesh = plane
	var gm: StandardMaterial3D = StandardMaterial3D.new()
	gm.albedo_color = Color("#a9bf92")
	ground.material_override = gm
	add_child(ground)
	_view = EnemyView.new()
	add_child(_view)
	_spawn(COUNTS[0])


func _spawn(n: int) -> void:
	_world = SimWorld.new(1)
	_world.enemies_def = Data.json("enemies")
	var types: PackedStringArray = ["minion", "rogue", "warrior", "mage"]
	var side: int = ceili(sqrt(float(n)))
	for i: int in n:
		var e: SimEntity = _world.spawn_enemy(types[i % 4], (float(i % side) - float(side) * 0.5) * 1.2, (float(i / side) - float(side) * 0.5) * 1.2)
		e.spawn_ticks = 0


func _process(delta: float) -> void:
	for e: SimEntity in _world.entities.values():
		e.prev_facing = e.facing
		e.facing += delta * 1.5
	_view.sync(_world, 1.0)
	_t += delta
	if _t > 1.0:
		_frames.append(delta)
	if _t >= STEP_SEC:
		var s: PackedFloat32Array = _frames.duplicate()
		s.sort()
		var total: float = 0.0
		for f: float in _frames:
			total += f
		var worst: int = maxi(1, s.size() / 100)
		var low: float = 0.0
		for i: int in worst:
			low += s[s.size() - 1 - i]
		print("GOLEM_ENEMY_BENCH %d fps %.1f low1 %.1f" % [COUNTS[_idx], float(_frames.size()) / total, float(worst) / low])
		_idx += 1
		_t = 0.0
		_frames.clear()
		if _idx >= COUNTS.size():
			get_tree().quit()
			return
		_spawn(COUNTS[_idx])
