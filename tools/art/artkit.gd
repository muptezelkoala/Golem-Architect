extends RefCounted
## Shared generator library for tools/art/*.gd (Aşama 23.6). No randomness: every shape and texture comes from the
## integer hash below with an explicit seed, so `tools/art/make-all` reproduces godot/assets/gen/ byte-for-byte
## (except PNG/scn container metadata). A Kit instance builds one mesh: vertex color (sRGB, like MeshKit), optional
## UV, optional single-bone skin weight; triangles are wound clockwise seen from outside (Godot front face) by
## comparing with the vertex normals, so primitives never need manual winding.

var v: PackedVector3Array = PackedVector3Array()
var n: PackedVector3Array = PackedVector3Array()
var c: PackedColorArray = PackedColorArray()
var uv: PackedVector2Array = PackedVector2Array()
var b: PackedInt32Array = PackedInt32Array()
var w: PackedFloat32Array = PackedFloat32Array()
var idx: PackedInt32Array = PackedInt32Array()
## Current state applied to new vertices.
var color: Color = Color(1, 1, 1)
var bone: int = -1
var uv_rect: Rect2 = Rect2(0, 0, 1, 1)


# --- noise ------------------------------------------------------------------------------------------------

static func h2(x: int, y: int, s: int) -> float:
	var k: int = (x * 374761393 + y * 668265263 + s * 1274126177) & 0x7fffffff
	k = ((k ^ (k >> 13)) * 1274126177) & 0x7fffffff
	k = (k ^ (k >> 16)) & 0x7fffffff
	return float(k & 0xffff) / 65535.0


static func h3(x: int, y: int, z: int, s: int) -> float:
	return h2(x + z * 7919, y - z * 104729, s)


static func noise2(x: float, y: float, s: int) -> float:
	var xi: int = floori(x)
	var yi: int = floori(y)
	var fx: float = x - float(xi)
	var fy: float = y - float(yi)
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	return lerpf(lerpf(h2(xi, yi, s), h2(xi + 1, yi, s), fx), lerpf(h2(xi, yi + 1, s), h2(xi + 1, yi + 1, s), fx), fy)


## Tileable value noise: period p cells (integer) in both axes.
static func tnoise2(x: float, y: float, p: int, s: int) -> float:
	var xi: int = floori(x)
	var yi: int = floori(y)
	var fx: float = x - float(xi)
	var fy: float = y - float(yi)
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var x0: int = posmod(xi, p)
	var y0: int = posmod(yi, p)
	var x1: int = posmod(xi + 1, p)
	var y1: int = posmod(yi + 1, p)
	return lerpf(lerpf(h2(x0, y0, s), h2(x1, y0, s), fx), lerpf(h2(x0, y1, s), h2(x1, y1, s), fx), fy)


## Tileable fbm on the unit square (u, v in 0..1): base period p cells, octaves double the period.
static func tfbm(u: float, vv: float, p: int, oct: int, s: int) -> float:
	var sum: float = 0.0
	var amp: float = 0.5
	var norm: float = 0.0
	var per: int = p
	for o: int in oct:
		sum += tnoise2(u * float(per), vv * float(per), per, s + o * 31) * amp
		norm += amp
		amp *= 0.5
		per *= 2
	return sum / norm


## Tileable Worley (cell) noise: returns [F1, F2, cell id hash] for cobbles / cracks; p cells per side.
static func tworley(u: float, vv: float, p: int, s: int) -> Array:
	var x: float = u * float(p)
	var y: float = vv * float(p)
	var xi: int = floori(x)
	var yi: int = floori(y)
	var f1: float = 9.0
	var f2: float = 9.0
	var id: float = 0.0
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var cx: int = xi + dx
			var cy: int = yi + dy
			var wx: int = posmod(cx, p)
			var wy: int = posmod(cy, p)
			var px: float = float(cx) + 0.15 + 0.7 * h2(wx, wy, s)
			var py: float = float(cy) + 0.15 + 0.7 * h2(wx, wy, s + 7)
			var d: float = Vector2(px - x, py - y).length()
			if d < f1:
				f2 = f1
				f1 = d
				id = h2(wx, wy, s + 13)
			elif d < f2:
				f2 = d
	return [f1, f2, id]


static func noise3(p: Vector3, s: int) -> float:
	var i: Vector3i = Vector3i(floori(p.x), floori(p.y), floori(p.z))
	var f: Vector3 = p - Vector3(i)
	f = f * f * (Vector3.ONE * 3.0 - f * 2.0)
	var out: float = 0.0
	for k: int in 8:
		var o: Vector3i = Vector3i(k & 1, (k >> 1) & 1, (k >> 2) & 1)
		var wt: float = (f.x if o.x == 1 else 1.0 - f.x) * (f.y if o.y == 1 else 1.0 - f.y) * (f.z if o.z == 1 else 1.0 - f.z)
		out += wt * h3(i.x + o.x, i.y + o.y, i.z + o.z, s)
	return out


# --- textures ---------------------------------------------------------------------------------------------

## Height map (tileable, 0..1 floats, size*size) -> tangent-space normal map image (OpenGL convention, +y up).
static func normal_from_height(hm: PackedFloat32Array, size: int, strength: float) -> Image:
	var img: Image = Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for y: int in size:
		for x: int in size:
			var l: float = hm[y * size + posmod(x - 1, size)]
			var r: float = hm[y * size + posmod(x + 1, size)]
			var d: float = hm[posmod(y - 1, size) * size + x]
			var u: float = hm[posmod(y + 1, size) * size + x]
			var nn: Vector3 = Vector3((l - r) * strength, (d - u) * strength, 1.0).normalized()
			img.set_pixel(x, y, Color(nn.x * 0.5 + 0.5, nn.y * 0.5 + 0.5, nn.z * 0.5 + 0.5))
	return img


static func save_png(img: Image, res_path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(res_path.get_base_dir()))
	img.save_png(ProjectSettings.globalize_path(res_path))


# --- mesh building ----------------------------------------------------------------------------------------

func vert(p: Vector3, nrm: Vector3, t: Vector2 = Vector2.ZERO) -> int:
	v.append(p)
	n.append(nrm.normalized())
	c.append(color)
	uv.append(uv_rect.position + t * uv_rect.size)
	if bone >= 0:
		b.append_array([bone, 0, 0, 0])
		w.append_array([1.0, 0.0, 0.0, 0.0])
	return v.size() - 1


func tri(i0: int, i1: int, i2: int) -> void:
	var f: Vector3 = (v[i1] - v[i0]).cross(v[i2] - v[i0])
	if f.dot(n[i0] + n[i1] + n[i2]) > 0.0:
		idx.append_array([i0, i2, i1])
	else:
		idx.append_array([i0, i1, i2])


## Flat triangle (own vertices, facet normal pointing away from `inside`).
func ftri(a: Vector3, bb: Vector3, d: Vector3, inside: Vector3) -> void:
	var f: Vector3 = (bb - a).cross(d - a).normalized()
	if f.dot((a + bb + d) / 3.0 - inside) < 0.0:
		f = -f
	var i0: int = vert(a, f, Vector2(0, 0))
	var i1: int = vert(bb, f, Vector2(1, 0))
	var i2: int = vert(d, f, Vector2(0, 1))
	tri(i0, i1, i2)


func triangles() -> int:
	return idx.size() / 3


## Box with basis columns = full edge vectors, flat faces.
func box(center: Vector3, bas: Basis) -> void:
	for ax: int in 3:
		for s: float in [-1.0, 1.0]:
			var nrm: Vector3 = bas[ax] * s
			var a1: Vector3 = bas[(ax + 1) % 3]
			var a2: Vector3 = bas[(ax + 2) % 3]
			var q: Array[int] = []
			for cc: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				q.append(vert(center + nrm * 0.5 + a1 * cc.x * 0.5 + a2 * cc.y * 0.5, nrm, Vector2(cc.x * 0.5 + 0.5, cc.y * 0.5 + 0.5)))
			tri(q[0], q[1], q[2])
			tri(q[0], q[2], q[3])


func boxs(center: Vector3, size: Vector3, yaw: float = 0.0) -> void:
	var r: Basis = Basis(Vector3.UP, yaw)
	box(center, Basis(r.x * size.x, r.y * size.y, r.z * size.z))


## Ellipsoid (smooth).
func ball(center: Vector3, r: Vector3, seg: int, rings: int) -> void:
	var base: int = v.size()
	for j: int in rings + 1:
		var th: float = PI * float(j) / float(rings)
		for k: int in seg + 1:
			var ph: float = TAU * float(k) / float(seg)
			var d: Vector3 = Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			vert(center + d * r, Vector3(d.x / r.x, d.y / r.y, d.z / r.z), Vector2(float(k) / float(seg), float(j) / float(rings)))
	for j: int in rings:
		for k: int in seg:
			var a: int = base + j * (seg + 1) + k
			var a2: int = a + seg + 1
			if j > 0:
				tri(a, a + 1, a2)
			if j < rings - 1:
				tri(a + 1, a2 + 1, a2)


## Tube along a path with per-point radii (smooth), open or closed; optional caps on open tubes.
func sweep(path: Array, radii: Array, sides: int, closed: bool = false, caps: bool = false) -> void:
	var base: int = v.size()
	var cnt: int = path.size()
	for j: int in cnt:
		var p: Vector3 = path[j]
		var t: Vector3
		if closed:
			t = (path[(j + 1) % cnt] as Vector3) - (path[(j - 1 + cnt) % cnt] as Vector3)
		else:
			t = (path[mini(j + 1, cnt - 1)] as Vector3) - (path[maxi(j - 1, 0)] as Vector3)
		t = t.normalized()
		var rf: Vector3 = Vector3.UP if absf(t.dot(Vector3.UP)) < 0.9 else Vector3.FORWARD
		var nx: Vector3 = t.cross(rf).normalized()
		var ny: Vector3 = t.cross(nx).normalized()
		for k: int in sides + 1:
			var a: float = TAU * float(k) / float(sides)
			var d: Vector3 = nx * cos(a) + ny * sin(a)
			vert(p + d * float(radii[j]), d, Vector2(float(k) / float(sides), float(j) / float(maxi(1, cnt - 1))))
	var segs: int = cnt if closed else cnt - 1
	for j: int in segs:
		var j2: int = (j + 1) % cnt
		for k: int in sides:
			var a: int = base + j * (sides + 1) + k
			var a2: int = base + j2 * (sides + 1) + k
			tri(a, a + 1, a2)
			tri(a + 1, a2 + 1, a2)
	if caps and not closed:
		for e: int in [0, cnt - 1]:
			var pe: Vector3 = path[e]
			var dir: Vector3 = ((path[e] as Vector3) - (path[1 if e == 0 else cnt - 2] as Vector3)).normalized()
			var ci: int = vert(pe, dir)
			for k: int in sides:
				var a: int = base + e * (sides + 1) + k
				var i1: int = vert(v[a], dir)
				var i2: int = vert(v[a + 1], dir)
				tri(ci, i1, i2)


## Cone/frustum between two points (flat-ish low poly).
func cone(a: Vector3, bb: Vector3, ra: float, rb: float, sides: int) -> void:
	sweep([a, bb], [ra, maxf(rb, 0.001)], sides, false, true)


## Faceted rock chunk: cube grid rounded toward an ellipsoid and displaced by noise (flat normals).
func rock(center: Vector3, size: Vector3, grid: int, sd: int, rough: float, round: float = 0.45, squash_top: float = 0.0) -> void:
	var half: Vector3 = size * 0.5
	for ax: int in 3:
		for sg: float in [-1.0, 1.0]:
			var nrm: Vector3 = Vector3.ZERO
			nrm[ax] = sg
			var a1: Vector3 = Vector3.ZERO
			a1[(ax + 1) % 3] = 1.0
			var a2: Vector3 = Vector3.ZERO
			a2[(ax + 2) % 3] = 1.0
			for i: int in grid:
				for j: int in grid:
					var u0: float = -1.0 + 2.0 * float(i) / float(grid)
					var u1: float = -1.0 + 2.0 * float(i + 1) / float(grid)
					var v0: float = -1.0 + 2.0 * float(j) / float(grid)
					var v1: float = -1.0 + 2.0 * float(j + 1) / float(grid)
					var p00: Vector3 = _rock_pt(nrm + a1 * u0 + a2 * v0, center, half, sd, rough, round, squash_top)
					var p10: Vector3 = _rock_pt(nrm + a1 * u1 + a2 * v0, center, half, sd, rough, round, squash_top)
					var p11: Vector3 = _rock_pt(nrm + a1 * u1 + a2 * v1, center, half, sd, rough, round, squash_top)
					var p01: Vector3 = _rock_pt(nrm + a1 * u0 + a2 * v1, center, half, sd, rough, round, squash_top)
					ftri(p00, p10, p11, center)
					ftri(p00, p11, p01, center)


static func _rock_pt(q: Vector3, center: Vector3, half: Vector3, sd: int, rough: float, round: float, squash_top: float) -> Vector3:
	var r: Vector3 = q.lerp(q.normalized() * 1.15, round)
	var d: float = (noise3(q * 2.3 + Vector3(float(sd), 0, 0), sd) - 0.5) * 2.0
	var d2: float = noise3(q * 5.1, sd + 50) - 0.5
	r *= 1.0 + rough * d + rough * 0.4 * d2
	if squash_top > 0.0 and r.y > 0.0:
		r.y *= 1.0 - squash_top
	return center + r * half


## Append another kit's geometry transformed (keeps colors / uv / bones).
func merge(o: RefCounted, xf: Transform3D = Transform3D()) -> void:
	var base: int = v.size()
	var ov: PackedVector3Array = o.get("v")
	var on: PackedVector3Array = o.get("n")
	var oc: PackedColorArray = o.get("c")
	var ou: PackedVector2Array = o.get("uv")
	for i: int in ov.size():
		v.append(xf * ov[i])
		n.append((xf.basis * on[i]).normalized())
	c.append_array(oc)
	uv.append_array(ou)
	b.append_array(o.get("b"))
	w.append_array(o.get("w"))
	var oi: PackedInt32Array = o.get("idx")
	for k: int in oi:
		idx.append(base + k)


func mesh(with_uv: bool = false, mat: Material = null) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	if with_uv:
		arrays[Mesh.ARRAY_TEX_UV] = uv
	if b.size() == v.size() * 4 and v.size() > 0:
		arrays[Mesh.ARRAY_BONES] = b
		arrays[Mesh.ARRAY_WEIGHTS] = w
	arrays[Mesh.ARRAY_INDEX] = idx
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if mat != null:
		m.surface_set_material(0, mat)
	return m


## Save named meshes as a PackedScene of MeshInstance3D children (what the game loads by child name).
static func save_meshes(parts: Dictionary, res_path: String) -> int:
	var root: Node3D = Node3D.new()
	root.name = res_path.get_file().get_basename()
	for k: String in parts:
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.name = k
		mi.mesh = parts[k]
		root.add_child(mi)
		mi.owner = root
	var ps: PackedScene = PackedScene.new()
	ps.pack(root)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(res_path.get_base_dir()))
	var err: int = ResourceSaver.save(ps, res_path, ResourceSaver.FLAG_COMPRESS)
	root.free()
	return err
