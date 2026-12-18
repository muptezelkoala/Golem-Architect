class_name WorldProps
extends Node3D
## Aşama 27 props view (render only, reads WorldGen.props): one MultiMesh per (model, village-state) group, the Legion
## banners in the swaying banner material, and cliff rocks along every cliff edge (render-only silhouette breakers; the
## rock is not walkable anyway). Village-state groups: "ruined" props (Legion banners in the village) show while the
## village is invaded / cleared, "clean" ones once it is repaired.

const ROCK_STEP: float = 4.2

var _groups: Array[Dictionary] = []
var _state: String = ""
var _gen: WorldGen
## Instances drawn (bench / tests).
var count: int = 0
var rocks: int = 0
## Fall foot points (foam / mist VFX sources).
var falls_at: Array[Vector3] = []
## Görev 15 regional worlds (WorldGen.regions): groups are also split by region cell and built only while the cell
## is resident around the focus (stream()); region key -> group keys / built nodes.
var _quality: int = 0
var _by: Dictionary = {}
var _region_keys: Dictionary = {}
var _region_nodes: Dictionary = {}
var _res: RegionResidency
var _materials: Dictionary = {}
## Görev 17 (devam): frame-budgeted streaming (shared WorldView.stream_q; null = build at once, e.g. non-region / tests):
## region key -> version; a load / unload bumps it so queued work of an older version is skipped (no double, no gap).
var stream_q: StreamQueue = null
var _region_ver: Dictionary = {}
var _ver_seq: int = 0


func setup(gen: WorldGen, quality: int) -> void:
	_gen = gen
	_quality = quality
	ArtDirector.ensure_materials()
	var by: Dictionary = {}
	if gen.props != null:
		for i: int in gen.props.instances.size():
			var it: Layout.Inst = gen.props.instances[i]
			var key: String = it.model + "|" + gen.props.states[i] + "|" + _cell(it) + _reg(it)
			if not by.has(key):
				by[key] = [] as Array[Layout.Inst]
			(by[key] as Array[Layout.Inst]).append(it)
	var rock_list: Array[Layout.Inst] = cliff_rocks(gen.terrain)
	rocks = rock_list.size()
	for it: Layout.Inst in rock_list:
		var key2: String = it.model + "|always|" + _cell(it) + _reg(it)
		if not by.has(key2):
			by[key2] = [] as Array[Layout.Inst]
		(by[key2] as Array[Layout.Inst]).append(it)
	_by = by
	if gen.regions != null:
		for key: String in by:
			var rk: int = int(key.get_slice("|", 3))
			if not _region_keys.has(rk):
				_region_keys[rk] = []
			(_region_keys[rk] as Array).append(key)
	else:
		for key: String in by:
			_build_group(key)
	set_village_state("invaded")
	_build_falls(gen.terrain)


## Görev 15: build / free the groups of the region cells around (x, z) (regional worlds only). Görev 17 (devam):
## transform buffers are prepared on the WorkerThreadPool and one MultiMesh is built per queue item when stream_q is
## set (the owner pumps it); region exit frees through the queue too.
func stream(x: float, z: float) -> void:
	if _gen == null or _gen.regions == null:
		return
	if _res == null:
		_res = RegionResidency.new(_gen.space)
	var d: Dictionary = _res.update(x, z)
	for k: int in d["unload"]:
		_ver_seq += 1
		_region_ver[k] = _ver_seq
		var gone: Array = _region_nodes.get(k, [])
		_region_nodes.erase(k)
		_drop_groups(gone)
		if stream_q != null:
			for i: int in range(0, maxi(gone.size(), 1), 12):  # Görev 17 artığı: 12 nodes per item
				stream_q.push(_free_nodes.bind(gone.slice(i, i + 12)))
		else:
			_free_nodes(gone)
	for k: int in d["load"]:
		_ver_seq += 1
		var v: int = _ver_seq
		_region_ver[k] = v
		var made: Array = []
		_region_nodes[k] = made
		var keys: Array = _region_keys.get(k, [])
		if keys.is_empty():
			continue
		if stream_q == null:
			for key: String in keys:
				var n: Node = _apply_group(_prep_group(key, _by[key]))
				if n != null:
					made.append(n)
		else:
			var jobs: Array = []
			for key: String in keys:
				jobs.append([key, _by[key]])
			stream_q.run_async(_prep_cell.bind(jobs), _cell_ready.bind(k, v, made))


## CPU half on the WorkerThreadPool (no scene tree): packed 3x4 transform rows per instance (use_colors = false).
static func _prep_cell(jobs: Array) -> Array:
	var out: Array = []
	for job: Array in jobs:
		out.append(_prep_group(job[0], job[1]))
	return out


static func _prep_group(key: String, arr: Array) -> Dictionary:
	var n: int = arr.size()
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(n * 12)
	for i: int in n:
		var t: Transform3D = WorldView.inst_transform(arr[i])
		var j: int = i * 12
		buf[j] = t.basis.x.x
		buf[j + 1] = t.basis.y.x
		buf[j + 2] = t.basis.z.x
		buf[j + 3] = t.origin.x
		buf[j + 4] = t.basis.x.y
		buf[j + 5] = t.basis.y.y
		buf[j + 6] = t.basis.z.y
		buf[j + 7] = t.origin.y
		buf[j + 8] = t.basis.x.z
		buf[j + 9] = t.basis.y.z
		buf[j + 10] = t.basis.z.z
		buf[j + 11] = t.origin.z
	return {"key": key, "buf": buf, "n": n}


func _cell_ready(preps: Array, k: int, v: int, sink: Array) -> void:
	if int(_region_ver.get(k, -1)) != v:
		return
	for p: Dictionary in preps:
		stream_q.push(_apply_step.bind(p, k, v, sink))


func _apply_step(p: Dictionary, k: int, v: int, sink: Array) -> void:
	if int(_region_ver.get(k, -1)) != v:
		return
	var n: Node = _apply_group(p)
	if n != null:
		sink.append(n)


func _drop_groups(gone: Array) -> void:
	if gone.is_empty():
		return
	_groups = _groups.filter(func(g: Dictionary) -> bool: return not gone.has(g["node"]))


func _free_nodes(gone: Array) -> void:
	for n: Variant in gone:
		if is_instance_valid(n):
			(n as Node).queue_free()


func _reg(it: Layout.Inst) -> String:
	return "|%d" % _gen.space.region_key_at(it.x, it.z) if _gen.regions != null else ""


## Visibility of a village-state group under the current state ("ruined" during invaded / cleared, "clean" repaired).
func _vis(state: String) -> bool:
	if state == "always":
		return true
	if state == "ruined":
		return _state == "invaded" or _state == "cleared"
	return _state == "repaired"


func _apply_group(p: Dictionary) -> Node:
	var key: String = p["key"]
	var quality: int = _quality
	var materials: Dictionary = _materials
	var model: String = key.get_slice("|", 0)
	var state: String = key.get_slice("|", 1)
	var mesh: Mesh = _mesh(model)
	if mesh == null:
		return null
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = false
	mm.mesh = mesh
	mm.instance_count = int(p["n"])
	mm.buffer = p["buf"]
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = "props_" + model + "_" + state + "_" + key.get_slice("|", 2)
	mmi.multimesh = mm
	if not materials.has(model):
		materials[model] = ArtAssets.override(model)
	mmi.material_override = materials[model]
	var big: bool = model == "tower_corrupt"
	var extent: float = mesh.get_aabb().size.length()
	var small: bool = extent < 1.5
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ArtDirector.shadows_on(quality) and not big and not small else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not big:
		mmi.visibility_range_end = 56.0 if small else 70.0
		mmi.lod_bias = 0.8 if small else 1.0
		mmi.visibility_range_end_margin = 6.0
	mmi.visible = _vis(state)
	add_child(mmi)
	_groups.append({"state": state, "node": mmi})
	count += int(p["n"])
	return mmi


func _build_group(key: String) -> Node:
	return _apply_group(_prep_group(key, _by[key]))


## Aşama 28: props are split into CELL m squares (one MultiMesh per model / state / cell) so the view frustum, the
## shadow cascade (sun shadow max distance) and visibility_range_end cull them per cell. One map-wide MultiMesh per
## model had a map-sized AABB: every instance went into the shadow map each frame and the 70 m range never applied.
const CELL: float = 40.0


static func _cell(it: Layout.Inst) -> String:
	return "%d_%d" % [floori(it.x / CELL), floori(it.z / CELL)]


## Show / hide the village-state groups ("ruined" props while invaded or cleared, "clean" ones when repaired).
func set_village_state(state: String) -> void:
	if state == _state:
		return
	_state = state
	for g: Dictionary in _groups:
		(g["node"] as Node3D).visible = _vis(g["state"])


static func _mesh(model: String) -> Mesh:
	var p: String = ArtAssets.path(model)
	if not ResourceLoader.exists(p):
		return null
	return ArtAssets.model_mesh(model)


static func _h(i: int, s: int) -> float:
	return PropsPlace._hash(i, s)


## Rocks along both sides of every cliff spine at the foot of the face (embedded), every ROCK_STEP u, hashed yaw /
## scale / model; skipped in the river canyon and in water.
static func cliff_rocks(t: Terrain) -> Array[Layout.Inst]:
	var out: Array[Layout.Inst] = []
	var n: int = 0
	for ci: int in t.cliffs.size():
		var c: Dictionary = t.cliffs[ci]
		var pts: PackedFloat64Array = c["pts"]
		var off: float = float(c["hw"]) + float(c["edge"]) * 0.55
		var i: int = 0
		while i + 3 < pts.size():
			var ax: float = pts[i]
			var az: float = pts[i + 1]
			var dx: float = pts[i + 2] - ax
			var dz: float = pts[i + 3] - az
			var l: float = sqrt(dx * dx + dz * dz)
			var steps: int = maxi(1, int(l / ROCK_STEP))
			for k: int in steps + 1:
				for side: float in [-1.0, 1.0]:
					n += 1
					var f: float = (float(k) + (_h(n, 3) - 0.5) * 0.6) / float(steps)
					var o: float = off + (_h(n, 4) - 0.5) * 2.0
					var x: float = ax + dx * f - dz / l * o * side
					var z: float = az + dz * f + dx / l * o * side
					# Only where the face really is (cliff factor mid-range) and dry.
					var cf: float = t.cliff_f(x, z)
					if cf < 0.12 or cf > 0.92 or t.near_water(x, z, 1.0):
						continue
					var it: Layout.Inst = Layout.Inst.new()
					it.model = "cliff_rock" if _h(n, 5) < 0.55 else "cliff_rock_b"
					it.x = x
					it.z = z
					it.y = t.height_at(x, z) - 0.9
					it.rot_y = _h(n, 6) * TAU
					it.scale = 0.9 + 0.7 * _h(n, 7) * (float(c["h"]) / 5.0)
					out.append(it)
			i += 2
	# Spine ends: a rock cap at both ends of each ridge.
	return out


## Waterfall sheets (Aşama 27): a vertical quad across the river at every fall, lip at the upstream water level, foot
## at the downstream one, slightly bowed outward; foam / mist come from VFX sources (SceneLights, kind "falls").
func _build_falls(t: Terrain) -> void:
	for f: PackedFloat64Array in t.falls:
		var river: Terrain.Polyline = t.rivers[int(f[0])]
		var s0: float = f[1]
		var i: int = 0
		while i < river.s.size() - 2 and river.s[i + 1] < s0:
			i += 1
		var dir: Vector2 = Vector2(river.xs[i + 1] - river.xs[i], river.zs[i + 1] - river.zs[i]).normalized()
		var top: float = t.river_level(river, s0 - 1.2)
		var bot: float = t.river_level(river, s0 + 1.2)
		var c: Vector3 = Vector3(f[3], 0.0, f[4])
		var across: Vector3 = Vector3(-dir.y, 0.0, dir.x)
		var w: float = river.half_w + 0.6
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var cols: int = 8
		var rows: int = 6
		for r: int in rows + 1:
			for k: int in cols + 1:
				var u: float = float(k) / float(cols)
				var v: float = float(r) / float(rows)
				# Lip slightly upstream, foot downstream, bowed: water arcs out over the edge.
				var along: float = -0.9 + 1.8 * v + sin(v * PI) * 0.35
				var p: Vector3 = c + across * (u * 2.0 - 1.0) * w + Vector3(dir.x, 0.0, dir.y) * along
				p.y = lerpf(top + 0.05, bot + 0.02, v * v * 0.6 + v * 0.4)
				st.set_uv(Vector2(u, v))
				st.set_normal(Vector3(dir.x, 0.4, dir.y).normalized())
				st.add_vertex(p)
		for r: int in rows:
			for k: int in cols:
				var a: int = r * (cols + 1) + k
				st.add_index(a)
				st.add_index(a + 1)
				st.add_index(a + cols + 1)
				st.add_index(a + 1)
				st.add_index(a + cols + 2)
				st.add_index(a + cols + 1)
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.name = "waterfall"
		mi.mesh = st.commit()
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = preload("res://render/shaders/waterfall.gdshader")
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		falls_at.append(Vector3(c.x, bot, c.z) + Vector3(dir.x, 0.0, dir.y) * 1.1)
