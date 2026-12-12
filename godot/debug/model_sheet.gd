class_name ModelSheet
extends Node3D
## Model sheet (Aşama 23.6, debug; Aşama 23.8: one model per family, no variant rows): columns = angles (ön, yan,
## arka, 3/4) and, for characters, walk / attack frames; dark neutral background, studio light. Launch:
## --model-sheet <family>: golem, villager, house, bridge, trees, rocks, ruins, props (one row each), enemies (one row
## per look used in game, data/art/choices.json enemies), legion (Aşama 23.9: 4 types x 8 looks grid), future (Risen / Bone Archer / Shieldbearer / Legion Captain /
## Bone Hound; model sheet only). Output via screenshot (tools/art/device-shot).

const GEN: String = "res://assets/gen/models/"
const ANG: Dictionary = {"ön": 0.0, "yan": 90.0, "arka": 180.0, "3/4": -40.0}
const CELL: float = 4.0
const PILOTS: Array[String] = ["golem", "ruin_wall", "ruin_wall_b", "ruin_gate", "cart", "cliff_rock", "cliff_rock_b", "rock_boulder", "rock_slab"]

var family: String
var _cam: Camera3D
var _labels: Array = []
var _cols: int = 1
var _nrows: int = 3


func _init(p_family: String) -> void:
	family = p_family


## Columns per family: [header, [[item, yaw, pose], ...]]; item = model name, "golem", "enemy", "villager",
## "bridge"; pose = "" | "walk" | "attack" | "idle" | "glow:<hex>".
func _columns() -> Array:
	var four: Callable = func(item: String) -> Array:
		var out: Array = []
		for a: String in ["ön", "yan", "arka", "3/4"]:
			out.append([a, [[item, ANG[a], ""]]])
		return out
	var cols: Array = []
	match family:
		"golem":
			cols = four.call(family)
			cols.append(["yürüme", [[family, -40.0, "walk"]]])
			cols.append(["saldırı", [[family, -40.0, "attack"]]])
		"enemies", "future":
			cols = four.call("enemy")
			cols.append(["yürüme", [["enemy", -40.0, "walk"]]])
			cols.append(["saldırı", [["enemy", -40.0, "attack"]]])
		"legion":
			# Aşama 23.9: every in-game look, 4 sim types (rows) x 8 looks (columns), 3/4 view.
			for k: int in 8:
				cols.append(["V%d" % (k + 1), [["enemy", -35.0, ""]]])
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
			cols = four.call("tree_dead")
			cols.append(["kuru B + C", [["tree_dead_b", -40.0, ""], ["tree_dead_c", -40.0, ""]]])
			cols.append(["iğne yapraklı", [["tree_pine", -40.0, ""]]])
			cols.append(["funda + kütük + gövde", [["tree_heath", -40.0, ""], ["tree_stump", -40.0, ""], ["tree_log", -40.0, ""]]])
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
			cols.append(["çit + direk", [["fence", -30.0, ""], ["post", -30.0, ""]]])
		# Aşama 27 props (tools/art/make_props.gd), one 3/4 column per model.
		"camp":
			for m: String in ["tent", "palisade", "cart", "crate", "barrel", "cage", "brazier"]:
				cols.append([m, [[m, -35.0, ""]]])
		"lights":
			for m: String in ["torch_post", "lamp_post", "brazier", "banner_legion", "banner_town"]:
				cols.append([m, [[m, -35.0, ""]]])
		"nature":
			for m: String in ["tree_autumn", "tree_autumn_b", "bush_autumn", "tree_pine", "cliff_rock", "cliff_rock_b"]:
				cols.append([m, [[m, -35.0, ""]]])
		"gothic":
			for m: String in ["ruin_wall", "ruin_wall_b", "ruin_gate", "ruin_column"]:
				cols.append([m, [[m, -35.0, ""]]])
		"tower":
			cols.append(["tower_corrupt", [["tower_corrupt", -35.0, ""]]])
		# Aşama 28 PBR pilots: old (vertex colour) row above the new (tools/art/make-pbr) row.
		"pilots":
			for m: String in PILOTS:
				cols.append([m, [[m, -35.0, ""]]])
		"pilots_close":
			for m: String in ["golem", "ruin_wall", "cart", "cliff_rock"]:
				cols.append([m, [[m, -35.0, ""]]])
	return cols


func _ready() -> void:
	ArtDirector.ensure_materials()
	# Theme grading of the default style (no environment): models look as in game.
	var art: ArtDirector = ArtDirector.new()
	add_child(art)
	art.apply()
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
	_cam.position = _cam.basis * Vector3(0, 0.3 * CELL, 50.0)
	add_child(_cam)
	_cam.current = true
	var right: Vector3 = _cam.basis.x
	var up: Vector3 = _cam.basis.y
	var cl: CanvasLayer = CanvasLayer.new()
	add_child(cl)
	var rows: Array = _rows()
	_nrows = rows.size()
	_fit_camera()
	for row: int in rows.size():
		var variant: String = str(rows[row][1])
		var ry: float = float(rows.size() - 1) * 0.5 - float(row)
		for col: int in n:
			var items: Array = cols[col][1]
			var center: Vector3 = right * (float(col) - float(n - 1) * 0.5) * CELL + up * ry * CELL
			for ii: int in items.size():
				var it: Array = items[ii]
				var off: float = (float(ii) - float(items.size() - 1) * 0.5) * CELL * 0.46
				var node: Node3D = _make(str(it[0]), variant if family != "legion" else "%s_v%d" % [variant, col + 1], str(it[2]))
				var fit: float = (0.82 if items.size() == 1 else 0.44) * CELL / _extent(str(it[0]), node)
				node.scale = Vector3.ONE * fit
				node.rotation.y = deg_to_rad(float(it[1]))
				node.position = center + right * off - up * CELL * 0.4
		_label(cl, str(rows[row][0]), right * (-float(n) * 0.5 * CELL) + up * (ry * CELL + CELL * 0.38), 22, 0.0)
	for col: int in n:
		_label(cl, str(cols[col][0]), right * (float(col) - float(n - 1) * 0.5) * CELL + up * ((float(rows.size() - 1) * 0.5 + 0.5) * CELL + 0.05 * CELL), 20, 0.5)
	_label(cl, "Golem Architect · model sheet · %s · %s (seçim: data/art/choices.json)" % [family, " / ".join(rows.map(func(r: Array) -> String: return str(r[0])))], Vector3.ZERO, 18, -1.0)


## Rows: [label, variant]; world families one row; enemies: one row per look in game; future: one row per type.
func _rows() -> Array:
	var out: Array = []
	if family == "future":
		var fut: Dictionary = Data.json("art/enemies")["future"]
		for k: String in fut:
			out.append(["future-" + str(fut[k]["name"]).to_lower().replace(" ", "-"), str(fut[k]["look"])])
		return out
	if family == "villager":
		for k: int in VillagerView.LOOKS:
			out.append(["villager %d" % (k + 1), str(k + 1)])
		return out
	if family == "legion":
		for t: String in ["minion", "rogue", "warrior", "mage"]:
			out.append([str(Data.json("art/enemies")["types"][t]["name"]), t])
		return out
	if family == "enemies":
		var types: Dictionary = Data.json("art/enemies")["types"]
		for t: String in types:
			for look: String in SkeletonKit.looks(t):
				out.append(["enemy-%s-%s" % [str(types[t]["name"]).to_lower(), look.substr(look.rfind("_v") + 1).to_upper()], look])
		return out
	if family.begins_with("pilots"):
		return [["eski (Aşama 27)", "old"], ["yeni (Aşama 28 PBR)", "new"]]
	return [[family, "V1"]]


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
	_cam.size = maxf((float(_nrows) + 0.8) * CELL, float(_cols) * CELL * 1.02 / aspect)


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
		"enemy":
			return 2.15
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
	var root: Node3D = Node3D.new()
	add_child(root)
	if family.begins_with("pilots"):
		_pilot(root, item, variant == "old")
		if item != "golem":
			var pa: AABB = _aabb(root, Transform3D())
			for c: Node in root.get_children():
				(c as Node3D).position -= Vector3(pa.position.x + pa.size.x * 0.5, pa.position.y, pa.position.z + pa.size.z * 0.5)
		return root
	match item:
		"golem":
			var g: GolemView = GolemView.new()
			root.add_child(g)
			g.pose(PI * 0.5 if pose == "walk" else 0.0, 0.35 if pose == "attack" else -1.0)
		"enemy":
			# Enemy and future rows carry the look id.
			var look: String = variant
			var t: Node3D = SkeletonKit.template_look(look).duplicate() as Node3D
			# The hound is drawn 1.5x (small next to a man; the sheet is for its shape).
			t.scale = Vector3.ONE * SkeletonKit.look_scale(look) * (1.5 if look.begins_with("hound") else 1.0)
			root.add_child(t)
			var body: MeshInstance3D = SkeletonKit.find_skeleton(t).get_node("Body")
			body.material_override = SkeletonKit.material_look(look, "res://render/shaders/enemy_skin.gdshader")
			var p: AnimationPlayer = SkeletonKit.find_player(t)
			var ctype: String = SkeletonKit.look_type(look)
			if not (SkeletonKit.config()["types"] as Dictionary).has(ctype):
				ctype = "minion"
			var key: String = "attack" if pose == "attack" else ("walk" if pose == "walk" else "idle")
			var clip: String = SkeletonKit.clip_name(ctype, key)
			p.play(clip)
			p.seek(p.get_animation(clip).length * (SkeletonKit.strike(ctype) if pose == "attack" else 0.25), true)
			p.pause()
		"villager":
			var vl: int = maxi(0, variant.to_int() - 1)
			var ms: Dictionary = VillagerView.meshes(vl)
			var ps: Array[Transform3D] = VillagerView.pose("walk" if pose == "walk" else "idle", 0.224 if pose == "walk" else 1.0, 0.0, vl)
			for i: int in 6:
				var mi: MeshInstance3D = MeshInstance3D.new()
				mi.mesh = ms[VillagerView.PARTS[i]]
				mi.material_override = ArtDirector.model_mat
				mi.transform = ps[i]
				root.add_child(mi)
		"bridge":
			var parts: Dictionary = _parts(ArtAssets.path("bridge"))
			for s: int in 3:
				var z: float = (float(s) - 1.0) * 1.0
				_mi(root, parts["deck"], Transform3D(Basis.from_scale(Vector3(2.4, 1, 1)), Vector3(0, 0.6, z)))
				for side: float in [-1.0, 1.0]:
					_mi(root, parts["rail"], Transform3D(Basis(), Vector3(side * 1.32, 0.6, z)))
			for side: float in [-1.0, 1.0]:
				for z2: float in [-1.5, 1.5]:
					_mi(root, parts["post"], Transform3D(Basis(), Vector3(side * 1.32, 0.6, z2)))
		_:
			var parts2: Dictionary = _parts(ArtAssets.path(item))
			var mesh: Mesh = parts2["mesh"]
			_mi(root, mesh, Transform3D())
	# Centre decor models on their footprint (base stays on y = 0).
	if item not in ["golem", "enemy", "villager"]:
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


## Pilot row item: old = the Aşama 27 vertex-colour model (assets/gen/models, golem with its triplanar rock shader),
## new = the PBR glTF (surface family materials; golem = GolemView).
func _pilot(root: Node3D, item: String, old: bool) -> void:
	if item == "golem" and not old:
		root.add_child(GolemView.new())
		return
	if not old:
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = ArtAssets.model_mesh(item)
		root.add_child(mi)
		return
	var parts: Dictionary = _parts(GEN + item + ".scn")
	if item != "golem":
		_mi(root, parts["mesh"], Transform3D())
		return
	var gm: ShaderMaterial = ShaderMaterial.new()
	gm.shader = load("res://render/shaders/golem.gdshader")
	gm.set_shader_parameter("rock_tex", load("res://assets/gen/tex/rock_albedo.png"))
	gm.set_shader_parameter("art_brightness", 2.0)
	gm.set_shader_parameter("art_tint", Color("#9a9ca2"))
	gm.set_shader_parameter("art_saturation", 0.42)
	var lay: Array = [["body", Vector3(0, 1.25, 0)], ["head", Vector3(0, 1.91, 0.06)], ["arm", Vector3(-0.9, 1.62, 0)], ["arm", Vector3(0.9, 1.62, 0)], ["leg", Vector3(-0.34, 0.82, 0)], ["leg", Vector3(0.34, 0.82, 0)]]
	for e: Array in lay:
		var mi2: MeshInstance3D = MeshInstance3D.new()
		mi2.mesh = parts[e[0]]
		mi2.position = e[1]
		mi2.material_override = gm
		root.add_child(mi2)
