class_name SceneLights
extends Node3D
## Fire light (Aşama 23.7; Aşama 27: camp fires, burning village fires, braziers, torches (camps, village gates, bridge
## ends, roadside), village lamps once the village is repaired; render only; the world props view is a child here). Mobile renderer budget: the sun / moon (DayNight) is the only shadowed light; fire light = a pool of
## at most points.max (4) shadowless OmniLights given to the fires nearest the golem, faded out with distance and
## flickering; cheap fake light: additive ground glow decals under every fire (one MultiMesh, vfx shader) and
## particle flames / embers / smoke (VfxView sources). Fires: one per camp (generated campfire model, no collider);
## while the village is invaded (port flag villageState), up to 3 ruined houses burn. Night strength: DayNight sets
## fire_scale (fires read stronger at night, weaker by day).

const POOL: int = 8
const FLASH_POOL: int = 2

var sources: Array[Dictionary] = []
## Görev 20g: static sources (camp fires, prop lights, falls); the village sources are appended per refresh.
var _base: Array[Dictionary] = []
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
## Fire light multiplier from the day-night cycle (1 at night, ~0.35 at noon).
var fire_scale: float = 1.0
## Aşama 27 world props (tents, banners, torches, ruins, tower, cliff rocks).
var props_view: WorldProps
## Flame height above the ground per light kind and prop model offset (torch head, brazier bowl, lantern).
const PRIORITY: Dictionary = {"campfire": 1.4, "villageFire": 1.4, "brazier": 1.2, "torch": 1.0, "lamp": 1.0}
const FLAME: Dictionary = {"torch": Vector3(0, 2.3, 0.22), "brazier": Vector3(0, 1.22, 0), "lamp": Vector3(0.55, 2.14, 0)}
## State / stage / fire-on key of the village sources last built (a change rebuilds them).
var _village_key: String = ""
## Aşama 30.5+31: how many of the pooled fire lights cast shadows (quality table localShadows, High 2).
var _local_shadows: int = 0


func setup(gen: WorldGen, vfx: VfxView) -> void:
	_gen = gen
	_vfx = vfx
	_local_shadows = 0 if "nolocalsh" in ArtDirector.diag else int(ArtDirector.quality_settings().get("localShadows", 0))
	for i: int in POOL + FLASH_POOL:
		var l: OmniLight3D = OmniLight3D.new()
		l.shadow_enabled = false
		# Aşama 32 (31.1 leftover): flatter falloff = wider warm pool on the ground at the same range (no extra lit
		# objects, no extra overdraw); theme points.attenuation (31.1: 1.0)
		l.omni_attenuation = float(_cfg.get("points", {}).get("attenuation", 1.0)) if _cfg is Dictionary else 1.0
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
	props_view = WorldProps.new()
	props_view.name = "world_props"
	add_child(props_view)
	props_view.setup(gen, ArtDirector.quality)
	refresh()


## Rebuild fires, camp props and glow decals (theme_changed). Görev 20g: `full = false` (village state change) keeps the
## static camp / prop-light sources and the campfire models (they never depend on the village) and rebuilds only the
## village sources and the glow decals (the full rebuild re-queried terrain height for every source, 139 ms on the Realme 8).
func refresh(full: bool = true) -> void:
	var t: int = FrameProf.now()
	_cfg = ArtDirector.lighting()
	full = full or _props == null
	if full:
		if _props != null:
			_props.free()
		_props = Node3D.new()
		_props.name = "light_props"
		add_child(_props)
		_glow = null
		_base.clear()
		var fire_xf: Array[Transform3D] = []
		for c: Dictionary in _gen.camps:
			var x: float = float(c["x"])
			var z: float = float(c["z"])
			var y: float = _gen.terrain.height_at(x, z)
			_base.append({"id": "c" + str(c["id"]), "kind": "campfire", "x": x, "y": y, "z": z})
			fire_xf.append(Transform3D(Basis(), Vector3(x, y, z)))
		# Prop lights (braziers, torches): flame point = prop transform * model offset.
		if _gen.props != null:
			var pi: int = 0
			for l: Dictionary in _gen.props.lights:
				var off: Vector3 = FLAME.get(str(l["kind"]), Vector3(0, 1.0, 0))
				var b: Basis = Basis(Vector3.UP, float(l["yaw"])).scaled(Vector3.ONE * float(l["scale"]))
				var p: Vector3 = Vector3(float(l["x"]), _gen.terrain.height_at(float(l["x"]), float(l["z"])), float(l["z"])) + b * off
				_base.append({"id": "p%d" % pi, "kind": str(l["kind"]), "x": p.x, "y": p.y - 0.3, "z": p.z, "gy": p.y - b.y.y * off.y})
				pi += 1
		if props_view != null:
			for fi: int in props_view.falls_at.size():
				var fp: Vector3 = props_view.falls_at[fi]
				_base.append({"id": "f%d" % fi, "kind": "falls", "x": fp.x, "y": fp.y, "z": fp.z})
		_multi("campfires", ArtAssets.model_mesh("campfire"), fire_xf)
	elif _glow != null:
		_glow.free()
		_glow = null
	t = FrameProf.lap("lt_base", t)
	sources = _base.duplicate()
	_village_key = ""
	if Sim.world != null and not Sim.world.villages.is_empty():
		var def: Dictionary = Sim.data.village
		var vs: SimWorld.VillageSim = Sim.world.villages[0]
		var lvl: float = VillageSys.fire_level(def, vs.state, vs.t)
		var done: int = VillageSys.stages_done(def, vs.state, vs.t)
		_village_key = "%s%d%d" % [vs.state, done, 1 if lvl > 0.0 else 0]
		if props_view != null:
			props_view.set_village_state(vs.state)
		# Village lamps (lamp posts of the clean look) are lit once their repair stage is done.
		if vs.state == "repairing" or vs.state == "repaired":
			var stage_of: PackedInt32Array = VillageSys.item_stages(Sim.world, def)
			var li: int = 0
			for it: Layout.Inst in _gen.village_looks["clean"]:
				if not it.model.begins_with("k_lantern"):
					continue
				var st: int = stage_of[it.item] if it.item >= 0 and it.item < stage_of.size() else 1
				if st > done:
					continue
				var rk: String = ArtAssets.instance_kind(it)
				var hgt: float = ArtAssets.mesh(rk).get_aabb().size.y * it.scale if ArtAssets.is_asset(rk) else 2.4
				sources.append({"id": "l%d" % li, "kind": "lamp", "x": it.x, "y": it.y + hgt * 0.8 - 0.3, "z": it.z})
				li += 1
		if lvl > 0.0:
			var n: int = 0
			for b: Dictionary in def.get("buildings", []):
				if int(b["stage"]) <= done:
					continue
				for it: Layout.Inst in _gen.village_looks["ruined"]:
					if it.item != int(b["item"]):
						continue
					var fires: Array = b.get("fires", [])
					for fi: int in mini(2, fires.size()):
						var fo: Array = fires[fi]
						sources.append({"id": "v%d_%d" % [n, fi], "kind": "villageFire", "x": it.x + float(fo[0]) * 0.5, "y": it.y + float(fo[1]) * 0.55, "z": it.z + float(fo[2]) * 0.5, "k": lvl})
					n += 1
	t = FrameProf.lap("lt_village", t)
	_build_glow()
	t = FrameProf.lap("lt_glow", t)
	if _vfx != null:
		_vfx.set_sources(sources)
		_vfx.set_ambient(_cfg)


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
	mmi.material_override = ArtAssets.override("campfire")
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
		if not s.has("gy"):
			s["gy"] = _gen.terrain.height_at(float(s["x"]), float(s["z"]))  # cached on the (shared) source
		var y: float = float(s["gy"])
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


## Village fires follow the state: rebuilt when the state / repair stage / fire-on changes, strength fades while
## the village is cleared (fires die down over extinguishSec).
func _village_sync() -> void:
	if Sim.world == null or Sim.world.villages.is_empty():
		return
	var def: Dictionary = Sim.data.village
	var vs: SimWorld.VillageSim = Sim.world.villages[0]
	var lvl: float = VillageSys.fire_level(def, vs.state, vs.t)
	var key: String = "%s%d%d" % [vs.state, VillageSys.stages_done(def, vs.state, vs.t), 1 if lvl > 0.0 else 0]
	if key != _village_key:
		refresh(false)
		return
	if lvl > 0.0 and lvl < 1.0:
		for s: Dictionary in sources:
			if s["kind"] == "villageFire":
				s["k"] = lvl


## Skill events -> short flash light (theme points.skillFlash, off by default).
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
	if props_view != null:
		props_view.stream(focus.x, focus.z)  # Görev 15: regional worlds build props per resident region
	_t += dt
	_village_sync()
	if _glow_mat != null:
		_glow_mat.set_shader_parameter("fx_time", _t)
	_mist_fires()
	var pts: Dictionary = _cfg.get("points", {})
	var cap: int = mini(mini(int(pts.get("max", 0)), POOL), int(ArtDirector.quality_settings().get("localLights", POOL)))  # Görev 09: graphics cap (live)
	light_count = 0
	var fb: float = float(pts.get("fadeBegin", 28.0))
	var fl: float = float(pts.get("fadeLength", 8.0))
	var reach: float = fb + fl
	# Nearest first, weighted by priority (camp / village fires over braziers over torches and lamps; few sources:
	# simple selection, no allocation). The rest stay fake (flame particles + ground glow).
	var used: PackedInt32Array = PackedInt32Array()
	for k: int in cap:
		var best: int = -1
		var best_d: float = reach * reach
		var best_w: float = INF
		for i: int in sources.size():
			var s: Dictionary = sources[i]
			if not pts.get(s["kind"]) is Dictionary or used.has(i):
				continue
			var dx: float = float(s["x"]) - focus.x
			var dz: float = float(s["z"]) - focus.z
			var d2: float = dx * dx + dz * dz
			if d2 >= reach * reach:
				continue
			var pr: float = float(PRIORITY.get(s["kind"], 1.0))
			var wd: float = d2 / (pr * pr)
			if wd < best_w:
				best_w = wd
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
		var fk: float = float(pts.get("flicker", 0.0))
		var wob: float = 0.5 + 0.5 * sin(_t * 7.3 + float(best) * 1.7) * sin(_t * 11.9 + float(best) * 0.9)
		l.light_energy = float(p["energy"]) * fade * (1.0 - fk * wob) * fire_scale * float(s2.get("k", 1.0))
		# Aşama 30.5+31 shadow budget: only the first localShadows lights (nearest / highest priority) cast shadows.
		l.shadow_enabled = k < _local_shadows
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


## Aşama 31.1: warm scattering in the ground mist around the active fire lights (fog_sheet.gdshader fire_pos[8]).
func _mist_fires() -> void:
	var mm: ShaderMaterial = ArtDirector.mist_mat
	if mm == null:
		return
	var arr: Array[Vector4] = []
	for k: int in 8:
		if k < light_count and k < _lights.size() and _lights[k].visible:
			var l: OmniLight3D = _lights[k]
			arr.append(Vector4(l.position.x, l.position.y - 0.6, l.position.z, minf(1.0, l.light_energy * 0.25)))
		else:
			arr.append(Vector4.ZERO)
	mm.set_shader_parameter("fire_pos", arr)
	mm.set_shader_parameter("time_s", _t)
