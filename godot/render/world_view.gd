class_name WorldView
extends Node3D
## Renders the static world from WorldGen (read only): streamed terrain chunks (built on a worker thread,
## uploaded with a per-frame budget), water, bridge, decor/village/nodes as MultiMesh blocks per kind
## (visibility range + frustum culling), environment (light, fog). Quality: Düşük / Orta / Yüksek.

const CHUNK: float = 16.0
const CHUNK_RES: int = 16
const BLOCK: float = 32.0
## TS render/Terrain.ts uDirt / uMud, render/Water.ts uShallow/uDeep mix.
const PATH_COLOR: Color = Color("#cdb88f")
const WET_COLOR: Color = Color("#a39a78")
const WATER_COLOR: Color = Color("#5fa9b0", 0.88)
## three.js (r155+) light intensity I gives albedo * I / PI; Godot energy 1 gives full albedo.
const THREE_TO_GODOT: float = 1.0 / PI
const UPLOADS_PER_FRAME: int = 2

## 0 low, 1 medium, 2 high
var quality: int = 1
var load_radius: int = 2
var decor_range: float = 80.0

var _gen: WorldGen
var _ground: Dictionary = {}
var _material: StandardMaterial3D
var _ground_mat: StandardMaterial3D
var _chunks: Dictionary = {}
var _pending: Array[Vector2i] = []
var _ready_q: Array[Array] = []
var _mutex: Mutex = Mutex.new()
var _sem: Semaphore = Semaphore.new()
var _thread: Thread
var _quit: bool = false
var _worker_terrain: Terrain
var _jobs: Array[Vector2i] = []
var stats_draw_blocks: int = 0
## node index -> [MultiMesh, instance, Transform3D] (depleted nodes shrink away; sim events drive it).
var _node_inst: Dictionary = {}


func setup(gen: WorldGen, theme: Dictionary, p_quality: int) -> void:
	_gen = gen
	quality = p_quality
	_ground = theme["ground"]
	load_radius = 1 if quality == 0 else 2
	decor_range = [60.0, 80.0, 100.0][quality]
	_material = MeshKit.material()
	_ground_mat = StandardMaterial3D.new()
	_ground_mat.vertex_color_use_as_albedo = true
	_ground_mat.vertex_color_is_srgb = true
	_ground_mat.roughness = 1.0
	_ground_mat.metallic_specular = 0.1
	_ground_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_worker_terrain = Terrain.new(gen.terrain.def)
	_build_environment(theme)
	_build_water()
	_build_bridges()
	_build_decor(gen.layout.instances, "decor")
	var ruined: Array[Layout.Inst] = gen.village_looks["ruined"]
	_build_decor(ruined, "village")
	_build_nodes()
	_build_npcs()
	_thread = Thread.new()
	_thread.start(_worker)


func _exit_tree() -> void:
	if _thread != null:
		_mutex.lock()
		_quit = true
		_mutex.unlock()
		_sem.post()
		_thread.wait_to_finish()


## Keep the chunks around (x, z) built; call every frame.
func update_focus(x: float, z: float, build_now: bool = false) -> void:
	var cx: int = floori(x / CHUNK)
	var cz: int = floori(z / CHUNK)
	var want: Dictionary = {}
	for dz: int in range(-load_radius, load_radius + 1):
		for dx: int in range(-load_radius, load_radius + 1):
			var k: Vector2i = Vector2i(cx + dx, cz + dz)
			if absf(float(k.x) * CHUNK) > _gen.half_size + 24.0 or absf(float(k.y) * CHUNK) > _gen.half_size + 24.0:
				continue
			want[k] = true
			if not _chunks.has(k):
				_chunks[k] = null
				if build_now:
					_chunks[k] = _make_chunk_node(k, _chunk_arrays(k, _gen.terrain))
				else:
					_mutex.lock()
					_jobs.append(k)
					_mutex.unlock()
					_sem.post()
	# Drop far chunks (one ring of slack).
	for k: Vector2i in _chunks.keys():
		if absi(k.x - cx) > load_radius + 1 or absi(k.y - cz) > load_radius + 1:
			var n: Node3D = _chunks[k]
			if n != null:
				n.queue_free()
			_chunks.erase(k)
	# Upload finished chunks (budget).
	_mutex.lock()
	var take: Array[Array] = []
	while not _ready_q.is_empty() and take.size() < UPLOADS_PER_FRAME:
		take.append(_ready_q.pop_front())
	_mutex.unlock()
	for item: Array in take:
		var k: Vector2i = item[0]
		if _chunks.has(k) and _chunks[k] == null:
			_chunks[k] = _make_chunk_node(k, item[1])


func _worker() -> void:
	while true:
		_sem.wait()
		_mutex.lock()
		if _quit:
			_mutex.unlock()
			return
		var k: Vector2i = Vector2i.ZERO
		var has: bool = not _jobs.is_empty()
		if has:
			k = _jobs.pop_front()
		_mutex.unlock()
		if not has:
			continue
		var arrays: Array = _chunk_arrays(k, _worker_terrain)
		_mutex.lock()
		_ready_q.append([k, arrays])
		_mutex.unlock()


## Terrain chunk mesh arrays (pure, thread-safe with its own Terrain instance).
func _chunk_arrays(k: Vector2i, terrain: Terrain) -> Array:
	var n: int = CHUNK_RES + 1
	var step: float = CHUNK / float(CHUNK_RES)
	var verts: PackedVector3Array = PackedVector3Array()
	var cols: PackedColorArray = PackedColorArray()
	var norms: PackedVector3Array = PackedVector3Array()
	verts.resize(n * n)
	cols.resize(n * n)
	norms.resize(n * n)
	var base: Color = Color(str(_ground["base"]))
	var alt: Color = Color(str(_ground["alt"]))
	# TS groundTexture: base -> alt (large noise) -> dark (fine noise, 0.6); "detail" is the light grass-blade tone.
	var dark: Color = Color(str(_ground["dark"]))
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(n * n)
	for j: int in n:
		for i: int in n:
			var x: float = float(k.x) * CHUNK + float(i) * step
			var z: float = float(k.y) * CHUNK + float(j) * step
			terrain.sample(x, z)
			var h: float = terrain.out_h - terrain.deck_dip(x, z)
			var nv: float = ValueNoise.noise2(x * 0.08, z * 0.08, 91)
			var c: Color = base.lerp(alt, ValueNoise.smoothstep_js(0.35, 0.75, nv))
			c = c.lerp(dark, 0.6 * ValueNoise.smoothstep_js(0.55, 0.9, ValueNoise.noise2(x * 0.31, z * 0.31, 17)))
			c = c.lerp(WET_COLOR, terrain.out_wet * 0.8)
			c = c.lerp(PATH_COLOR, terrain.out_path)
			verts[j * n + i] = Vector3(x, h, z)
			cols[j * n + i] = c
			heights[j * n + i] = h
	for j: int in n:
		for i: int in n:
			var hl: float = heights[j * n + maxi(i - 1, 0)]
			var hr: float = heights[j * n + mini(i + 1, n - 1)]
			var hd: float = heights[maxi(j - 1, 0) * n + i]
			var hu: float = heights[mini(j + 1, n - 1) * n + i]
			norms[j * n + i] = Vector3(hl - hr, 2.0 * step, hd - hu).normalized()
	var idx: PackedInt32Array = PackedInt32Array()
	for j: int in CHUNK_RES:
		for i: int in CHUNK_RES:
			var a: int = j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	return arrays


func _make_chunk_node(_k: Vector2i, arrays: Array) -> Node3D:
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _ground_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _build_environment(theme: Dictionary) -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(str(theme["background"]))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var hemi: Dictionary = theme["hemi"]
	# Hemisphere light approximated by ambient: mostly sky (the visible ground faces up).
	env.ambient_light_color = Color(str(hemi["sky"])).lerp(Color(str(hemi["ground"])), 0.15)
	env.ambient_light_energy = float(hemi["intensity"]) * THREE_TO_GODOT
	# TS: ACESFilmic, exposure from the theme (three scales by 1/0.6, Godot by 1.8; white high = no normalisation).
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 16.0
	env.tonemap_exposure = float(theme.get("exposure", 1.0)) * (1.0 / 0.6) / 1.8
	var fog: Dictionary = theme["fog"]
	env.fog_enabled = quality > 0
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(str(fog["color"]))
	env.fog_depth_begin = IsoCamera.DISTANCE + float(fog["near"])
	env.fog_depth_end = IsoCamera.DISTANCE + float(fog["far"])
	env.fog_depth_curve = 1.0
	env.fog_density = 1.0
	env.fog_sky_affect = 0.0
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun_def: Dictionary = theme["sun"]
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color(str(sun_def["color"]))
	sun.light_energy = float(sun_def["intensity"]) * THREE_TO_GODOT
	var d: Array = sun_def["dir"]
	sun.look_at_from_position(Vector3(float(d[0]), float(d[1]), float(d[2])), Vector3.ZERO, Vector3.UP)
	sun.shadow_enabled = false
	add_child(sun)


func _build_water() -> void:
	var t: Terrain = _gen.terrain
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for river: Terrain.Polyline in t.rivers:
		for i: int in river.xs.size() - 1:
			var a: Vector3 = _river_pt(t, river, i, -1.0)
			var b: Vector3 = _river_pt(t, river, i, 1.0)
			var c: Vector3 = _river_pt(t, river, i + 1, -1.0)
			var d: Vector3 = _river_pt(t, river, i + 1, 1.0)
			for v: Vector3 in [a, c, b, b, c, d]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	for p: Dictionary in t.def["ponds"]:
		var cx: float = p["x"]
		var cz: float = p["z"]
		var lvl: float = Terrain.pond_level(p) + 0.02
		var segs: int = 28
		for s: int in segs:
			var a0: float = float(s) / float(segs) * TAU
			var a1: float = float(s + 1) / float(segs) * TAU
			var r0: float = Terrain.pond_radius(p, a0) * 1.04
			var r1: float = Terrain.pond_radius(p, a1) * 1.04
			for v: Vector3 in [Vector3(cx, lvl, cz), Vector3(cx + cos(a1) * r1, lvl, cz + sin(a1) * r1), Vector3(cx + cos(a0) * r0, lvl, cz + sin(a0) * r0)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = WATER_COLOR
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.3
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _river_pt(t: Terrain, river: Terrain.Polyline, i: int, side: float) -> Vector3:
	var i0: int = maxi(i - 1, 0)
	var i1: int = mini(i + 1, river.xs.size() - 1)
	var dx: float = river.xs[i1] - river.xs[i0]
	var dz: float = river.zs[i1] - river.zs[i0]
	var l: float = maxf(0.0001, sqrt(dx * dx + dz * dz))
	var w: float = river.half_w * 1.08 * side
	var y: float = t.river_level(river, river.s[i]) - 0.04
	return Vector3(river.xs[i] - dz / l * w, y, river.zs[i] + dx / l * w)


func _build_bridges() -> void:
	var k: MeshKit = MeshKit.new()
	for b: Terrain.Bridge in _gen.terrain.bridges:
		var yaw: float = atan2(b.dx, b.dz)
		var basis: Basis = Basis(Vector3.UP, yaw)
		var o: Vector3 = Vector3(b.x, b.deck_y, b.z)
		var planks: int = int(b.half_len * 2.0 / 0.5)
		for i: int in planks:
			var along: float = -b.half_len + 0.25 + float(i) * 0.5
			k.box(Vector3(b.half_wid * 2.0, 0.08, 0.44), Transform3D(basis, o + basis * Vector3(0, -0.04, along)), DecorMeshes.WOOD.lightened(0.05 if i % 2 == 0 else 0.0))
		for side: float in [-1.0, 1.0]:
			k.box(Vector3(0.1, 0.1, b.half_len * 2.0), Transform3D(basis, o + basis * Vector3(side * (b.half_wid + 0.12), 0.55, 0)), DecorMeshes.WOOD)
			var posts: int = 5
			for p: int in posts:
				var along2: float = -b.half_len + float(p) * (b.half_len * 2.0 / float(posts - 1))
				k.box(Vector3(0.12, 0.65, 0.12), Transform3D(basis, o + basis * Vector3(side * (b.half_wid + 0.12), 0.25, along2)), DecorMeshes.WOOD.darkened(0.1))
	if k.is_empty():
		return
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = k.commit()
	mi.material_override = _material
	add_child(mi)


## Instances -> one MultiMeshInstance3D per (block, kind).
func _build_decor(list: Array[Layout.Inst], tag: String) -> void:
	var groups: Dictionary = {}
	for it: Layout.Inst in list:
		var key: String = "%d,%d,%s" % [floori(it.x / BLOCK), floori(it.z / BLOCK), DecorMeshes.kind_of(it.model)]
		if not groups.has(key):
			groups[key] = [] as Array[Layout.Inst]
		var arr: Array[Layout.Inst] = groups[key]
		arr.append(it)
	for key: String in groups:
		var arr: Array[Layout.Inst] = groups[key]
		var kind: String = key.get_slice(",", 2)
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = DecorMeshes.mesh(kind)
		mm.instance_count = arr.size()
		for i: int in arr.size():
			var it: Layout.Inst = arr[i]
			mm.set_instance_transform(i, inst_transform(it))
			mm.set_instance_color(i, inst_color(it))
		var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.name = "%s_%s" % [tag, key.replace(",", "_")]
		mmi.multimesh = mm
		mmi.material_override = _material
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = decor_range
		mmi.visibility_range_end_margin = 6.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		add_child(mmi)
		stats_draw_blocks += 1


static func inst_transform(it: Layout.Inst) -> Transform3D:
	var b: Basis = Basis(Vector3.UP, it.rot_y) * Basis(Vector3.RIGHT, it.tilt_x) * Basis(Vector3.BACK, it.tilt_z)
	b = b.scaled(Vector3(it.scale, it.scale, it.scale))
	return Transform3D(b, Vector3(it.x, it.y, it.z))


static func inst_color(it: Layout.Inst) -> Color:
	var t: Color = DecorMeshes.tint_of(it.model)
	var br: float = it.bright
	return Color(t.r * br * (1.0 + it.warm * 0.5), t.g * br, t.b * br * (1.0 - it.warm * 0.6), 1.0)


func _build_nodes() -> void:
	var types: Dictionary = Data.json("nodes")["types"]
	var list: Array[Layout.Inst] = []
	for n: Dictionary in _gen.nodes:
		var td: Dictionary = types[n["type"]]
		var it: Layout.Inst = Layout.Inst.new()
		it.model = str(td["model"])
		it.x = n["x"]
		it.z = n["z"]
		it.y = _gen.terrain.height_at(it.x, it.z)
		it.rot_y = n["rot"]
		it.scale = td["scale"]
		it.bright = 1.0
		list.append(it)
	# Nodes: own MultiMeshes per kind with the node tint (rock / iron share a kind, tint differs per instance).
	var groups: Dictionary = {}
	for i: int in list.size():
		var kind: String = DecorMeshes.kind_of(list[i].model)
		if not groups.has(kind):
			groups[kind] = [] as Array[int]
		var arr: Array[int] = groups[kind]
		arr.append(i)
	for kind: String in groups:
		var ids: Array[int] = groups[kind]
		var mm: MultiMesh = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = DecorMeshes.mesh(kind)
		mm.instance_count = ids.size()
		for j: int in ids.size():
			var it: Layout.Inst = list[ids[j]]
			mm.set_instance_transform(j, inst_transform(it))
			_node_inst[ids[j]] = [mm, j, inst_transform(it)]
			mm.set_instance_color(j, Color(str(types[_gen.nodes[ids[j]]["type"]]["tint"])))
		var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
		mmi.name = "nodes_" + kind
		mmi.multimesh = mm
		mmi.material_override = _material
		mmi.visibility_range_end = decor_range
		add_child(mmi)


## Sim events: a gathered node is depleted (drawn small and sunk), a regrown one is back.
func on_events(events: Array[Dictionary]) -> void:
	for ev: Dictionary in events:
		var t: String = ev["type"]
		if (t == "gather" and ev["what"] == "done") or t == "nodeRegrow":
			set_node_ready(int(ev["node"]), t == "nodeRegrow")


func set_node_ready(i: int, ready: bool) -> void:
	if not _node_inst.has(i):
		return
	var rec: Array = _node_inst[i]
	var mm: MultiMesh = rec[0]
	var xf: Transform3D = rec[2]
	if not ready:
		xf = Transform3D(xf.basis.scaled(Vector3(0.35, 0.2, 0.35)), xf.origin)
	mm.set_instance_transform(int(rec[1]), xf)


func _build_npcs() -> void:
	var k: MeshKit = MeshKit.new()
	k.cyl(0.28, 0.22, 0.9, 7, MeshKit.at(0, 0, 0), Color("#e8d6b8"))
	k.ball(0.2, MeshKit.at(0, 1.1, 0), Color("#f2dcc6"))
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = k.commit()
	mm.instance_count = _gen.npcs.size()
	for i: int in _gen.npcs.size():
		var n: Dictionary = _gen.npcs[i]
		var x: float = n["x"]
		var z: float = n["z"]
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(x, _gen.terrain.height_at(x, z), z)))
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = "npcs"
	mmi.multimesh = mm
	mmi.material_override = _material
	add_child(mmi)


func chunk_count() -> int:
	return _chunks.size()
