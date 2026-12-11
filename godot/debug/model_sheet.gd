class_name ModelSheet
extends Node3D
## Model selection sheet (Aşama 23.6, debug): one family, rows V1 / V2 / V3, columns = angles (ön, yan, arka, 3/4)
## and, for characters, walk / attack frames; dark neutral background, studio light. Launch: --model-sheet <family>
## (golem, skeleton, villager, house, bridge, trees, trees2, rocks, ruins, props, loot). Output via screenshot
## (tools/art/device-shot). Models load straight from assets/gen/models (variant per row), never from choices.json.

const GEN: String = "res://assets/gen/models/"
const ANG: Dictionary = {"ön": 0.0, "yan": 90.0, "arka": 180.0, "3/4": -40.0}
const CELL: float = 4.0

var family: String
var _cam: Camera3D
var _labels: Array = []
var _cols: int = 1


func _init(p_family: String) -> void:
	family = p_family


## Columns per family: [header, [[item, yaw, pose], ...]]; item = model name, "golem", "skeleton", "villager",
## "bridge"; pose = "" | "walk" | "attack" | "idle" | "glow:<hex>".
func _columns() -> Array:
	var four: Callable = func(item: String) -> Array:
		var out: Array = []
		for a: String in ["ön", "yan", "arka", "3/4"]:
			out.append([a, [[item, ANG[a], ""]]])
		return out
	var cols: Array = []
	match family:
		"golem", "skeleton":
			cols = four.call(family)
			cols.append(["yürüme", [[family, -40.0, "walk"]]])
			cols.append(["saldırı", [[family, -40.0, "attack"]]])
		"villager":
			cols = four.call("villager")
			cols.append(["yürüme", [["villager", -40.0, "walk"]]])
			cols.append(["bekleme", [["villager", -40.0, "idle"]]])
		"house":
			cols = four.call("house")
			cols.append(["harap 3/4", [["house_ruin", -40.0, ""]]])
			cols.append(["harap arka", [["house_ruin", 140.0, ""]]])
		"bridge":
			cols = four.call("bridge")
		"trees":
			cols = four.call("tree_pine")
			cols.append(["ölü ağaç", [["tree_dead", -40.0, ""]]])
			cols.append(["kömürleşmiş", [["tree_charred", -40.0, ""]]])
		"trees2":
			cols = four.call("tree_gnarled")
			cols.append(["funda + çalı", [["tree_heath", -40.0, ""], ["tree_shrub", -40.0, ""]]])
			cols.append(["ot + kütük", [["tree_tuft", -40.0, ""], ["tree_stump", -40.0, ""]]])
		"rocks":
			cols = four.call("rock_boulder")
			cols.append(["levha + kıymık", [["rock_slab", -40.0, ""], ["rock_shard", -40.0, ""]]])
			cols.append(["blok", [["ruin_block", -40.0, ""]]])
		"ruins":
			cols = four.call("ruin_arch")
			cols.append(["sütun 3/4", [["ruin_column", -40.0, ""]]])
			cols.append(["sütun yan", [["ruin_column", 90.0, ""]]])
		"props":
			cols = four.call("well")
			cols.append(["kapı", [["gate", -30.0, ""]]])
			cols.append(["çit + meşale", [["fence", -30.0, ""], ["torch", -30.0, ""]]])
		"loot":
			for a: String in ["ön", "yan", "arka", "3/4"]:
				cols.append([a, [["loot_limb", ANG[a], "glow:#a8b0b8"]]])
			cols.append(["nadir", [["loot_limb", -40.0, "glow:#4aa3ff"]]])
			cols.append(["efsanevi", [["loot_limb", -40.0, "glow:#ffae3a"]]])
	return cols


func _ready() -> void:
	ArtDirector.ensure_materials()
	# Theme grading of the default style (no environment): models look as in game.
	var art: ArtDirector = ArtDirector.new()
	add_child(art)
	art.apply(ArtDirector.default_theme())
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#1c1d21")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8d929c")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 16.0
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.light_color = Color("#efe9df")
	key.light_energy = 1.5
	key.rotation_degrees = Vector3(-35, -30, 0)
	add_child(key)
	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.light_color = Color("#9fb6d8")
	rim.light_energy = 1.2
	rim.rotation_degrees = Vector3(-20, 160, 0)
	add_child(rim)
	var cols: Array = _columns()
	var n: int = cols.size()
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.rotation_degrees = Vector3(-12, 0, 0)
	_cols = n
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_fit_camera()
	_cam.position = _cam.basis * Vector3(0, 0.08 * CELL, 50.0)
	add_child(_cam)
	_cam.current = true
	var right: Vector3 = _cam.basis.x
	var up: Vector3 = _cam.basis.y
	var cl: CanvasLayer = CanvasLayer.new()
	add_child(cl)
	for row: int in 3:
		var variant: String = "V%d" % (row + 1)
		for col: int in n:
			var items: Array = cols[col][1]
			var center: Vector3 = right * (float(col) - float(n - 1) * 0.5) * CELL + up * (1.0 - float(row)) * CELL
			for ii: int in items.size():
				var it: Array = items[ii]
				var off: float = (float(ii) - float(items.size() - 1) * 0.5) * CELL * 0.46
				var node: Node3D = _make(str(it[0]), variant, str(it[2]))
				var fit: float = (0.82 if items.size() == 1 else 0.44) * CELL / _extent(str(it[0]), node)
				node.scale = Vector3.ONE * fit
				node.rotation.y = deg_to_rad(float(it[1]))
				node.position = center + right * off - up * CELL * 0.4
		_label(cl, "%s-%s" % [family, variant], right * (-float(n) * 0.5 * CELL) + up * ((1.0 - float(row)) * CELL + CELL * 0.38), 22, 0.0)
	for col: int in n:
		_label(cl, str(cols[col][0]), right * (float(col) - float(n - 1) * 0.5) * CELL + up * (1.5 * CELL + 0.05 * CELL), 20, 0.5)
	_label(cl, "Golem Architect · model sheet · %s · V1 / V2 / V3 (seçim: data/art/choices.json)" % family, Vector3.ZERO, 18, -1.0)


func _label(cl: CanvasLayer, text: String, world: Vector3, size: int, center: float) -> void:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("#c9c6bf"))
	cl.add_child(l)
	_labels.append([l, world, center])


## Camera size from the current window (the window may still be resizing to fullscreen after _ready).
func _fit_camera() -> void:
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = vs.x / maxf(1.0, vs.y)
	_cam.size = maxf(3.3 * CELL, float(_cols) * CELL * 1.02 / aspect)


func _process(_dt: float) -> void:
	_fit_camera()
	for e: Array in _labels:
		var l: Label = e[0]
		if float(e[2]) < 0.0:
			l.position = Vector2(16, get_viewport().get_visible_rect().size.y - 34)
			continue
		var p: Vector2 = _cam.unproject_position(e[1])
		l.position = p - Vector2(l.size.x * float(e[2]), l.size.y * 0.5)


## Largest extent (height or horizontal diagonal) of a model, so any yaw fits the cell.
func _extent(item: String, node: Node3D) -> float:
	match item:
		"golem":
			return 2.7
		"skeleton":
			return 1.95
		"villager":
			return 1.8
	var a: AABB = _aabb(node, Transform3D())
	return maxf(a.size.y, Vector2(a.size.x, a.size.z).length() * 0.9)


func _aabb(n: Node, xf: Transform3D) -> AABB:
	var out: AABB = AABB()
	var first: bool = true
	for c: Node in n.get_children():
		if c is MeshInstance3D:
			var b: AABB = (xf * (c as MeshInstance3D).transform) * (c as MeshInstance3D).mesh.get_aabb()
			out = b if first else out.merge(b)
			first = false
	return out


func _make(item: String, variant: String, pose: String) -> Node3D:
	ArtAssets.overrides[ArtAssets.family_of(item) if ArtAssets.family_of(item) != "" else item] = variant
	var root: Node3D = Node3D.new()
	add_child(root)
	match item:
		"golem":
			var g: GolemView = GolemView.new()
			root.add_child(g)
			g.pose(PI * 0.5 if pose == "walk" else 0.0, 0.35 if pose == "attack" else -1.0)
			g._light.visible = false
		"skeleton":
			var t: Node3D = SkeletonKit.template("minion").duplicate() as Node3D
			root.add_child(t)
			var body: MeshInstance3D = SkeletonKit.find_skeleton(t).get_node("Body")
			body.material_override = SkeletonKit.material("minion", "res://render/shaders/enemy_skin.gdshader")
			var p: AnimationPlayer = SkeletonKit.find_player(t)
			var key: String = "attack" if pose == "attack" else ("walk" if pose == "walk" else "idle")
			var clip: String = SkeletonKit.clip_name("minion", key)
			p.play(clip)
			p.seek(SkeletonKit.length("minion", key) * (SkeletonKit.strike("minion") if pose == "attack" else 0.25), true)
			p.pause()
		"villager":
			var ms: Dictionary = VillagerView.meshes()
			var ps: Array[Transform3D] = VillagerView.pose("walk" if pose == "walk" else "idle", 0.224 if pose == "walk" else 1.0)
			for i: int in 6:
				var mi: MeshInstance3D = MeshInstance3D.new()
				mi.mesh = ms[VillagerView.PARTS[i]]
				mi.material_override = ArtDirector.model_mat
				mi.transform = ps[i]
				root.add_child(mi)
		"bridge":
			var parts: Dictionary = _parts(GEN + "bridge_%s.scn" % variant.to_lower())
			for s: int in 3:
				var z: float = (float(s) - 1.0) * 1.0
				_mi(root, parts["deck"], Transform3D(Basis.from_scale(Vector3(2.4, 1, 1)), Vector3(0, 0.6, z)))
				for side: float in [-1.0, 1.0]:
					_mi(root, parts["rail"], Transform3D(Basis(), Vector3(side * 1.32, 0.6, z)))
			for side: float in [-1.0, 1.0]:
				for z2: float in [-1.5, 1.5]:
					_mi(root, parts["post"], Transform3D(Basis(), Vector3(side * 1.32, 0.6, z2)))
		_:
			var parts2: Dictionary = _parts(GEN + "%s_%s.scn" % [item, variant.to_lower()])
			var mesh: Mesh = parts2["mesh"]
			if pose.begins_with("glow:"):
				var mm: MultiMesh = MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_colors = true
				mm.use_custom_data = true
				mm.mesh = mesh
				mm.instance_count = 1
				mm.set_instance_transform(0, Transform3D())
				mm.set_instance_color(0, Color(1, 1, 1))
				var gc: Color = Color(pose.substr(5))
				gc.a = 3.0
				mm.set_instance_custom_data(0, gc)
				var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
				mmi.multimesh = mm
				var lm: ShaderMaterial = ShaderMaterial.new()
				lm.shader = load("res://render/shaders/loot.gdshader")
				mmi.material_override = lm
				root.add_child(mmi)
				var ref: MeshInstance3D = MeshInstance3D.new()
				ref.mesh = mesh
				ref.visible = false
				root.add_child(ref)
			else:
				_mi(root, mesh, Transform3D())
	# Centre decor models on their footprint (base stays on y = 0).
	if item not in ["golem", "skeleton", "villager"]:
		var a: AABB = _aabb(root, Transform3D())
		for c: Node in root.get_children():
			(c as Node3D).position -= Vector3(a.position.x + a.size.x * 0.5, a.position.y, a.position.z + a.size.z * 0.5)
	return root


func _parts(path: String) -> Dictionary:
	var d: Dictionary = {}
	var r: Node = (load(path) as PackedScene).instantiate()
	for c: Node in r.get_children():
		d[str(c.name)] = (c as MeshInstance3D).mesh
	r.free()
	return d


func _mi(root: Node3D, mesh: Mesh, xf: Transform3D) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = xf
	mi.material_override = ArtDirector.model_mat
	root.add_child(mi)
