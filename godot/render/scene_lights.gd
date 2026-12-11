class_name SceneLights
extends Node3D
## Scene lights for the lighting sets (Aşama 23.7; render only). Mobile renderer budget: the sun (ArtDirector) is the
## only shadowed light; fire light = a small pool of shadowless OmniLights (theme lighting points.max) given to the
## sources nearest the golem, faded out with distance and flickering, plus cheap fake light: additive ground glow
## decals under every source (one MultiMesh, vfx shader) and particle flames / embers / smoke (VfxView sources).
## Sources: village lanterns (decor "pole" = k_lantern*), one campfire per camp (generated model + 2 torches,
## render only, no collider), house windows (L3). Skill flash lights (L3 points.skillFlash) on skill events.

const POOL: int = 8
const FLASH_POOL: int = 2

var sources: Array[Dictionary] = []
## Visible OmniLights in the last frame (bench).
var light_count: int = 0
var _lights: Array[OmniLight3D] = []
var _flash: Array[OmniLight3D] = []
var _flash_t: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
var _glow: MultiMeshInstance3D
var _glow_mat: ShaderMaterial
var _props: Node3D
var _vfx: VfxView
var _gen: WorldGen
var _t: float = 0.0
var _cfg: Dictionary = {}


func setup(gen: WorldGen, vfx: VfxView) -> void:
	_gen = gen
	_vfx = vfx
	for i: int in POOL + FLASH_POOL:
		var l: OmniLight3D = OmniLight3D.new()
		l.shadow_enabled = false
		l.omni_attenuation = 1.2
		l.light_specular = 0.2
		l.visible = false
		add_child(l)
		if i < POOL:
			_lights.append(l)
		else:
			_flash.append(l)
	_glow_mat = ShaderMaterial.new()
	_glow_mat.shader = load("res://render/shaders/vfx_add.gdshader")
	_glow_mat.set_shader_parameter("atlas", load("res://assets/gen/tex/vfx_atlas.png"))
	refresh()


## Rebuild sources, camp props and glow decals for the current theme / lighting set (theme_changed).
func refresh() -> void:
	_cfg = ArtDirector.lighting()
	if _props != null:
		_props.free()
	_props = Node3D.new()
	_props.name = "light_props"
	add_child(_props)
	sources.clear()
	var torch_xf: Array[Transform3D] = []
	var fire_xf: Array[Transform3D] = []
	var looks: Array[Layout.Inst] = _gen.layout.instances.duplicate()
	looks.append_array(_gen.village_looks["ruined"])
	var n: int = 0
	for it: Layout.Inst in looks:
		var kind: String = DecorMeshes.kind_of(it.model)
		if kind == "pole" and it.model.begins_with("k_lantern"):
			var top: float = ArtAssets.mesh(ArtAssets.kind_for("pole", it.x, it.z)).get_aabb().end.y * it.scale
			sources.append({"id": "t%d" % n, "kind": "torch", "x": it.x, "y": it.y + top * 0.86, "z": it.z})
		elif kind == "house" or kind == "house_ruin":
			sources.append({"id": "w%d" % n, "kind": "window", "x": it.x, "y": it.y + 1.2, "z": it.z})
		n += 1
	var tmesh: Mesh = _mesh("torch")
	var ttop: float = tmesh.get_aabb().end.y if tmesh != null else 2.0
	for c: Dictionary in _gen.camps:
		var x: float = float(c["x"])
		var z: float = float(c["z"])
		var y: float = _gen.terrain.height_at(x, z)
		sources.append({"id": "c" + str(c["id"]), "kind": "campfire", "x": x, "y": y, "z": z})
		fire_xf.append(Transform3D(Basis(), Vector3(x, y, z)))
		var off: float = float((c["def"] as Dictionary).get("spread", 3.0)) + 2.2
		for sx: float in [-1.0, 1.0]:
			var tx: float = x + sx * off
			var ty: float = _gen.terrain.height_at(tx, z)
			torch_xf.append(Transform3D(Basis(), Vector3(tx, ty, z)))
			sources.append({"id": "c%s%d" % [c["id"], int(sx)], "kind": "torch", "x": tx, "y": ty + ttop * 0.86, "z": z})
	_multi("campfires", _mesh("campfire"), fire_xf)
	_multi("camp_torches", tmesh, torch_xf)
	_build_glow()
	var fire_sources: Array[Dictionary] = []
	for s: Dictionary in sources:
		if s["kind"] != "window":
			fire_sources.append(s)
	if _vfx != null:
		_vfx.set_sources(fire_sources)
		_vfx.set_ambient(_cfg)


func _mesh(model: String) -> Mesh:
	var p: String = ArtAssets.path(model)
	if not ResourceLoader.exists(p):
		return null
	var root: Node = (load(p) as PackedScene).instantiate()
	var m: Mesh = ArtAssets._find(root).mesh
	root.free()
	return m


func _multi(n: String, mesh: Mesh, xfs: Array[Transform3D]) -> void:
	if mesh == null or xfs.is_empty():
		return
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i: int in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, Color(1, 1, 1))
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = n
	mmi.multimesh = mm
	mmi.material_override = ArtDirector.model_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ArtDirector.shadows_on(ArtDirector.quality) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_props.add_child(mmi)


## Additive ground glow under each source (fake light), flickering (vfx decal mode, never dies).
func _build_glow() -> void:
	var glow: Dictionary = _cfg.get("glow", {})
	var list: Array[Dictionary] = []
	for s: Dictionary in sources:
		var g: Variant = glow.get(s["kind"])
		if g is Dictionary:
			list.append(s)
	if list.is_empty():
		return
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var q: QuadMesh = QuadMesh.new()
	mm.mesh = q
	mm.instance_count = list.size()
	for i: int in list.size():
		var s: Dictionary = list[i]
		var g: Dictionary = glow[s["kind"]]
		var y: float = _gen.terrain.height_at(float(s["x"]), float(s["z"]))
		var size: float = float(g["size"])
		var fl: float = float(_cfg.get("points", {}).get("flicker", 0.2))
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.ZERO, Vector3(fl, 0.0, 1.0), Vector3(size, size, float(VfxView.MODE_DECAL))), Vector3(float(s["x"]), y + 0.02, float(s["z"]))))
		var c: Color = Color(str(g["color"]))
		c.a = float(g["alpha"])
		mm.set_instance_color(i, c)
		mm.set_instance_custom_data(i, Color(-1.0, 1.0e9, float(VfxView.CELL_GLOW), 0.0))
	_glow = MultiMeshInstance3D.new()
	_glow.name = "fire_glow"
	_glow.multimesh = mm
	_glow.material_override = _glow_mat
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 150, 800))
	_props.add_child(_glow)


## Skill events -> short flash light (L3 points.skillFlash).
func on_events(events: Array[Dictionary]) -> void:
	var f: Variant = _cfg.get("points", {}).get("skillFlash")
	if not f is Dictionary:
		return
	var fd: Dictionary = f
	for ev: Dictionary in events:
		if ev["type"] != "skill":
			continue
		var i: int = 0 if _flash_t[0] <= _flash_t[1] else 1
		var l: OmniLight3D = _flash[i]
		l.position = Vector3(float(ev["x"]), _gen.terrain.height_at(float(ev["x"]), float(ev["z"])) + 1.6, float(ev["z"]))
		l.light_color = Color(str(fd["color"]))
		l.omni_range = float(fd["range"])
		_flash_t[i] = float(fd["life"])
		l.set_meta("energy", float(fd["energy"]))
		l.set_meta("life", float(fd["life"]))
		l.visible = true


## Per frame: nearest sources get the light pool; fade with distance from the focus, flicker; flash lights decay.
func sync(dt: float, focus: Vector3) -> void:
	_t += dt
	if _glow_mat != null:
		_glow_mat.set_shader_parameter("fx_time", _t)
	var pts: Dictionary = _cfg.get("points", {})
	var cap: int = mini(int(pts.get("max", 0)), POOL)
	light_count = 0
	var fb: float = float(pts.get("fadeBegin", 28.0))
	var fl: float = float(pts.get("fadeLength", 8.0))
	var reach: float = fb + fl
	# Nearest first (few sources: simple selection, no allocation).
	var used: PackedInt32Array = PackedInt32Array()
	for k: int in cap:
		var best: int = -1
		var best_d: float = reach * reach
		for i: int in sources.size():
			var s: Dictionary = sources[i]
			if not pts.get(s["kind"]) is Dictionary or used.has(i):
				continue
			var dx: float = float(s["x"]) - focus.x
			var dz: float = float(s["z"]) - focus.z
			var d2: float = dx * dx + dz * dz
			if d2 < best_d:
				best_d = d2
				best = i
		if best < 0:
			break
		used.append(best)
		var s2: Dictionary = sources[best]
		var p: Dictionary = pts[s2["kind"]]
		var l: OmniLight3D = _lights[k]
		l.position = Vector3(float(s2["x"]), float(s2["y"]) + 0.3, float(s2["z"]))
		l.light_color = Color(str(p["color"]))
		l.omni_range = float(p["range"])
		var fade: float = 1.0 - smoothstep(fb, reach, sqrt(best_d))
		var fk: float = float(pts.get("flicker", 0.0)) if s2["kind"] != "window" else 0.0
		var wob: float = 0.5 + 0.5 * sin(_t * 7.3 + float(best) * 1.7) * sin(_t * 11.9 + float(best) * 0.9)
		l.light_energy = float(p["energy"]) * fade * (1.0 - fk * wob)
		l.visible = true
		light_count += 1
	for k: int in range(light_count, POOL):
		_lights[k].visible = false
	for i: int in FLASH_POOL:
		if _flash_t[i] <= 0.0:
			_flash[i].visible = false
			continue
		_flash_t[i] -= dt
		var life: float = float(_flash[i].get_meta("life", 0.35))
		_flash[i].light_energy = float(_flash[i].get_meta("energy", 4.0)) * clampf(_flash_t[i] / life, 0.0, 1.0)
		_flash[i].visible = _flash_t[i] > 0.0
		if _flash[i].visible:
			light_count += 1
