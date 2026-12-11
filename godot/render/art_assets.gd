class_name ArtAssets
extends RefCounted
## Decor kind -> generated model (Aşama 23.6; render only, colliders and layout unchanged). The world style (theme
## "decor": kind -> [[model, ...], fit]) picks the models; the model family's variant comes from data/art/choices.json
## (V1 until the user chooses). Files: res://assets/gen/models/<model>_<variant>.scn (tools/art/make_*.gd), first
## MeshInstance3D, vertex colors (sRGB). The model is scaled to the footprint ("wide") or height ("tall") of the
## procedural mesh it replaces (DecorMeshes), or kept ("keep"); base on y = 0. Unmapped kinds keep the procedural mesh.

const GEN: String = "res://assets/gen/models/"
## Model name prefix -> family (choices.json key).
const FAMILY: Dictionary = {"tree_": "trees", "rock_": "rocks", "ruin_": "rocks", "house": "house", "fence": "props", "gate": "props", "well": "props", "torch": "props", "campfire": "props", "golem": "golem", "skeleton": "skeleton", "villager": "villager", "bridge": "bridge"}

static var enabled: bool = true
## Launch override (--variant fam=V2,fam2=V3), debug.
static var overrides: Dictionary = {}
static var _meshes: Dictionary = {}


static func family_of(model: String) -> String:
	for p: String in FAMILY:
		if model.begins_with(p):
			return FAMILY[p]
	return ""


## Variant of a family: launch override > choices.json choice > provisional default (V1).
static func variant(family: String) -> String:
	if overrides.has(family):
		return overrides[family]
	var ch: Dictionary = Data.json("art/choices")
	var fams: Dictionary = ch.get("families", {})
	var f: Dictionary = fams.get(family, {})
	var pick: String = str(f.get("choice", ""))
	return pick if pick != "" else str(ch.get("provisional", "V1"))


static func path(model: String) -> String:
	return GEN + "%s_%s.scn" % [model, variant(family_of(model)).to_lower()]


## Render kind for one instance: "asset:<model>|<kind>|<fit>" or the procedural kind itself.
static func kind_for(kind: String, x: float, z: float) -> String:
	if not enabled or ArtDirector.theme.is_empty():
		return kind
	var decor: Dictionary = ArtDirector.theme.get("decor", {})
	if not decor.has(kind):
		return kind
	var vs: Array = decor[kind][0]
	var h: int = absi(int(floor(x * 7.31)) * 73856093 ^ int(floor(z * 5.17)) * 19349663)
	var model: String = vs[h % vs.size()]
	if not ResourceLoader.exists(path(model)):
		return kind
	return "asset:%s|%s|%s" % [model, kind, str(decor[kind][1])]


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


static func material(_render_kind: String) -> Material:
	ArtDirector.ensure_materials()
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
