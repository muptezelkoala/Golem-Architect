class_name MeshKit
extends RefCounted
## Builds one ArrayMesh (single surface, vertex colors) from transformed primitives: one draw call per mesh.
## Flat pastel colors (CLAUDE.md rule 4); shading by light only.

## Görev 20h: culling box of the MultiMeshes whose instances move anywhere in the world (enemies, corpses, HP bars,
## projectiles, effects, fire glow). The old fixed +-200 m / +-400 m boxes held only the 300 m meadow: in the 2 km
## frontier the far camps (600-710 m out) fell outside, the whole MultiMesh was culled and live enemies attacked unseen.
const WORLD_AABB: AABB = AABB(Vector3(-4096, -512, -4096), Vector3(8192, 2048, 8192))

var _st: SurfaceTool = SurfaceTool.new()
var _empty: bool = true


func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)


func _add_arrays(arrays: Array, xf: Transform3D, color: Color) -> void:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var basis_n: Basis = xf.basis.inverse().transposed()
	var order: PackedInt32Array = idx
	if idx.is_empty():
		order = PackedInt32Array(range(verts.size()))
	for i: int in order:
		_st.set_color(color)
		_st.set_normal((basis_n * normals[i]).normalized())
		_st.add_vertex(xf * verts[i])
	_empty = false


func box(size: Vector3, xf: Transform3D, color: Color) -> MeshKit:
	var m: BoxMesh = BoxMesh.new()
	m.size = size
	_add_arrays(m.get_mesh_arrays(), xf, color)
	return self


## Cylinder / cone (top_r 0) with `sides` segments, base at y = 0 in local space before xf.
func cyl(bottom_r: float, top_r: float, h: float, sides: int, xf: Transform3D, color: Color) -> MeshKit:
	var m: CylinderMesh = CylinderMesh.new()
	m.bottom_radius = bottom_r
	m.top_radius = top_r
	m.height = h
	m.radial_segments = sides
	m.rings = 1
	_add_arrays(m.get_mesh_arrays(), xf * Transform3D(Basis(), Vector3(0, h * 0.5, 0)), color)
	return self


## Low-poly ellipsoid centered at the xf origin.
func ball(radius: float, xf: Transform3D, color: Color, segs: int = 7, rings: int = 4) -> MeshKit:
	var m: SphereMesh = SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = segs
	m.rings = rings
	_add_arrays(m.get_mesh_arrays(), xf, color)
	return self


## Triangular prism roof: width along x, depth along z, apex height h, base at y = 0.
func roof(w: float, d: float, h: float, xf: Transform3D, color: Color) -> MeshKit:
	var m: PrismMesh = PrismMesh.new()
	m.size = Vector3(w, h, d)
	_add_arrays(m.get_mesh_arrays(), xf * Transform3D(Basis(), Vector3(0, h * 0.5, 0)), color)
	return self


func is_empty() -> bool:
	return _empty


func commit() -> ArrayMesh:
	return _st.commit()


static func at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis(), Vector3(x, y, z))


static func scaled(sx: float, sy: float, sz: float, x: float = 0.0, y: float = 0.0, z: float = 0.0) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(sx, sy, sz)), Vector3(x, y, z))


static func rot_z(a: float, x: float = 0.0, y: float = 0.0, z: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, a), Vector3(x, y, z))


static func rot_x(a: float, x: float = 0.0, y: float = 0.0, z: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, a), Vector3(x, y, z))


## Vertex-color material shared by every procedural mesh (instance color multiplies it).
static func material() -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	# Colors come from sRGB hex (data/TS palette): without this Godot treats them as linear -> washed out.
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.2
	return m
