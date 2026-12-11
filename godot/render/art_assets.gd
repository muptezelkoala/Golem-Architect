class_name ArtAssets
extends RefCounted
## Decor kind -> CC0 model (Aşama 23.5 art test; render only, colliders unchanged). The model is scaled to the
## footprint / height of the procedural mesh it replaces (DecorMeshes), base on y = 0, and drawn with an
## ArtDirector asset material (theme grading). Kinds not listed keep the procedural mesh.

const MODELS: Dictionary = {
	"rock_a": "res://assets/models/rocks/rock_a.glb",
	"rock_b": "res://assets/models/rocks/rock_b.glb",
	"rock_c": "res://assets/models/rocks/rock_c.glb",
	"rock_d": "res://assets/models/rocks/rock_d.glb",
	"tree_dry": "res://assets/models/flora/tree_dry.glb",
	"shrub_dry": "res://assets/models/flora/shrub_dry.glb",
	"house": "res://assets/models/buildings/house.gltf",
}
## Procedural kind -> asset variants (picked per instance by position hash). fit: "wide" (footprint) or "tall".
const KINDS: Dictionary = {
	"stone_large": [["rock_a", "rock_b", "rock_c"], "wide"],
	"stone_small": [["rock_d", "rock_c"], "wide"],
	"stone_flat": [["rock_a"], "wide"],
	"tree": [["tree_dry"], "tall"],
	"tree_small": [["tree_dry"], "tall"],
	"pine": [["tree_dry"], "tall"],
	"pine_tall": [["tree_dry"], "tall"],
	"pine_round": [["tree_dry"], "tall"],
	"pine_small": [["tree_dry"], "tall"],
	"bush": [["shrub_dry"], "wide"],
	"house": [["house"], "wide"],
	"house_ruin": [["house"], "wide"],
}

static var enabled: bool = true
static var _meshes: Dictionary = {}
static var _mats: Dictionary = {}


## Render kind for one instance: an asset key ("asset:rock_b|stone_large") or the procedural kind itself.
static func kind_for(kind: String, x: float, z: float) -> String:
	if not enabled or not KINDS.has(kind):
		return kind
	var vs: Array = KINDS[kind][0]
	var h: int = absi(int(floor(x * 7.31)) * 73856093 ^ int(floor(z * 5.17)) * 19349663)
	return "asset:%s|%s" % [vs[h % vs.size()], kind]


static func is_asset(render_kind: String) -> bool:
	return render_kind.begins_with("asset:")


static func mesh(render_kind: String) -> Mesh:
	if not is_asset(render_kind):
		return DecorMeshes.mesh(render_kind)
	if _meshes.has(render_kind):
		return _meshes[render_kind]
	var name: String = render_kind.substr(6).get_slice("|", 0)
	var kind: String = render_kind.get_slice("|", 1)
	var root: Node = (load(MODELS[name]) as PackedScene).instantiate()
	var src: MeshInstance3D = _find(root)
	var m: Mesh = src.mesh
	var node_xf: Transform3D = src.transform
	var a: AABB = node_xf * m.get_aabb()
	var ref: AABB = DecorMeshes.mesh(kind).get_aabb()
	var s: float
	if KINDS[kind][1] == "tall":
		s = ref.size.y / maxf(0.001, a.size.y)
	else:
		s = maxf(ref.size.x, ref.size.z) / maxf(0.001, maxf(a.size.x, a.size.z))
	var xf: Transform3D = Transform3D(Basis().scaled(Vector3.ONE * s), Vector3(-(a.position.x + a.size.x * 0.5) * s, -a.position.y * s - 0.03 * ref.size.y, -(a.position.z + a.size.z * 0.5) * s))
	var st: SurfaceTool = SurfaceTool.new()
	st.append_from(m, 0, xf * node_xf)
	var out: ArrayMesh = st.commit()
	_meshes[render_kind] = out
	_mats[render_kind] = ArtDirector.asset_material(m.surface_get_material(0))
	root.free()
	return out


static func material(render_kind: String) -> Material:
	if not is_asset(render_kind):
		ArtDirector.ensure_materials()
		return ArtDirector.model_mat
	mesh(render_kind)
	return _mats[render_kind]


static func _find(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c: Node in n.get_children():
		var f: MeshInstance3D = _find(c)
		if f != null:
			return f
	return null
