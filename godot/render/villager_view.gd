class_name VillagerView
extends RefCounted
## Villager rig (Aşama 23.6; render only): parts from assets/gen/models/villager_<variant>.scn (tools/art/make_models.gd)
## and simple procedural clips. Part order: body, head, arm_l, arm_r, leg_l, leg_r; transforms are local to the
## villager root (feet on y = 0). Clips: "idle" (breathing, head turn, arm sway), "walk" (leg / arm swing, bob).

const HIP_Y: float = 0.9
const PARTS: PackedStringArray = ["body", "head", "arm", "arm", "leg", "leg"]
const PIVOTS: Array[Vector3] = [Vector3(0, HIP_Y, 0), Vector3(0, HIP_Y + 0.62, 0), Vector3(-0.23, HIP_Y + 0.56, 0), Vector3(0.23, HIP_Y + 0.56, 0), Vector3(-0.1, HIP_Y, 0), Vector3(0.1, HIP_Y, 0)]

static var _meshes: Dictionary = {}


static func meshes() -> Dictionary:
	var p: String = ArtAssets.path("villager")
	if not _meshes.has(p):
		var d: Dictionary = {}
		var root: Node = (load(p) as PackedScene).instantiate()
		for c: Node in root.get_children():
			d[str(c.name)] = (c as MeshInstance3D).mesh
		root.free()
		_meshes[p] = d
	return _meshes[p]


## Local part transforms for a clip at time t (seconds); seed de-synchronises villagers.
static func pose(clip: String, t: float, seed_phase: float = 0.0) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var leg: float = 0.0
	var arm: float = 0.0
	var bob: float = 0.0
	var head_yaw: float = 0.0
	var lean: float = 0.0
	if clip == "walk":
		var ph: float = t * 7.0 + seed_phase
		leg = sin(ph) * 0.5
		arm = -sin(ph) * 0.4
		bob = absf(sin(ph)) * 0.035
		lean = 0.06
	else:
		var ph2: float = t * 1.6 + seed_phase
		bob = sin(ph2) * 0.008
		arm = sin(ph2) * 0.05
		head_yaw = sin(t * 0.45 + seed_phase * 1.7) * 0.35
	for i: int in 6:
		var b: Basis = Basis()
		var o: Vector3 = PIVOTS[i] + Vector3(0, bob, 0)
		match i:
			0:
				b = Basis(Vector3.RIGHT, lean)
			1:
				b = Basis(Vector3.UP, head_yaw) * Basis(Vector3.RIGHT, lean * 0.5)
			2:
				b = Basis(Vector3.RIGHT, arm) * Basis(Vector3.FORWARD, -0.08)
			3:
				b = Basis(Vector3.RIGHT, -arm) * Basis(Vector3.FORWARD, 0.08)
			4:
				b = Basis(Vector3.RIGHT, leg)
				o.y -= bob
			5:
				b = Basis(Vector3.RIGHT, -leg)
				o.y -= bob
		out.append(Transform3D(b, o))
	return out
