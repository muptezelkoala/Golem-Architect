extends Node3D
## Debug (Aşama 23.5, `--compare-skeleton` in user://bench_request): KayKit skeleton vs the procedural skeleton
## (tools/art/make_skeleton.gd) side by side in the game world, same camera, light, theme and enemy material.
## Left: KayKit walk + attack; right: own model walk + attack (frozen poses). HUD hidden, camera zoomed in.

var main: Node
const ZOOM: float = 4.2


func _ready() -> void:
	var p: SimEntity = Sim.world.entities[Sim.player_id]
	var right: Vector3 = Vector3(1, 0, -1).normalized()
	var front: Vector3 = Vector3(1, 0, 1).normalized()
	var base: Vector3 = Vector3(p.x, p.y, p.z) + front * 1.6
	var cfg: Dictionary = SkeletonKit.config()
	var kay: Node3D = SkeletonKit.build("cmp_kaykit", str(cfg["types"]["minion"]["model"]), str(cfg["types"]["minion"]["weapon"]))
	var mine: Node3D = SkeletonKit.build("cmp_own", str(cfg["ownModel"]), "")
	var items: Array = [
		[kay, float(cfg["scale"]), -3.1, "Walking_D_Skeletons", 0.3],
		[kay, float(cfg["scale"]), -1.5, "1H_Melee_Attack_Chop", 0.3],
		[mine, float(cfg["ownScale"]), 1.5, "Walking_D_Skeletons", 0.0],
		[mine, float(cfg["ownScale"]), 3.1, "1H_Melee_Attack_Chop", 0.3],
	]
	for it: Array in items:
		var tpl: Node3D = it[0]
		var n: Node3D = tpl.duplicate() as Node3D
		add_child(n)
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = load("res://render/shaders/enemy_skin.gdshader")
		m.set_shader_parameter("albedo_tex", SkeletonKit.albedo_of(tpl))
		ArtDirector.register(m, "enemy")
		var body: MeshInstance3D = SkeletonKit.find_skeleton(n).get_node("Body")
		body.material_override = m
		n.transform = Transform3D(Basis(Vector3.UP, PI / 4.0 + 0.45).scaled(Vector3.ONE * float(it[1])), base + right * float(it[2]))
		var ap: AnimationPlayer = SkeletonKit.find_player(n)
		ap.play(str(it[3]))
		ap.seek(float(it[4]), true)
		ap.pause()
	(main.get("hud") as Node).get_parent().set("visible", false)


func _process(_dt: float) -> void:
	var cam: Camera3D = main.get("camera")
	cam.size = ZOOM
