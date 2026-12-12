extends SceneTree
## Procedural golem parts (Aşama 23.5, variants Aşama 23.6), reproducible (own hash noise, no randomness):
##   godot --headless --path godot -s "$PWD/tools/art/make_golem.gd"
## -> godot/assets/gen/models/golem.scn (one variant since Aşama 23.8): MeshInstance3D "body", "head", "arm", "leg" (same part structure
## and pivots as GolemView: body centred, head on top, limbs hang from their pivot along -y). Every part is a few
## faceted rock chunks (displaced cube-spheres, flat normals) with stone vertex tones; the generated rock texture
## (assets/gen/tex/rock_albedo.png, tools/art/make_textures.gd) and the blue energy lines come from
## render/shaders/golem.gdshader (object-space triplanar), so no UVs are needed. Face (Aşama 23.8): brow slab, deep eye hollows, jaw rock (_face_rocks); no energy.
## Aşama 27: bulkier V1 (wider torso, back rock, bigger shoulders / fists), iron chains across the chest and manacles
## with broken chain ends on the wrists (IRON tone; the stone face is kept).
## V1 rough boulders, V2 cut blocks (angular, tight joints), V3 layered slate with blue crystal shards.

const OUT: String = "res://assets/gen/models/golem.scn"
## The one generated variant (Aşama 23.8: V1 rough boulders, the user's pick).
const VARIANT: int = 0
const STONE: Color = Color("#9d978b")
const STONE_DARK: Color = Color("#8a8478")
const EYE: Color = Color("#7fb2e6")
## Eye hollow tone (luma < 0.15 = socket in render/shaders/golem.gdshader).
const SOCKET: Color = Color("#14120f")

var _tris: int = 0
var _round: float = 0.45
var _squash: float = 0.0


func _init() -> void:
	_tris = 0
	_build(VARIANT)
	quit()


func _build(vi: int) -> void:
	var root: Node3D = Node3D.new()
	root.name = "golem_v%d" % (vi + 1)
	_round = [0.45, 0.08, 0.3][vi]
	_squash = [0.0, 0.0, 0.25][vi]
	var stone: Color = [STONE, Color("#bdbab2"), Color("#a9a8a6")][vi]
	var dark: Color = [STONE_DARK, Color("#a5a196"), Color("#8f8f90")][vi]
	# Slightly broken silhouette (Aşama 23.9: rougher chunks).
	var rough: float = [1.3, 0.45, 0.8][vi]
	var o: int = vi * 40
	var body: SurfaceTool = _begin()
	if vi == 2:
		# Stacked slate plates instead of one torso block.
		for l: int in 4:
			_chunk(body, Vector3(0, -0.33 + float(l) * 0.22, 0), Vector3(1.0 - absf(float(l) - 1.5) * 0.08, 0.26, 0.72), 3, 1 + l + o, stone if l % 2 == 0 else dark, 0.1)
	else:
		# Aşama 27: bulkier, cruder mass (wider torso, hunched shoulder boulders, a back rock, belly slab).
		_chunk(body, Vector3(0, 0, 0), Vector3(1.25, 1.05, 0.9), 4 if vi == 0 else 2, 1 + o, stone, 0.15 * rough)
		_chunk(body, Vector3(0.05, 0.12, -0.36), Vector3(0.95, 0.75, 0.5), 3, 5 + o, dark, 0.2 * rough)
	_chunk(body, Vector3(-0.58, 0.38, 0.0), Vector3(0.66, 0.55, 0.7), 3 if vi != 1 else 2, 2 + o, dark, 0.18 * rough)
	_chunk(body, Vector3(0.58, 0.38, 0.0), Vector3(0.66, 0.55, 0.7), 3 if vi != 1 else 2, 3 + o, dark, 0.18 * rough)
	_chunk(body, Vector3(0, -0.46, 0.08), Vector3(0.9, 0.38, 0.68), 3 if vi != 1 else 2, 4 + o, dark, 0.16 * rough)
	# Chain across the chest (left shoulder -> right hip), iron links resting on the stone.
	_chain(body, [Vector3(-0.62, 0.55, 0.3), Vector3(-0.2, 0.2, 0.5), Vector3(0.25, -0.2, 0.48), Vector3(0.6, -0.5, 0.3)], 0.07)
	_chain(body, [Vector3(-0.62, 0.55, 0.3), Vector3(-0.3, 0.5, -0.55), Vector3(0.4, -0.3, -0.62), Vector3(0.6, -0.5, 0.3)], 0.07)
	if vi == 1:
		# Rune keystone on the chest.
		_chunk(body, Vector3(0, -0.05, 0.36), Vector3(0.22, 0.28, 0.06), 1, 7, dark, 0.0)
	if vi == 2:
		var sr: float = _round
		_round = 0.0
		for c: int in 5:
			var side: float = -1.0 if c % 2 == 0 else 1.0
			var p: Vector3 = Vector3(side * (0.35 + 0.08 * float(c)), 0.5 + 0.05 * float(c), -0.15 - 0.05 * float(c))
			_chunk(body, p, Vector3(0.1, 0.32 + 0.06 * float(c % 3), 0.1), 1, 60 + c, EYE, 0.25)
		_round = sr
	_add(root, "body", body)
	var head: SurfaceTool = _begin()
	_chunk(head, Vector3(0, 0, 0), Vector3(0.58, 0.42, 0.52) if vi != 1 else Vector3(0.55, 0.38, 0.5), 3 if vi != 1 else 2, 7 + o, dark, 0.15 * rough)
	_face_rocks(head, stone, dark, rough, o)
	_add(root, "head", head)
	var arm: SurfaceTool = _begin()
	_chunk(arm, Vector3(0, -0.28, 0), Vector3(0.44, 0.62, 0.44), 3 if vi != 1 else 2, 8 + o, dark, 0.16 * rough)
	_chunk(arm, Vector3(0, -0.84, 0.03), Vector3(0.56, 0.55, 0.56) if vi != 1 else Vector3(0.46, 0.42, 0.46), 3 if vi != 1 else 2, 9 + o, stone, 0.19 * rough)
	# Iron manacle at the wrist with a broken chain end hanging from it.
	_ring(arm, Vector3(0, -0.6, 0), 0.25, 0.05, Vector3.UP)
	_chain(arm, [Vector3(0.22, -0.62, 0.05), Vector3(0.3, -0.85, 0.1), Vector3(0.28, -1.15, 0.12)], 0.06)
	_add(root, "arm", arm)
	var leg: SurfaceTool = _begin()
	_chunk(leg, Vector3(0, -0.28, 0), Vector3(0.46, 0.58, 0.46), 3 if vi != 1 else 2, 10 + o, dark, 0.16 * rough)
	_chunk(leg, Vector3(0, -0.68, 0.06), Vector3(0.54, 0.32, 0.62), 3 if vi != 1 else 2, 11 + o, stone, 0.14 * rough)
	_add(root, "leg", leg)
	var ps: PackedScene = PackedScene.new()
	ps.pack(root)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var err: int = ResourceSaver.save(ps, OUT, ResourceSaver.FLAG_COMPRESS)
	print("make_golem: %s err=%d triangles=%d" % [OUT, err, _tris])
	root.free()


## Stone face (Aşama 23.8; not humanoid, no mouth / nose): a jutting brow slab, two deep eye hollows under it (SOCKET
## tone: the golem shader darkens them to near black with only a faint pale glow), a heavy jaw rock below and two
## cheek stones; all on the head part, so the face moves with the animations.
func _face_rocks(head: SurfaceTool, stone: Color, dark: Color, rough: float, o: int) -> void:
	var sr: float = _round
	_round = 0.25
	_chunk(head, Vector3(0, 0.1, 0.2), Vector3(0.62, 0.13, 0.16), 2, 70 + o, stone, 0.18 * rough)
	_chunk(head, Vector3(-0.135, -0.03, 0.245), Vector3(0.15, 0.11, 0.07), 2, 71 + o, SOCKET, 0.08)
	_chunk(head, Vector3(0.135, -0.03, 0.245), Vector3(0.15, 0.11, 0.07), 2, 72 + o, SOCKET, 0.08)
	_chunk(head, Vector3(-0.2, -0.07, 0.22), Vector3(0.16, 0.12, 0.14), 2, 73 + o, dark, 0.2 * rough)
	_chunk(head, Vector3(0.2, -0.07, 0.22), Vector3(0.16, 0.12, 0.14), 2, 74 + o, dark, 0.2 * rough)
	_chunk(head, Vector3(0, -0.2, 0.14), Vector3(0.46, 0.2, 0.36), 2, 75 + o, dark, 0.16 * rough)
	_round = sr


## Iron tone (luma above the socket threshold of golem.gdshader).
const IRON: Color = Color("#4c4844")


## Chain along a polyline: alternating links (flattened tori), each link turned 90° from the previous one.
func _chain(st: SurfaceTool, pts: Array, link: float) -> void:
	var flip: bool = false
	for i: int in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var n: int = maxi(1, int(a.distance_to(b) / (link * 1.5)))
		var dir: Vector3 = (b - a).normalized()
		for j: int in n:
			var p: Vector3 = a.lerp(b, (float(j) + 0.5) / float(n))
			var side: Vector3 = dir.cross(Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT).normalized()
			if flip:
				side = dir.cross(side).normalized()
			flip = not flip
			_link(st, p, dir, side, link)


## One chain link: torus stretched along dir, lying in the dir / side plane.
func _link(st: SurfaceTool, c: Vector3, dir: Vector3, side: Vector3, size: float) -> void:
	var nrm: Vector3 = dir.cross(side).normalized()
	var seg: int = 8
	var tube: int = 4
	var r: float = size * 0.22
	for i: int in seg:
		for j: int in tube:
			var q: Array = []
			for di: int in 2:
				for dj: int in 2:
					var u: float = TAU * float(i + di) / float(seg)
					var v: float = TAU * float(j + dj) / float(tube)
					var ring: Vector3 = dir * cos(u) * size * 0.75 + side * sin(u) * size * 0.45
					var out: Vector3 = (dir * cos(u) * 0.45 + side * sin(u) * 0.75).normalized()
					q.append(c + ring + (out * cos(v) + nrm * sin(v)) * r)
			var um: float = TAU * (float(i) + 0.5) / float(seg)
			var tc: Vector3 = c + dir * cos(um) * size * 0.75 + side * sin(um) * size * 0.45
			_face(st, q[0], q[1], q[3], tc, IRON, 900)
			_face(st, q[0], q[3], q[2], tc, IRON, 900)


## Band around an axis (manacle): a short thick ring.
func _ring(st: SurfaceTool, c: Vector3, radius: float, half_h: float, axis: Vector3) -> void:
	var seg: int = 10
	for i: int in seg:
		var a0: float = TAU * float(i) / float(seg)
		var a1: float = TAU * float(i + 1) / float(seg)
		var p0: Vector3 = Vector3(cos(a0) * radius, 0, sin(a0) * radius)
		var p1: Vector3 = Vector3(cos(a1) * radius, 0, sin(a1) * radius)
		var up: Vector3 = axis * half_h
		_face(st, c + p0 - up, c + p1 - up, c + p1 + up, c, IRON, 901)
		_face(st, c + p0 - up, c + p1 + up, c + p0 + up, c, IRON, 901)
		_face(st, c + p0 + up, c + p1 + up, c + up, c - up * 3.0, IRON, 901)
		_face(st, c + p0 - up, c + p1 - up, c - up, c + up * 3.0, IRON, 901)


func _begin() -> SurfaceTool:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _add(root: Node3D, name: String, st: SurfaceTool) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = name
	mi.mesh = st.commit()
	root.add_child(mi)
	mi.owner = root


static func _h(x: int, y: int, z: int, s: int) -> float:
	var n: int = (x * 73856093 ^ y * 19349663 ^ z * 83492791 ^ s * 2654435761) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


static func _noise(p: Vector3, s: int) -> float:
	var i: Vector3i = Vector3i(floori(p.x), floori(p.y), floori(p.z))
	var f: Vector3 = p - Vector3(i)
	f = f * f * (Vector3.ONE * 3.0 - f * 2.0)
	var v: float = 0.0
	for c: int in 8:
		var o: Vector3i = Vector3i(c & 1, (c >> 1) & 1, (c >> 2) & 1)
		var w: float = (f.x if o.x == 1 else 1.0 - f.x) * (f.y if o.y == 1 else 1.0 - f.y) * (f.z if o.z == 1 else 1.0 - f.z)
		v += w * _h(i.x + o.x, i.y + o.y, i.z + o.z, s)
	return v


## Rock chunk: cube grid (n x n per face) rounded toward an ellipsoid, displaced by noise, faceted (flat normals).
func _chunk(st: SurfaceTool, c: Vector3, size: Vector3, n: int, sd: int, col: Color, rough: float) -> void:
	var half: Vector3 = size * 0.5
	var pt: Callable = func(q: Vector3) -> Vector3:
		var sph: Vector3 = q.normalized() * 1.0
		var r: Vector3 = q.lerp(sph * 1.15, _round)
		var d: float = (_noise(q * 2.3 + Vector3(sd, 0, 0), sd) - 0.5) * 2.0
		var d2: float = (_noise(q * 5.1, sd + 50) - 0.5)
		r *= 1.0 + rough * d + rough * 0.4 * d2
		if _squash > 0.0:
			r.y *= 1.0 - _squash
		return c + r * half
	for ax: int in 3:
		for sgn: float in [-1.0, 1.0]:
			var nrm: Vector3 = Vector3.ZERO
			nrm[ax] = sgn
			var a1: Vector3 = Vector3.ZERO
			a1[(ax + 1) % 3] = 1.0
			var a2: Vector3 = Vector3.ZERO
			a2[(ax + 2) % 3] = 1.0
			for i: int in n:
				for j: int in n:
					var u0: float = -1.0 + 2.0 * float(i) / float(n)
					var u1: float = -1.0 + 2.0 * float(i + 1) / float(n)
					var v0: float = -1.0 + 2.0 * float(j) / float(n)
					var v1: float = -1.0 + 2.0 * float(j + 1) / float(n)
					var p00: Vector3 = pt.call(nrm + a1 * u0 + a2 * v0)
					var p10: Vector3 = pt.call(nrm + a1 * u1 + a2 * v0)
					var p11: Vector3 = pt.call(nrm + a1 * u1 + a2 * v1)
					var p01: Vector3 = pt.call(nrm + a1 * u0 + a2 * v1)
					_face(st, p00, p10, p11, c, col, sd)
					_face(st, p00, p11, p01, c, col, sd)


## Flat-shaded triangle wound clockwise seen from outside (Godot front face); tone varies per facet.
func _face(st: SurfaceTool, a: Vector3, b: Vector3, d: Vector3, c: Vector3, col: Color, sd: int) -> void:
	var fn: Vector3 = (b - a).cross(d - a).normalized()
	var mid: Vector3 = (a + b + d) / 3.0
	var out: bool = fn.dot(mid - c) > 0.0
	if out:
		fn = -fn
		var t: Vector3 = b
		b = d
		d = t
	# fn now points inward for CW order; the vertex normal is the outward facet normal.
	var k: float = 0.92 + 0.12 * _noise(mid * 7.0, sd + 99)
	var avg: float = ((a - c).length() + (b - c).length() + (d - c).length()) / 3.0
	for p: Vector3 in [a, b, d]:
		# Vertex AO + edge wear (Aşama 23.9): lower half of each chunk darker (contact / crevice shade), vertices
		# sticking out past the facet average a little lighter (worn edges). Socket tone stays untouched.
		var kk: float = k
		if col.r > 0.15:
			kk *= lerpf(0.72, 1.0, smoothstep(-0.25, 0.2, p.y - c.y))
			kk *= 1.0 + clampf(((p - c).length() / maxf(0.001, avg) - 1.0) * 0.6, -0.08, 0.1)
		st.set_normal(-fn)
		st.set_color(Color(col.r * kk, col.g * kk, col.b * kk))
		st.add_vertex(p)
	_tris += 1
