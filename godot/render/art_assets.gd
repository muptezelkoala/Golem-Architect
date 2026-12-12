class_name ArtAssets
extends RefCounted
## Decor kind -> generated model (Aşama 23.6; render only, colliders and layout unchanged). The world theme
## (data/themes/world.json "decor": kind -> [[model, ...], fit]) picks the models; one model family, no variants
## (Aşama 23.8). Files: res://assets/gen/models/<model>.scn (tools/art/make_*.gd), first MeshInstance3D, vertex colors
## (sRGB). The model is scaled to the footprint ("wide") or height ("tall") of the procedural mesh it replaces
## (DecorMeshes); base on y = 0. "hide" (empty model list) = not drawn (e.g. lilies, old path stones). Every decor
## kind of the world is mapped (debug/map_audit.gd, tests/test_map_audit.gd): no procedural fallback in game.

const GEN: String = "res://assets/gen/models/"
## Model name prefix -> family (map audit, model sheet).
const FAMILY: Dictionary = {"tree_": "trees", "rock_": "rocks", "ruin_": "rocks", "house": "house", "fence": "props", "gate": "props", "well": "props", "post": "props", "campfire": "props", "golem": "golem", "villager": "villager", "bridge": "bridge", "tent": "camp", "palisade": "camp", "cart": "camp", "crate": "camp", "barrel": "camp", "cage": "camp", "brazier": "lights", "torch_post": "lights", "lamp_post": "lights", "banner_": "lights", "tower_": "gothic", "bush_": "trees", "cliff_": "rocks"}
const HIDE: String = "hide"

static var enabled: bool = true
static var _meshes: Dictionary = {}


static func family_of(model: String) -> String:
	for p: String in FAMILY:
		if model.begins_with(p):
			return FAMILY[p]
	return ""


static func path(model: String) -> String:
	return GEN + model + ".scn"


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
	if not ResourceLoader.exists(path(model)):
		return kind
	return "asset:%s|%s|%s" % [model, kind, str(decor[kind][1])]


## Gathering node model (theme "nodeModels": decor kind -> model; e.g. log -> tree_log, stone_large -> rock_boulder).
static func node_kind(kind: String) -> String:
	var nm: Dictionary = ArtDirector.theme.get("nodeModels", {})
	if not enabled or not nm.has(kind) or not ResourceLoader.exists(path(str(nm[kind]))):
		return kind
	return "asset:%s|%s|wide" % [str(nm[kind]), kind]


static func is_asset(render_kind: String) -> bool:
	return render_kind.begins_with("asset:")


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
	var st: SurfaceTool = SurfaceTool.new()
	st.append_from(m, 0, xf * node_xf)
	var out: ArrayMesh = st.commit()
	_meshes[key] = out
	root.free()
	return out


static func material(render_kind: String) -> Material:
	ArtDirector.ensure_materials()
	# Aşama 27: banners sway (model shader "sway").
	if render_kind.begins_with("asset:banner_"):
		return ArtDirector.banner_mat
	return ArtDirector.model_mat


static func clear_cache() -> void:
	_meshes.clear()


static func _find(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c: Node in n.get_children():
		var f: MeshInstance3D = _find(c)
		if f != null:
			return f
	return null
