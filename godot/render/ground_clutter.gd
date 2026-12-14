class_name GroundClutter
extends RefCounted
## Ground cover near the camera (Aşama 29, docs/VISUAL_STANDARD.md: ground clutter ≤ 60 triangles a piece), render only,
## built per terrain chunk in the chunk worker (pure, thread-safe): one merged opaque surface of faceted low-poly
## stones / pebbles (triplanar rock texture, base buried, darker underside = baked contact AO) and one merged
## alpha-card surface (atlas tools/art/blender/ground.py ground_clutter.png: dry grass tufts and withered weeds as
## crossed vertical cards, rotten-leaf clumps and fallen twigs as flat cards on the ground). Placement follows the
## per-vertex ground layer weights (GroundLayers; Aşama 30.5+31: biome layers by material name, so cover follows the
## same ecological distribution): stones on gravel / scree / pebbles, dry tufts on dry heath, green tufts on grass /
## moss, leaves and twigs on leaf litter / forest soil, little on mud / paving / roads. UV2 = the piece's XZ anchor (distance thinning in the shaders: the
## whole piece stays or goes, its hash comes from the anchor).

## Jittered candidate grid spacing (m).
const CELL: float = 0.5
## Aşama 31.1 vegetation clumping field (render only, fixed seed).
static var _CLUMP: FastNoiseLite = _make_clump()
## Second vegetation candidate (quality clutterExtra; set by WorldView before the chunk worker starts).
static var _extra: bool = false
## Aşama 32 baked ground fields (moisture / flow for clumping); set by WorldView before the chunk worker starts.
static var bake: TerrainBake
## Aşama 32.3b-2: the production cover (CoverWorld) is on: only the road stones are built here (pilot), the cards,
## pebbles, plants, twigs and grass come from CoverWorld. Set by WorldView before the chunk worker starts.
static var cards_off: bool = false


static func _make_clump() -> FastNoiseLite:
	var nz: FastNoiseLite = FastNoiseLite.new()
	nz.seed = 9137
	nz.frequency = 0.22
	nz.fractal_octaves = 2
	return nz


## Returns [stone_arrays, card_arrays]; an entry is an empty Array when the chunk has no piece of that kind.
static func build(k: Vector2i, chunk: float, n: int, verts: PackedVector3Array, norms: PackedVector3Array, gl: GroundLayers, lws: PackedFloat32Array, road: PackedVector2Array, density: float) -> Array:
	var nl: int = gl.layer_count()
	var i_earth: int = gl.index_of("packed_earth")
	var i_soil: int = gl.index_of("forest_soil")
	var i_mud: int = gl.index_of("mud")
	var i_moss: int = gl.index_of("moss")
	var i_leaf: int = gl.index_of("leaf_litter")
	var i_heath: int = gl.index_of("dry_heath")
	var i_grass: int = gl.index_of("grass")
	var i_grav: int = gl.index_of("gravel")
	var i_peb: int = gl.index_of("pebbles")
	var i_pave: int = gl.index_of("paving")
	var i_scree: int = gl.index_of("scree")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(k.x * 7919 + 13, k.y * 104729 + 7))
	var sv: PackedVector3Array = PackedVector3Array()
	var sn: PackedVector3Array = PackedVector3Array()
	var sc: PackedColorArray = PackedColorArray()
	var s2: PackedVector2Array = PackedVector2Array()
	var cv: PackedVector3Array = PackedVector3Array()
	var cn: PackedVector3Array = PackedVector3Array()
	var cc: PackedColorArray = PackedColorArray()
	var cu: PackedVector2Array = PackedVector2Array()
	var c2: PackedVector2Array = PackedVector2Array()
	var step: float = chunk / float(n - 1)
	var cells: int = int(chunk / CELL)
	var x0: float = verts[0].x
	var z0: float = verts[0].z
	for cj: int in cells:
		for ci: int in cells:
			var lx: float = (float(ci) + rng.randf()) * CELL
			var lz: float = (float(cj) + rng.randf()) * CELL
			var fi: float = lx / step
			var fj: float = lz / step
			var i0: int = mini(int(fi), n - 2)
			var j0: int = mini(int(fj), n - 2)
			var tx: float = fi - float(i0)
			var tz: float = fj - float(j0)
			var a: int = j0 * n + i0
			var y: float = lerpf(lerpf(verts[a].y, verts[a + 1].y, tx), lerpf(verts[a + n].y, verts[a + n + 1].y, tx), tz)
			var vi: int = (j0 + int(tz + 0.5)) * n + i0 + int(tx + 0.5)
			var nrm: Vector3 = norms[vi]
			if nrm.y < 0.8:
				continue
			var o: int = vi * nl
			var w_earth: float = (lws[o + i_earth] if i_earth >= 0 else 0.0) + (lws[o + i_soil] * 0.6 if i_soil >= 0 else 0.0)
			var w_mud: float = lws[o + i_mud] if i_mud >= 0 else 0.0
			var w_moss: float = lws[o + i_moss] if i_moss >= 0 else 0.0
			var w_sparse: float = lws[o + i_grass] if i_grass >= 0 else 0.0
			var w_leaf: float = (lws[o + i_leaf] if i_leaf >= 0 else 0.0) + (lws[o + i_soil] * 0.3 if i_soil >= 0 else 0.0)
			var w_grav: float = (lws[o + i_grav] if i_grav >= 0 else 0.0) + (lws[o + i_peb] * 0.8 if i_peb >= 0 else 0.0)
			var w_pave: float = lws[o + i_pave] if i_pave >= 0 else 0.0
			var w_scree: float = lws[o + i_scree] if i_scree >= 0 else 0.0
			var w_grass: float = lws[o + i_heath] if i_heath >= 0 else 0.0
			# clumps (3-6 m): dense tussocks and thinner gaps, not evenly spaced dots
			var clump: float = clampf(_CLUMP.get_noise_2d(x0 + lx, z0 + lz) * 0.5 + 0.5, 0.0, 1.0)
			# road surface (ruts) stays clean, the middle strip keeps a little grass
			var rd: float = road[vi].x
			var on_road: float = (1.0 - smoothstep(0.9, 1.3, rd)) * (1.0 - w_pave)
			var p_stone: float = (0.02 + 0.09 * w_earth + 0.3 * w_grav + 0.4 * w_scree + 0.02 * w_moss + 0.02 * w_pave) * (1.0 - on_road * 0.7)
			# Aşama 32: photo cards (CC0, tools/terrain/cover_cards.py atlas). Clumps follow the baked moisture / flow
			# (damp hollows and channel banks dense, dry crests sparse) with a light noise term.
			var moist: float = 0.45
			var flow: float = 0.0
			if bake != null:
				var fc: Color = bake.rgba(3, x0 + lx, z0 + lz)
				moist = fc.r
				flow = fc.g
			var wetband: float = smoothstep(0.3, 0.6, moist) * (1.0 - smoothstep(0.85, 1.0, moist))
			clump = clampf(0.25 + 0.55 * wetband + 0.35 * smoothstep(0.15, 0.6, flow) + (clump - 0.5) * 0.5, 0.0, 1.0)
			# trodden ground in villages / camps: little cover (also the budget: settlements are the heaviest views)
			var trod: float = gl.settle_at(x0 + lx, z0 + lz)
			var veg_k: float = (1.0 - on_road * 0.85) * (1.0 - w_mud * 0.3) * (0.35 + 1.1 * clump) * (1.0 - 0.75 * trod)
			var p_plant: float = (0.04 * w_sparse + 0.05 * w_moss + 0.02 * w_grass + 0.03 * w_leaf) * veg_k * (0.4 + 1.2 * wetband)
			var p_twig: float = (0.015 + 0.06 * w_leaf + 0.02 * w_grass + 0.015 * w_earth) * (1.0 - on_road * 0.8) * (1.0 - w_mud * 0.7)
			var r: float = rng.randf() / maxf(density, 0.01)
			var p: Vector3 = Vector3(x0 + lx, y, z0 + lz)
			var hsh: Vector2 = Vector2(p.x, p.z)
			# Aşama 32 road surface near the camera: real stone meshes (flattened natural rocks, half buried) on the
			# paving / packed road, grass tufts between them
			var p_cob: float = (bake.pilot_at(x0 + lx, z0 + lz) if bake != null else 0.0) * (0.55 * w_pave + 0.07 * w_earth + 0.12 * w_grav) * clampf(1.0 - smoothstep(0.8, 1.15, rd), 0.0, 1.0)
			if r < p_cob:
				var cr: float = rng.randf_range(0.1, 0.22) * (1.25 if w_pave > 0.4 else 1.0)
				_natural_rock(rng, 0, p + Vector3(0.0, -cr * 0.32, 0.0), nrm, Vector3(cr, cr * rng.randf_range(0.35, 0.55), cr * rng.randf_range(0.7, 1.0)), Color(1, 1, 1), hsh, sv, sn, sc, s2)
				if not cards_off and rng.randf() < 0.35 + 0.4 * w_pave:
					var pg: Vector3 = p + Vector3(rng.randf_range(-0.25, 0.25), 0.0, rng.randf_range(-0.25, 0.25))
					_cross(rng, pg, rng.randf_range(0.35, 0.55), 0.4, 1 if rng.randf() < 0.6 else 0, Vector2(pg.x, pg.z), cv, cn, cc, cu, c2)
				continue
			r -= p_cob
			if cards_off:
				continue
			if r < p_stone:
				var big: float = pow(rng.randf(), 3.0)
				var rad: float = 0.06 + big * (0.2 + 0.25 * w_scree)
				_stone(rng, p, nrm, rad, hsh, sv, sn, sc, s2)
				continue
			r -= p_stone
			# (grass tussocks: clump pass below, Aşama 32.1)
			if r < p_plant:
				# small wild plants: nettle (damp, settlement edges), weed, dandelion / celandine rosettes (meadow)
				var pk: float = rng.randf()
				var cell: int = 3 if pk < 0.3 else (4 if pk < 0.6 else (6 if pk < 0.85 else 5))
				var ph: float = 0.75 if cell == 3 else (0.5 if cell == 4 else 0.4)
				_cross(rng, p, ph * rng.randf_range(0.8, 1.2), ph * rng.randf_range(0.8, 1.2), cell, hsh, cv, cn, cc, cu, c2)
				continue
			r -= p_plant
			if r < p_twig:
				_flat(rng, p, nrm, rng.randf_range(0.5, 0.9), 7, hsh, cv, cn, cc, cu, c2)
	if not cards_off:
		_grass_clumps(rng, chunk, n, step, x0, z0, verts, norms, gl, lws, road, density, cv, cn, cc, cu, c2)
	var out: Array = [[], []]
	if not sv.is_empty():
		var sa: Array = []
		sa.resize(Mesh.ARRAY_MAX)
		sa[Mesh.ARRAY_VERTEX] = sv
		sa[Mesh.ARRAY_NORMAL] = sn
		sa[Mesh.ARRAY_COLOR] = sc
		sa[Mesh.ARRAY_TEX_UV2] = s2
		out[0] = sa
	if not cv.is_empty():
		var ca: Array = []
		ca.resize(Mesh.ARRAY_MAX)
		ca[Mesh.ARRAY_VERTEX] = cv
		ca[Mesh.ARRAY_NORMAL] = cn
		ca[Mesh.ARRAY_COLOR] = cc
		ca[Mesh.ARRAY_TEX_UV] = cu
		ca[Mesh.ARRAY_TEX_UV2] = c2
		out[1] = ca
	return out


## Aşama 32.1 grass in clumps (was one tuft per jittered 0.5 m cell = rows of evenly spaced, equal tufts):
## clump centres on a 2.4 m jittered grid (offset by a whole cell, so no lattice shows), chance from the dry / meadow
## grass share at the centre; each clump 2-14 tufts scattered around it (gaussian, 0.35-1.3 m), taller in the middle,
## random size, lean and type mix; gaps between clumps stay bare. A few lone tufts in between.
const CLUMP_CELL: float = 2.4


static func _grass_clumps(rng: RandomNumberGenerator, chunk: float, n: int, step: float, x0: float, z0: float, verts: PackedVector3Array, norms: PackedVector3Array, gl: GroundLayers, lws: PackedFloat32Array, road: PackedVector2Array, density: float, cv: PackedVector3Array, cn: PackedVector3Array, cc: PackedColorArray, cu: PackedVector2Array, c2: PackedVector2Array) -> void:
	var cells: int = int(chunk / CLUMP_CELL)
	var extra: float = 1.5 if _extra else 1.0
	for cj: int in cells:
		for ci: int in cells:
			var cx: float = (float(ci) + rng.randf() * 1.6 - 0.3) * CLUMP_CELL
			var cz: float = (float(cj) + rng.randf() * 1.6 - 0.3) * CLUMP_CELL
			var g: Vector2 = _grass_at(cx, cz, chunk, n, step, x0, z0, norms, gl, lws, road)
			var pv: float = g.x + g.y
			var lone: bool = false
			if rng.randf() >= minf(1.0, pv * density * 4.5):
				# lone tuft between clumps
				if rng.randf() >= pv * density * 1.2:
					continue
				lone = true
			var cnt: int = 1 if lone else 2 + int(pow(rng.randf(), 1.3) * 12.0 * clampf(pv, 0.3, 1.2) * extra)
			var rad: float = rng.randf_range(0.35, 1.3)
			var dry: bool = rng.randf() < g.x / maxf(pv, 0.001)
			var hb: float = rng.randf_range(0.4, 0.95)
			for t: int in cnt:
				var a: float = rng.randf() * TAU
				var rr: float = minf(rad * sqrt(-2.0 * log(maxf(rng.randf(), 0.0001))) * 0.55, rad * 1.8)
				var lx: float = cx + cos(a) * rr
				var lz: float = cz + sin(a) * rr
				if lx < 0.0 or lz < 0.0 or lx >= chunk or lz >= chunk:
					continue
				var gt: Vector2 = _grass_at(lx, lz, chunk, n, step, x0, z0, norms, gl, lws, road)
				if gt.x + gt.y < 0.08:
					continue
				var y: float = _ground_y(verts, n, step, lx, lz)
				var h: float = hb * (1.0 - 0.45 * clampf(rr / rad, 0.0, 1.0)) * rng.randf_range(0.6, 1.3)
				var cell: int = (0 if rng.randf() < 0.55 else 2) if dry != (rng.randf() < 0.15) else 1
				var p: Vector3 = Vector3(x0 + lx, y, z0 + lz)
				_cross(rng, p, h, h, cell, Vector2(p.x, p.z), cv, cn, cc, cu, c2)


## Dry / meadow grass chance at chunk-local (lx, lz) (the old per-cell terms): Vector2(dry, meadow); 0 on roads,
## steep ground, mud and trodden settlements.
static func _grass_at(lx: float, lz: float, chunk: float, n: int, step: float, x0: float, z0: float, norms: PackedVector3Array, gl: GroundLayers, lws: PackedFloat32Array, road: PackedVector2Array) -> Vector2:
	lx = clampf(lx, 0.0, chunk)
	lz = clampf(lz, 0.0, chunk)
	var vi: int = mini(int(lz / step + 0.5), n - 1) * n + mini(int(lx / step + 0.5), n - 1)
	if norms[vi].y < 0.8:
		return Vector2.ZERO
	var nl: int = gl.layer_count()
	var o: int = vi * nl
	var w_soil: float = _w(lws, o, gl.index_of("forest_soil"))
	var w_earth: float = _w(lws, o, gl.index_of("packed_earth")) + w_soil * 0.6
	var w_mud: float = _w(lws, o, gl.index_of("mud"))
	var w_moss: float = _w(lws, o, gl.index_of("moss"))
	var w_sparse: float = _w(lws, o, gl.index_of("grass"))
	var w_leaf: float = _w(lws, o, gl.index_of("leaf_litter")) + w_soil * 0.3
	var w_pave: float = _w(lws, o, gl.index_of("paving"))
	var w_heath: float = _w(lws, o, gl.index_of("dry_heath"))
	var rd: float = road[vi].x
	var on_road: float = (1.0 - smoothstep(0.9, 1.3, rd)) * (1.0 - w_pave)
	var moist: float = 0.45
	var flow: float = 0.0
	if bake != null:
		var fc: Color = bake.rgba(3, x0 + lx, z0 + lz)
		moist = fc.r
		flow = fc.g
	var wetband: float = smoothstep(0.3, 0.6, moist) * (1.0 - smoothstep(0.85, 1.0, moist))
	var clump: float = clampf(_CLUMP.get_noise_2d(x0 + lx, z0 + lz) * 0.5 + 0.5, 0.0, 1.0)
	clump = clampf(0.25 + 0.55 * wetband + 0.35 * smoothstep(0.15, 0.6, flow) + (clump - 0.5) * 0.5, 0.0, 1.0)
	var trod: float = gl.settle_at(x0 + lx, z0 + lz)
	var veg_k: float = (1.0 - on_road * 0.9) * (1.0 - w_mud * 0.3) * (0.35 + 1.1 * clump) * (1.0 - 0.75 * trod) * (1.0 - w_pave)
	var p_dry: float = (0.95 * w_heath + 0.3 * w_sparse + 0.14 * w_earth + 0.12 * w_leaf + 0.1 * w_mud) * veg_k * (1.0 - smoothstep(0.55, 0.8, moist) * 0.6)
	var p_mead: float = (0.5 * w_moss + 0.85 * w_sparse + 0.15 * w_heath + 0.12 * w_mud) * veg_k * (0.5 + smoothstep(0.35, 0.65, moist))
	return Vector2(p_dry, p_mead)


static func _w(lws: PackedFloat32Array, o: int, i: int) -> float:
	return lws[o + i] if i >= 0 else 0.0


static func _ground_y(verts: PackedVector3Array, n: int, step: float, lx: float, lz: float) -> float:
	var fi: float = lx / step
	var fj: float = lz / step
	var i0: int = mini(int(fi), n - 2)
	var j0: int = mini(int(fj), n - 2)
	var tx: float = fi - float(i0)
	var tz: float = fj - float(j0)
	var a: int = j0 * n + i0
	return lerpf(lerpf(verts[a].y, verts[a + 1].y, tx), lerpf(verts[a + n].y, verts[a + n + 1].y, tx), tz)


## Aşama 32 natural rock family (render only): displaced icospheres with eroded tops (rounded crowns, sharp
## ridges from |noise|, flat buried base), smooth normals, baked AO darker towards the base. Variant 0 / 1 = small
## (80 tris, road stones, scree), 2-5 = large (320 tris, boulders out of steep / eroded ground). Built once in
## prepare() (main thread) before the chunk worker reads them.
static var _rocks: Array[Array] = []


## Cover atlas grid [cols, rows] (cover_atlas.json), set in prepare() before the chunk worker starts.
static var _grid: Vector2i = Vector2i(4, 2)


static func prepare() -> void:
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/terrain/cover_atlas.json"))
	if meta is Dictionary and (meta as Dictionary).has("grid"):
		_grid = Vector2i(int(meta["grid"][0]), int(meta["grid"][1]))
	else:
		push_error("GroundClutter: cover_atlas.json has no grid [cols, rows]")
	if not _rocks.is_empty():
		return
	for v: int in 6:
		_rocks.append(_make_rock(v, 1 if v < 2 else 2))


static func _make_rock(seed: int, subdiv: int) -> Array:
	# icosahedron
	var t: float = (1.0 + sqrt(5.0)) / 2.0
	var pts: PackedVector3Array = PackedVector3Array([Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)])
	var tris: PackedInt32Array = PackedInt32Array([0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1])
	for i: int in pts.size():
		pts[i] = pts[i].normalized()
	for _s: int in subdiv:
		var mid: Dictionary = {}
		var nt: PackedInt32Array = PackedInt32Array()
		for f: int in tris.size() / 3:
			var ids: Array[int] = [tris[f * 3], tris[f * 3 + 1], tris[f * 3 + 2]]
			var m: Array[int] = []
			for e: int in 3:
				var a: int = ids[e]
				var b: int = ids[(e + 1) % 3]
				var key: int = mini(a, b) * 100000 + maxi(a, b)
				if not mid.has(key):
					pts.append(((pts[a] + pts[b]) * 0.5).normalized())
					mid[key] = pts.size() - 1
				m.append(mid[key])
			nt.append_array([ids[0], m[0], m[2], ids[1], m[1], m[0], ids[2], m[2], m[1], m[0], m[1], m[2]])
		tris = nt
	var nz: FastNoiseLite = FastNoiseLite.new()
	nz.seed = 4100 + seed * 17
	nz.frequency = 1.1
	nz.fractal_octaves = 3
	var ridge: FastNoiseLite = FastNoiseLite.new()
	ridge.seed = 5200 + seed * 31
	ridge.frequency = 1.9
	var sq: Vector3 = Vector3(1.0 + 0.25 * sin(float(seed) * 1.7), 0.75 + 0.2 * cos(float(seed) * 2.3), 1.0 - 0.2 * sin(float(seed) * 0.9))
	var ao: PackedFloat32Array = PackedFloat32Array()
	ao.resize(pts.size())
	for i: int in pts.size():
		var d: Vector3 = pts[i]
		var r: float = 1.0 + 0.22 * nz.get_noise_3dv(d * 1.3) - 0.12 * absf(ridge.get_noise_3dv(d * 1.6))
		var q: Vector3 = d * r * sq
		# eroded crown: the top flattens a little, the base is cut flat (buried)
		if q.y > 0.45:
			q.y = 0.45 + (q.y - 0.45) * 0.7
		q.y = maxf(q.y, -0.35)
		pts[i] = q
		ao[i] = clampf(0.45 + 0.75 * (q.y + 0.35), 0.45, 1.0)
	var nrm: PackedVector3Array = PackedVector3Array()
	nrm.resize(pts.size())
	for f: int in tris.size() / 3:
		var a: Vector3 = pts[tris[f * 3]]
		var b: Vector3 = pts[tris[f * 3 + 1]]
		var c: Vector3 = pts[tris[f * 3 + 2]]
		var fn: Vector3 = (b - a).cross(c - a)
		for e: int in 3:
			nrm[tris[f * 3 + e]] += fn
	for i: int in nrm.size():
		nrm[i] = nrm[i].normalized()
	return [pts, nrm, ao, tris]


## Appends rock variant v, scaled by size (half extents), yawed at random, tilted to the ground, at p.
static func _natural_rock(rng: RandomNumberGenerator, v: int, p: Vector3, up: Vector3, size: Vector3, tint: Color, hsh: Vector2, sv: PackedVector3Array, sn: PackedVector3Array, sc: PackedColorArray, s2: PackedVector2Array) -> void:
	var rk: Array = _rocks[(v + rng.randi_range(0, 1)) if v < 2 else v]
	var pts: PackedVector3Array = rk[0]
	var nrm: PackedVector3Array = rk[1]
	var ao: PackedFloat32Array = rk[2]
	var tris: PackedInt32Array = rk[3]
	var tilt: Basis = Basis(Vector3(0, 1, 0).cross(up).normalized(), acos(clampf(up.y, -1.0, 1.0)) * 0.8) if up.y < 0.999 else Basis.IDENTITY
	var b: Basis = tilt * Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(size)
	var nb: Basis = b.inverse().transposed()
	var g: float = rng.randf_range(0.82, 1.12)
	var tc: Color = Color(tint.r * g * rng.randf_range(0.97, 1.04), tint.g * g, tint.b * g * rng.randf_range(0.93, 1.0))
	for i: int in tris.size():
		var vi: int = tris[i]
		sv.append(p + b * pts[vi])
		sn.append((nb * nrm[vi]).normalized())
		sc.append(tc * ao[vi])
		s2.append(hsh)
	# winding: Godot front faces are clockwise; the icosphere is counter-clockwise from outside
	var n0: int = sv.size() - tris.size()
	for f: int in tris.size() / 3:
		var a: int = n0 + f * 3
		var tv: Vector3 = sv[a + 1]
		sv[a + 1] = sv[a + 2]
		sv[a + 2] = tv
		var tn: Vector3 = sn[a + 1]
		sn[a + 1] = sn[a + 2]
		sn[a + 2] = tn
		var tcc: Color = sc[a + 1]
		sc[a + 1] = sc[a + 2]
		sc[a + 2] = tcc


## Aşama 32 rocks out of the eroded ground (all chunks, all qualities; count scaled by `amount`): boulders where the
## ground is steep, eroded or at a cliff foot, half buried, with a few scree stones around the base. Candidates on a
## 2 m jittered grid, chances from the baked fields (erosion, debris) + slope + cliff factor (UV.y).
static func build_rocks(k: Vector2i, chunk: float, n: int, verts: PackedVector3Array, norms: PackedVector3Array, road: PackedVector2Array, amount: float) -> Array:
	var sv: PackedVector3Array = PackedVector3Array()
	var sn: PackedVector3Array = PackedVector3Array()
	var sc: PackedColorArray = PackedColorArray()
	var s2: PackedVector2Array = PackedVector2Array()
	if bake == null or amount <= 0.0 or _rocks.is_empty():
		return []
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(k.x * 31337 + 5, k.y * 7177 + 3))
	var step: float = chunk / float(n - 1)
	var x0: float = verts[0].x
	var z0: float = verts[0].z
	var g: int = int(chunk / 2.0)
	for cj: int in g:
		for ci: int in g:
			var lx: float = (float(ci) + rng.randf()) * 2.0
			var lz: float = (float(cj) + rng.randf()) * 2.0
			var vi: int = mini(int(lz / step + 0.5), n - 1) * n + mini(int(lx / step + 0.5), n - 1)
			var x: float = x0 + lx
			var z: float = z0 + lz
			var fl: Color = bake.rgba(3, x, z)
			var su: Color = bake.rgba(4, x, z)
			var nrm: Vector3 = norms[vi]
			var slope: float = 1.0 - nrm.y
			var cliff: float = road[vi].y
			var rd: float = road[vi].x
			if rd < 1.6 or rng.randf() >= bake.pilot_at(x, z):
				continue
			var p_rock: float = (fl.a * 0.25 + su.a * 0.8 + smoothstep(0.04, 0.2, slope) * 0.25 + smoothstep(0.05, 0.3, cliff) * (1.0 - smoothstep(0.5, 0.9, cliff)) * 0.45) * amount
			if rng.randf() >= p_rock:
				continue
			var big: float = rng.randf()
			var rad: float = 0.35 + big * big * (0.9 + 0.6 * cliff)
			var p: Vector3 = Vector3(x, verts[vi].y, z)
			var hsh: Vector2 = Vector2(x, z)
			# half buried: the centre sits 35-50 % of the height below the ground
			var hy: float = rad * rng.randf_range(0.55, 0.85)
			_natural_rock(rng, 2 + rng.randi_range(0, 3), p + Vector3(0.0, -hy * rng.randf_range(0.2, 0.45), 0.0), nrm.lerp(Vector3.UP, 0.5).normalized(), Vector3(rad, hy, rad * rng.randf_range(0.7, 1.05)), Color(1, 1, 1), hsh, sv, sn, sc, s2)
			# scree at the base (downhill side)
			var down: Vector3 = Vector3(nrm.x, 0.0, nrm.z).normalized() if slope > 0.02 else Vector3(1, 0, 0).rotated(Vector3.UP, rng.randf() * TAU)
			for q: int in rng.randi_range(2, 5):
				var off: Vector3 = (down * rng.randf_range(0.6, 1.6) + Vector3(rng.randf_range(-0.7, 0.7), 0.0, rng.randf_range(-0.7, 0.7))) * rad
				var pr: float = rng.randf_range(0.07, 0.16) * (1.0 + rad * 0.3)
				var pp: Vector3 = p + off
				pp.y = verts[vi].y + (off.x * -nrm.x + off.z * -nrm.z) / maxf(nrm.y, 0.3) - pr * 0.3
				_natural_rock(rng, 0, pp, nrm, Vector3(pr, pr * 0.6, pr * 0.85), Color(0.95, 0.95, 0.95), hsh, sv, sn, sc, s2)
	if sv.is_empty():
		return []
	var sa: Array = []
	sa.resize(Mesh.ARRAY_MAX)
	sa[Mesh.ARRAY_VERTEX] = sv
	sa[Mesh.ARRAY_NORMAL] = sn
	sa[Mesh.ARRAY_COLOR] = sc
	sa[Mesh.ARRAY_TEX_UV2] = s2
	return sa


## Faceted stone: buried base ring, jittered shoulder ring, top ring, cap (6 sides = 30 triangles, flat normals).
static func _stone(rng: RandomNumberGenerator, p: Vector3, up: Vector3, rad: float, hsh: Vector2, v: PackedVector3Array, nn: PackedVector3Array, c: PackedColorArray, u2: PackedVector2Array) -> void:
	var sides: int = rng.randi_range(5, 7)
	var hgt: float = rad * rng.randf_range(0.5, 0.95)
	var squash: float = rng.randf_range(0.6, 1.0)
	var rot: float = rng.randf() * TAU
	var tilt: Basis = Basis(Vector3(0, 1, 0).cross(up).normalized(), acos(clampf(up.y, -1.0, 1.0)) * 0.7) if up.y < 0.999 else Basis.IDENTITY
	var rb: Basis = tilt * Basis(Vector3.UP, rot)
	var base: PackedVector3Array = PackedVector3Array()
	var mid: PackedVector3Array = PackedVector3Array()
	var top: PackedVector3Array = PackedVector3Array()
	for s: int in sides:
		var a: float = TAU * (float(s) + rng.randf_range(-0.25, 0.25)) / float(sides)
		var rr: float = rad * rng.randf_range(0.8, 1.1)
		var ca: float = cos(a)
		var sa: float = sin(a)
		base.append(p + rb * Vector3(ca * rr * 0.92, -0.35 * hgt, sa * rr * 0.92 * squash))
		mid.append(p + rb * Vector3(ca * rr, hgt * rng.randf_range(0.2, 0.45), sa * rr * squash))
		var tr: float = rr * rng.randf_range(0.35, 0.6)
		top.append(p + rb * Vector3(ca * tr, hgt * rng.randf_range(0.75, 0.95), sa * tr * squash))
	var cap: Vector3 = p + rb * Vector3(rng.randf_range(-0.15, 0.15) * rad, hgt, rng.randf_range(-0.15, 0.15) * rad)
	var g: float = rng.randf_range(0.8, 1.15)
	var tint: Color = Color(g * rng.randf_range(0.97, 1.04), g, g * rng.randf_range(0.92, 1.0))
	var mossy: bool = rng.randf() < 0.25
	for s: int in sides:
		var s1: int = (s + 1) % sides
		_tri(base[s], base[s1], mid[s1], tint * 0.55, tint * 0.55, tint * 0.9, hsh, v, nn, c, u2)
		_tri(base[s], mid[s1], mid[s], tint * 0.55, tint * 0.9, tint * 0.9, hsh, v, nn, c, u2)
		_tri(mid[s], mid[s1], top[s1], tint * 0.9, tint * 0.9, tint, hsh, v, nn, c, u2)
		_tri(mid[s], top[s1], top[s], tint * 0.9, tint, tint, hsh, v, nn, c, u2)
		var ct: Color = Color(0.62, 0.72, 0.42) * tint if mossy else tint
		_tri(top[s], top[s1], cap, ct, ct, ct, hsh, v, nn, c, u2)


static func _tri(a: Vector3, b: Vector3, d: Vector3, ca: Color, cb: Color, cd: Color, hsh: Vector2, v: PackedVector3Array, nn: PackedVector3Array, c: PackedColorArray, u2: PackedVector2Array) -> void:
	# Godot front faces wind clockwise seen from outside: (a, d, b) for counter-clockwise input.
	var fn: Vector3 = (d - a).cross(b - a).normalized()
	v.append_array([a, d, b])
	nn.append_array([fn, fn, fn])
	c.append_array([ca, cd, cb])
	u2.append_array([hsh, hsh, hsh])


## Aşama 32 photo atlas cell: [uv at the bottom-left, uv at the top-right]. Grid from the atlas metadata
## (cover_atlas.json "grid" [cols, rows], read in prepare(); Aşama 32.3a: was a fixed 4 x 2), inset 0.016 / 0.008 of
## the atlas per column / row count (the 4 x 2 production atlas keeps its exact UVs).
static func _cell_uv(cell: int) -> Array[Vector2]:
	var cols: int = _grid.x
	var rows: int = _grid.y
	var cw: float = 1.0 / float(cols)
	var rh: float = 1.0 / float(rows)
	var iu: float = 0.004 * 4.0 / float(cols)
	var iv: float = 0.004 * 2.0 / float(rows)
	var u0: float = float(cell % cols) * cw
	var v0: float = float(cell / cols) * rh
	return [Vector2(u0 + iu, v0 + rh), Vector2(u0 + cw - iu, v0 + iv)]


## Two crossed vertical cards (grass tussock / wild plant), base fixed in the ground; cell = atlas cell.
static func _cross(rng: RandomNumberGenerator, p: Vector3, w: float, h: float, cell: int, hsh: Vector2, v: PackedVector3Array, nn: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array, u2: PackedVector2Array) -> void:
	var rot: float = rng.randf() * TAU
	var g: float = rng.randf_range(0.8, 1.15)
	var tint: Color = Color(g, g, g * rng.randf_range(0.9, 1.0))
	# photo cells are square (the plant framed with its base at the bottom): square cards
	w = maxf(w, h)
	h = w
	var lean: Vector3 = Vector3(rng.randf_range(-0.08, 0.08), 0.0, rng.randf_range(-0.08, 0.08)) * h
	for q: int in 2:
		var a: float = rot + float(q) * PI * 0.5
		var d: Vector3 = Vector3(cos(a), 0, sin(a)) * w * 0.5
		var b0: Vector3 = p - d + Vector3(0, -0.03, 0)
		var b1: Vector3 = p + d + Vector3(0, -0.03, 0)
		var t0: Vector3 = b0 + Vector3(0, h, 0) + lean
		var t1: Vector3 = b1 + Vector3(0, h, 0) + lean
		var cu: Array[Vector2] = _cell_uv(cell)
		_quad(b0, b1, t1, t0, cu[0], cu[1], tint, 0.5, hsh, Vector3.UP, v, nn, c, uv, u2)


## Flat card on the ground (twigs, top view photo); cell = atlas cell.
static func _flat(rng: RandomNumberGenerator, p: Vector3, up: Vector3, s: float, cell: int, hsh: Vector2, v: PackedVector3Array, nn: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array, u2: PackedVector2Array) -> void:
	var rot: float = rng.randf() * TAU
	var t: Vector3 = Vector3(cos(rot), 0, sin(rot))
	t = (t - up * t.dot(up)).normalized() * s * 0.5
	var b: Vector3 = up.cross(t).normalized() * s * 0.5
	var o: Vector3 = p + up * 0.015
	var g: float = rng.randf_range(0.85, 1.12)
	var cu: Array[Vector2] = _cell_uv(cell)
	_quad(o - t - b, o + t - b, o + t + b, o - t + b, cu[0], cu[1], Color(g, g, g), 1.0, hsh, up, v, nn, c, uv, u2)


## Quad b0-b1-t1-t0 (double-sided material); uv_lo at b0, uv_hi at t1; bottom edge AO (0.55) on vertical cards.
static func _quad(b0: Vector3, b1: Vector3, t1: Vector3, t0: Vector3, uv_lo: Vector2, uv_hi: Vector2, tint: Color, ao_top: float, hsh: Vector2, nrm: Vector3, v: PackedVector3Array, nn: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array, u2: PackedVector2Array) -> void:
	var cb: Color = tint * (0.5 if ao_top < 1.0 else 1.0)
	cb.a = 0.0
	var ct: Color = tint
	ct.a = 1.0 if ao_top < 1.0 else 0.0  # wind bend weight: tops of standing cards only
	var ub0: Vector2 = uv_lo
	var ub1: Vector2 = Vector2(uv_hi.x, uv_lo.y)
	var ut1: Vector2 = uv_hi
	var ut0: Vector2 = Vector2(uv_lo.x, uv_hi.y)
	v.append_array([b0, t1, b1, b0, t0, t1])
	nn.append_array([nrm, nrm, nrm, nrm, nrm, nrm])
	c.append_array([cb, ct, cb, cb, ct, ct])
	uv.append_array([ub0, ut1, ub1, ub0, ut0, ut1])
	var hv: Vector2 = hsh
	u2.append_array([hv, hv, hv, hv, hv, hv])
