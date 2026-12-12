class_name VillagerView
extends RefCounted
## Villager rig (Aşama 23.6; render only): parts from assets/gen/models/villager_<variant>.scn (tools/art/make_models.gd)
## and simple procedural clips. Part order: body, head, arm_l, arm_r, leg_l, leg_r; transforms are local to the
## villager root (feet on y = 0). Clips: "idle" (breathing, head turn, arm sway), "walk" (leg / arm swing, bob).

const HIP_Y: float = 0.9
const PARTS: PackedStringArray = ["body", "head", "arm", "arm", "leg", "leg"]
const PIVOTS: Array[Vector3] = [Vector3(0, HIP_Y, 0), Vector3(0, HIP_Y + 0.62, 0), Vector3(-0.23, HIP_Y + 0.56, 0), Vector3(0.23, HIP_Y + 0.56, 0), Vector3(-0.1, HIP_Y, 0), Vector3(0.1, HIP_Y, 0)]

static var _meshes: Dictionary = {}


## Looks (Aşama 23.9): villager_1..6 (man, labourer, woman, woman with shawl, old man, old woman).
const LOOKS: int = 11
## Looks 6-10 (Aşama 25): the named NPCs (elder, smith, gatherer, merchant, trainer); body base look for the
## animation (elders hunched, old gait).
const BASE: Array[int] = [0, 1, 2, 3, 4, 5, 4, 1, 2, 0, 3]
## Forward lean per look (the elders are hunched).
const LEAN: Array[float] = [0.0, 0.02, 0.0, 0.0, 0.24, 0.18, 0.2, 0.03, 0.0, 0.02, 0.0]


static func meshes(look: int = 0) -> Dictionary:
	var p: String = ArtAssets.path("villager_%d" % (look % LOOKS + 1))
	if not _meshes.has(p):
		var d: Dictionary = {}
		var root: Node = (load(p) as PackedScene).instantiate()
		for c: Node in root.get_children():
			d[str(c.name)] = (c as MeshInstance3D).mesh
		root.free()
		_meshes[p] = d
	return _meshes[p]


## Local part transforms for a clip at time t (seconds); seed de-synchronises villagers.
static func pose(clip: String, t: float, seed_phase: float = 0.0, look: int = 0) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var leg: float = 0.0
	var arm: float = 0.0
	var bob: float = 0.0
	var head_yaw: float = 0.0
	var lean: float = 0.0
	var old: bool = BASE[look % LOOKS] == 4 or BASE[look % LOOKS] == 5
	var sway: float = 0.0
	if clip == "walk":
		var ph: float = t * (5.5 if old else 6.6) + seed_phase
		leg = sin(ph) * (0.32 if old else 0.45)
		arm = -sin(ph) * (0.18 if old else 0.32)
		bob = absf(sin(ph)) * 0.025
		lean = 0.05
		sway = sin(ph) * 0.03
	else:
		# Idle: slow breathing, weight shifting from leg to leg, occasional look around (Aşama 23.9: calmer).
		var ph2: float = t * 1.1 + seed_phase
		bob = sin(ph2 * 2.0) * 0.004
		arm = sin(ph2) * 0.03
		sway = sin(t * 0.37 + seed_phase) * 0.035
		var look_t: float = fposmod(t * 0.12 + seed_phase * 0.3, 1.0)
		head_yaw = sin(seed_phase * 3.0) * 0.5 * smoothstep(0.55, 0.65, look_t) * (1.0 - smoothstep(0.85, 0.95, look_t))
	lean += LEAN[look % LOOKS]
	for i: int in 6:
		var b: Basis = Basis()
		var o: Vector3 = PIVOTS[i] + Vector3(0, bob, 0)
		match i:
			0:
				b = Basis(Vector3.FORWARD, sway) * Basis(Vector3.RIGHT, lean)
				o.x += sway * 0.6
			1:
				b = Basis(Vector3.UP, head_yaw) * Basis(Vector3.RIGHT, -lean * 0.4)
				o += Vector3(0, -lean * 0.12, lean * 0.6)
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
