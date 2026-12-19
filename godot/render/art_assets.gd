class_name ArtAssets
extends RefCounted
## Decor kind -> generated model (Aşama 23.6; render only, colliders and layout unchanged). The world theme
## (data/themes/world.json "decor": kind -> [[model, ...], fit]) picks the models; one model family, no variants
## (Aşama 23.8). Files: res://assets/gen/models/<model>.scn (tools/art/make_*.gd), first MeshInstance3D, vertex colors
## (sRGB). The model is scaled to the footprint ("wide") or height ("tall") of the procedural mesh it replaces
## (DecorMeshes); base on y = 0. "hide" (empty model list) = not drawn (e.g. lilies, old path stones). Every decor
## kind of the world is mapped (debug/map_audit.gd, tests/test_map_audit.gd): no procedural fallback in game.

const GEN: String = "res://assets/gen/models/"
## Aşama 28 PBR models (tools/art/make-pbr): glTF with real UVs and one surface per family material
## (ArtDirector.pbr_mat by surface material name); listed in data/art/pbr.json "models".
const PBR: String = "res://assets/gen/pbr/"
## Model name prefix -> family (map audit, model sheet).
const FAMILY: Dictionary = {"stall_": "props", "tree_": "trees", "rock_": "rocks", "ruin_": "rocks", "house": "house", "fence": "props", "gate": "props", "well": "props", "post": "props", "campfire": "props", "golem": "golem", "villager": "villager", "bridge": "bridge", "tent": "camp", "palisade": "camp", "cart": "camp", "crate": "camp", "barrel": "camp", "cage": "camp", "brazier": "lights", "torch_post": "lights", "lamp_post": "lights", "banner_": "lights", "tower_": "gothic", "bush_": "trees", "cliff_": "rocks", "grass_": "trees", "heath_": "trees"}
const HIDE: String = "hide"

static var enabled: bool = true
static var _meshes: Dictionary = {}
static var _pbr_models: Array = []
static var _raw: Dictionary = {}


static func family_of(model: String) -> String:
	for p: String in FAMILY:
		if model.begins_with(p):
			return FAMILY[p]
	return ""


const VEGETATION := "res://assets/vegetation/"
static var _plant_mats: Dictionary = {}


static func _plant(model: String) -> bool:
	return model.begins_with("tree_a3_") or model.begins_with("bush_c_")


static func _plant_material(family: String) -> ShaderMaterial:
	if not _plant_mats.has(family):
		var mat := ShaderMaterial.new()
		var pine := family.begins_with("pine_")
		if family.ends_with("_bark"):
			mat.shader = preload("res://render/shaders/plant_bark.gdshader")
			for channel: String in ["albedo", "normal", "orm"]:
				mat.set_shader_parameter(channel + "_tex", load("res://assets/materials/bark/" + channel + ".webp"))
			mat.set_shader_parameter("gain", 3.0 if pine else 2.6)
			mat.set_shader_parameter("bare", family == "dead_bark")
		else:
			mat.shader = preload("res://render/shaders/plant_cards.gdshader")
			var stem := VEGETATION + ("needle_half_" if pine else "leaf_half_")
			mat.set_shader_parameter("atlas", load(stem + "albedo.png"))
			mat.set_shader_parameter("atlas_normal", load(stem + "normal.png"))
			if pine:
				mat.set_shader_parameter("mip_alpha", 0.1)
				mat.set_shader_parameter("mip_start", 5.0)
				mat.set_shader_parameter("mip_cap", 1.2)
		ArtDirector.register(mat, "pbr")
		_plant_mats[family] = mat
	var cached: ShaderMaterial = _plant_mats[family]
	cached.set_shader_parameter("use_normal", bool(ArtDirector.quality_settings().get("plantNormals", ArtDirector.quality > 0)))
	return cached


## Görev 07: 2 = far plant LOD for the next mesh() call (WorldView distance LOD), -1 = quality default.
static var lod_override: int = -1


static func path(model: String) -> String:
	if _plant(model):
		# Görev 20b: lod_override is a main-thread-only parameter (WorldView._decor_apply flips it around one mesh() call):
		# stream workers (kind_for / node_kind in _decor_prep) must not see it, else a bush resolved to the procedural kind at random.
		var ov: int = lod_override if OS.get_thread_caller_id() == OS.get_main_thread_id() else -1
		var lod: int = ov if ov > 0 else (2 if bool(ArtDirector.quality_settings().get("plantLod2", ArtDirector.quality == 0)) else 1)
		return VEGETATION + model + "_lod%d.glb" % lod
	if is_pbr(model):
		return PBR + model + ".glb"
	return GEN + model + ".scn"


static func is_pbr(model: String) -> bool:
	if _pbr_models.is_empty():
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/pbr.json"))
		_pbr_models = (v as Dictionary).get("models", ["-"]) if v is Dictionary else ["-"]
	return model in _pbr_models and _exists(PBR + model + ".glb")


## The model's first mesh with every surface baked into the node transform; PBR surfaces carry their family
## material (so a MultiMesh of it needs no material_override: see override()).
static func model_mesh(model: String) -> Mesh:
	if _raw.has(model):
		return _raw[model]
	var root: Node = (load(path(model)) as PackedScene).instantiate()
	var src: MeshInstance3D = _find(root)
	var out: Mesh = merged(src.mesh, src.transform, is_pbr(model), _plant(model))
	root.free()
	_raw[model] = out
	return out


## Copy of every surface of m through xf (PBR: family materials by surface material name).
static func merged(m: Mesh, xf: Transform3D, pbr: bool, plant: bool = false, occlude: bool = false) -> ArrayMesh:
	var out: ArrayMesh = ArrayMesh.new()
	for s: int in m.get_surface_count():
		var st: SurfaceTool = SurfaceTool.new()
		st.append_from(m, s, xf)
		st.commit(out)
		if plant:
			out.surface_set_material(s, _plant_material(m.surface_get_material(s).resource_name))
		elif pbr:
			var sm: Material = m.surface_get_material(s)
			out.surface_set_material(out.get_surface_count() - 1, ArtDirector.pbr_mat(sm.resource_name if sm != null else "", occlude))
	return out


## material_override for a model's MultiMesh: none for PBR models (surface materials), the banner sway material for
## banners, else the shared vertex-colour model material.
static func override(model: String) -> Material:
	ArtDirector.ensure_materials()
	if _plant(model) or is_pbr(model):
		return null
	if model.begins_with("banner_"):
		return ArtDirector.banner_mat
	if model.begins_with("tree_dead") or model == "tree_stump" or model == "tree_log":
		return _plant_material("dead_bark")
	if model.begins_with("tree_") or model.begins_with("house"):
		return ArtDirector.occluder_mat
	# Aşama 30.5+31: untextured stone blocks get the library stone (triplanar) until their Aşama 33 rebuild.
	if LIB_STONE.has(model):
		return lib_stone_mat(str(LIB_STONE[model]))
	return ArtDirector.model_mat


const LIB_STONE: Dictionary = {"ruin_block": "stone_brick", "ruin_column": "stone_brick", "rock_shard": "rock"}
static var _lib_mats: Dictionary = {}


static func lib_stone_mat(lib: String) -> ShaderMaterial:
	if _lib_mats.has(lib):
		return _lib_mats[lib]
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://render/shaders/lib_triplanar.gdshader")
	for k: String in ["albedo", "normal", "orm"]:
		m.set_shader_parameter(k + "_tex", load(ArtDirector.LIB + lib + "/" + k + ".webp"))
	m.set_shader_parameter("tile_m", 1.7 if lib == "stone_brick" else 2.0)
	_lib_mats[lib] = m
	return m


## Village meshes retain the layout origin, even when a roof or wall is missing.
static func instance_kind(it: Layout.Inst) -> String:
	var kind := DecorMeshes.kind_of(it.model)
	if enabled and it.item >= 0:
		var houses: Array = ArtDirector.theme.get("villageHouses", [])
		var models: Dictionary = ArtDirector.theme.get("villageModels", {})
		var model: String = models.get(it.model, "")
		if it.model.begins_with("k_house_") and it.item < houses.size():
			model = str(houses[it.item]) + ("_ruin" if kind == "house_ruin" else "")
		if model != "" and is_pbr(model):
			return "asset:%s|%s|local" % [model, kind]
		if it.model == "k_cart":
			return "asset:cart|stall|cart"
		if it.model == "k_fence":
			return "asset:fence|fence|rail"
	return kind_for(kind, it.x, it.z)


## Render kind for one instance: "asset:<model>|<kind>|<fit>" or the procedural kind itself.
static func kind_for(kind: String, x: float, z: float) -> String:
	if not enabled or ArtDirector.theme.is_empty():
		return kind
	var decor: Dictionary = ArtDirector.theme.get("decor", {})
	if not decor.has(kind):
		return kind
	var vs: Array = decor[kind][0]
	if vs.is_empty():
		return HIDE
	var h: int = absi(int(floor(x * 7.31)) * 73856093 ^ int(floor(z * 5.17)) * 19349663)
	var model: String = vs[h % vs.size()]
	if not _exists(path(model)):
		return kind
	return "asset:%s|%s|%s" % [model, kind, str(decor[kind][1])]


## Gathering node model (theme "nodeModels": decor kind -> model; e.g. log -> tree_log, stone_large -> rock_boulder).
static func node_kind(kind: String) -> String:
	var nm: Dictionary = ArtDirector.theme.get("nodeModels", {})
	if not enabled or not nm.has(kind) or not _exists(path(str(nm[kind]))):
		return kind
	return "asset:%s|%s|wide" % [str(nm[kind]), kind]


static func is_asset(render_kind: String) -> bool:
	return render_kind.begins_with("asset:")


## Görev 07: plant render kind (distance LOD candidate).
static func is_plant(render_kind: String) -> bool:
	return is_asset(render_kind) and _plant(render_kind.substr(6).get_slice("|", 0))


## Görev 07 shadow budget: only big decor casts (trees, houses, towers, cliffs / boulders / banks / slabs, ruin walls /
## gates, tents, palisades); bushes, grass, heath, props, lights, crates, small stones and procedural decor do not.
static func big_caster(render_kind: String) -> bool:
	if not is_asset(render_kind):
		return render_kind == "house_ruin" or render_kind == "stall"
	var model: String = render_kind.substr(6).get_slice("|", 0)
	# market stalls are small buildings (they would float without a shadow); carts share the stall kind
	if family_of(model) in ["house", "gothic"] or model.begins_with("tree_") or (model.begins_with("stall_") and render_kind.substr(6).get_slice("|", 1) == "stall"):
		return true
	for p: String in ["cliff_", "rock_boulder", "rock_bank", "rock_slab", "ruin_wall", "ruin_gate", "tent", "palisade"]:
		if model.begins_with(p):
			return true
	return false


static func mesh(render_kind: String) -> Mesh:
	if not is_asset(render_kind):
		return DecorMeshes.mesh(render_kind)
	var parts: PackedStringArray = render_kind.substr(6).split("|")
	var key: String = render_kind + "@" + path(parts[0])
	if _meshes.has(key):
		return _meshes[key]
	var root: Node = (load(path(parts[0])) as PackedScene).instantiate()
	var src: MeshInstance3D = _find(root)
	var m: Mesh = src.mesh
	var node_xf: Transform3D = src.transform
	var a: AABB = node_xf * m.get_aabb()
	var ref: AABB = DecorMeshes.mesh(parts[1]).get_aabb()
	var s: float = 1.0
	if parts[2] == "tall":
		s = ref.size.y / maxf(0.001, a.size.y)
	elif parts[2] == "wide":
		s = maxf(ref.size.x, ref.size.z) / maxf(0.001, maxf(a.size.x, a.size.z))
	var xf: Transform3D = Transform3D(Basis().scaled(Vector3.ONE * s), Vector3(-(a.position.x + a.size.x * 0.5) * s, -a.position.y * s - 0.03 * ref.size.y, -(a.position.z + a.size.z * 0.5) * s))
	if parts[2] == "local":
		xf = Transform3D.IDENTITY
	elif parts[2] == "rail":
		xf = Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE / a.size.x), Vector3(0.465, 0, 0))
	elif parts[2] == "cart":
		var fit := minf(0.8 / a.size.x, 1.2 / a.size.z)
		xf = Transform3D(Basis().scaled(Vector3.ONE * fit), Vector3(0, -a.position.y * fit, 0.02 - a.get_center().z * fit))
	var out: ArrayMesh = merged(m, xf * node_xf, is_pbr(parts[0]), _plant(parts[0]), parts[1].begins_with("house") or parts[1] == "stall")
	_meshes[key] = out
	root.free()
	return out


static func material(render_kind: String) -> Material:
	ArtDirector.ensure_materials()
	if not is_asset(render_kind):
		return ArtDirector.model_mat
	# Aşama 27: banners sway (model shader "sway"); Aşama 28: PBR models use their surface materials.
	return override(render_kind.substr(6).split("|")[0])


static func clear_cache() -> void:
	_meshes.clear()
	_raw.clear()


static func _find(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c: Node in n.get_children():
		var f: MeshInstance3D = _find(c)
		if f != null:
			return f
	return null


## Görev 17 (devam): ResourceLoader.exists per path, cached. Decor groups are prepared on WorkerThreadPool tasks
## (instance_kind / kind_for) while the main thread loads meshes; an uncached exists() there sometimes answered false
## (render kind fell back to the procedural kind, nondeterministic decor). warm_kinds() fills the cache on the main
## thread before streaming; workers then only read it (mutex: the main thread may still add a path).
static var _has: Dictionary = {}
static var _has_mutex: Mutex = Mutex.new()


static func _exists(p: String) -> bool:
	_has_mutex.lock()
	var known: bool = _has.has(p)
	var ok: bool = bool(_has.get(p, false))
	_has_mutex.unlock()
	if known:
		return ok
	ok = ResourceLoader.exists(p)
	_has_mutex.lock()
	_has[p] = ok
	_has_mutex.unlock()
	return ok


## Görev 20i: the model files warm_meshes() will load (both plant LODs), for ResourceLoader.load_threaded_request
## on the loading screen: the files load in parallel on worker threads, warm_meshes() then finds them cached.
static func warm_paths() -> PackedStringArray:
	var out: PackedStringArray = []
	if not enabled or ArtDirector.theme.is_empty():
		return out
	var models: Array = []
	var decor: Dictionary = ArtDirector.theme.get("decor", {})
	for kind: String in decor:
		models.append_array(decor[kind][0])
	models.append_array((ArtDirector.theme.get("nodeModels", {}) as Dictionary).values())
	models.append_array((ArtDirector.theme.get("villageModels", {}) as Dictionary).values())
	for h: Variant in ArtDirector.theme.get("villageHouses", []):
		models.append(str(h))
		models.append(str(h) + "_ruin")
	models.append("cart")
	models.append("fence")
	var keep: int = lod_override
	for m: Variant in models:
		for lod: int in ([1, 2] if _plant(str(m)) else [-1]):
			lod_override = lod
			var p: String = path(str(m))
			if _exists(p) and not p in out:
				out.append(p)
	lod_override = keep
	return out


## Görev 17 artığı: loads (bütçesiz, world setup / loading screen) the meshes and materials of every decor, node and
## village kind the theme can resolve to, so the first streamed MultiMesh group of a kind does no load()/merge in the
## frame-budgeted queue. Same render-kind strings as kind_for / node_kind / instance_kind (mesh() caches by them).
static func warm_meshes() -> void:
	if not enabled or ArtDirector.theme.is_empty():
		return
	ArtDirector.ensure_materials()
	var kinds: Array[String] = []
	var decor: Dictionary = ArtDirector.theme.get("decor", {})
	for kind: String in decor:
		for m: Variant in decor[kind][0]:
			kinds.append("asset:%s|%s|%s" % [str(m), kind, str(decor[kind][1])])
	var nm: Dictionary = ArtDirector.theme.get("nodeModels", {})
	for kind: String in nm:
		kinds.append("asset:%s|%s|wide" % [str(nm[kind]), kind])
	var vm: Dictionary = ArtDirector.theme.get("villageModels", {})
	for k: String in vm:
		kinds.append("asset:%s|%s|local" % [str(vm[k]), DecorMeshes.kind_of(k)])
	for h: Variant in ArtDirector.theme.get("villageHouses", []):
		kinds.append("asset:%s|house|local" % str(h))
		kinds.append("asset:%s_ruin|house_ruin|local" % str(h))
	kinds.append("asset:cart|stall|cart")
	kinds.append("asset:fence|fence|rail")
	var keep: int = lod_override
	for rk: String in kinds:
		var model: String = rk.substr(6).get_slice("|", 0)
		if not _exists(path(model)) and not _plant(model):
			continue
		for lod: int in ([1, 2] if _plant(model) else [-1]):
			lod_override = lod
			if not _exists(path(model)):
				continue
			mesh(rk)
			material(rk)
	lod_override = keep


## Main thread: cache the model paths the theme's decor, node and village models resolve to (both plant LODs).
static func warm_kinds() -> void:
	var models: Array = []
	var decor: Dictionary = ArtDirector.theme.get("decor", {})
	for kind: String in decor:
		models.append_array(decor[kind][0])
	models.append_array((ArtDirector.theme.get("nodeModels", {}) as Dictionary).values())
	models.append_array((ArtDirector.theme.get("villageModels", {}) as Dictionary).values())
	for h: Variant in ArtDirector.theme.get("villageHouses", []):
		models.append(str(h))
		models.append(str(h) + "_ruin")
	var keep: int = lod_override
	for m: Variant in models:
		for lod: int in [1, 2]:
			lod_override = lod
			_exists(path(str(m)))
		is_pbr(str(m))
	lod_override = keep
