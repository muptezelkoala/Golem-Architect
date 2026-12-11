class_name CombatFxView
extends Node3D
## Simple combat effects + ground loot (render only; reads sim events and SimWorld state, never writes them).
##   skill / zone discs and rings, cone wedges (Kafa Darbesi, warrior windup telegraph): a small pool of flat
##   meshes with one shared transparent material per look (fade by instance alpha via per-node material copies
##   is avoided: alpha through the vertex color modulate of a MultiMesh). Ground stacks: one MultiMesh (boxes,
##   material color). Effect timers run on render dt and clear on dt = 0 (pause), like FxTimer.

const POOL: int = 24

class Fx:
	extends RefCounted
	var kind: String = ""
	var x: float = 0.0
	var z: float = 0.0
	var r: float = 1.0
	var facing: float = 0.0
	var angle: float = 360.0
	var t: float = 0.0
	var life: float = 0.4
	var color: Color = Color.WHITE
	var follow_id: int = 0


var _fx: Array[Fx] = []
var _disc: MultiMeshInstance3D
var _wedge: MultiMeshInstance3D
var _wedge_angle: float = 70.0
var _loot: MultiMeshInstance3D
var _loot_glow: Dictionary = {}
var _mat_colors: Dictionary = {}
var _terrain: Terrain


func setup(terrain: Terrain) -> void:
	_terrain = terrain
	for m: Dictionary in Data.json("materials")["items"]:
		_mat_colors[m["id"]] = Color(str(m["color"]))
	_mat_colors[Loot.GOLD_ID] = Color(str(Data.json("loot").get("gold", {}).get("color", "#ffd84a")))
	var fx_mat: StandardMaterial3D = StandardMaterial3D.new()
	fx_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fx_mat.vertex_color_use_as_albedo = true
	fx_mat.vertex_color_is_srgb = true
	fx_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fx_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fx_mat.no_depth_test = false
	fx_mat.render_priority = 1
	_disc = _multi("fx_disc", _fan(360.0, 40), fx_mat, POOL)
	_wedge = _multi("fx_wedge", _fan(_wedge_angle, 14), fx_mat, POOL)
	# Ground loot: generated limb model + rarity glow (loot shader; Aşama 23.6). Rarity per material is a placeholder
	# (data/art/view.json loot) until the loot redesign (Aşama 23.7).
	var lcfg: Dictionary = Data.json("art/view").get("loot", {})
	for mid: String in (lcfg.get("rarity", {}) as Dictionary):
		var glow: Color = Color(str((lcfg["glow"] as Dictionary)[lcfg["rarity"][mid]]))
		glow.a = float(lcfg.get("glowStrength", 3.0))
		_loot_glow[mid] = glow
	var lmat: ShaderMaterial = ShaderMaterial.new()
	lmat.shader = load("res://render/shaders/loot.gdshader")
	ArtDirector.register(lmat, "models")
	var lp: String = ArtAssets.path("loot_limb")
	var lmesh: Mesh
	if ResourceLoader.exists(lp):
		var lr: Node = (load(lp) as PackedScene).instantiate()
		lmesh = (lr.get_child(0) as MeshInstance3D).mesh
		lr.free()
	else:
		var lk: MeshKit = MeshKit.new()
		lk.box(Vector3(0.45, 0.3, 0.45), MeshKit.at(0, 0.15, 0), Color(1, 1, 1))
		lmesh = lk.commit()
	_loot = _multi("loot", lmesh, lmat, 32)
	_loot.multimesh.instance_count = 0
	_loot.multimesh.use_custom_data = true
	_loot.multimesh.instance_count = 32


## Flat fan of unit radius (angle in degrees, centred on +Z), y = 0.
func _fan(angle_deg: float, segs: int) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a0: float = -deg_to_rad(angle_deg) * 0.5
	var da: float = deg_to_rad(angle_deg) / float(segs)
	for i: int in segs:
		var a: float = a0 + da * float(i)
		for v: Vector3 in [Vector3.ZERO, Vector3(sin(a), 0, cos(a)), Vector3(sin(a + da), 0, cos(a + da))]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(1, 1, 1, 1))
			st.add_vertex(v)
	return st.commit()


func _multi(n: String, mesh: Mesh, mat: Material, cap: int) -> MultiMeshInstance3D:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = n
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(400, 40, 400))
	add_child(mmi)
	return mmi


func _add(kind: String, x: float, z: float, r: float, life: float, color: Color, facing: float = 0.0, angle: float = 360.0) -> void:
	if _fx.size() >= POOL:
		_fx.remove_at(0)
	var f: Fx = Fx.new()
	f.kind = kind
	f.x = x
	f.z = z
	f.r = r
	f.life = life
	f.color = color
	f.facing = facing
	f.angle = angle
	_fx.append(f)


## Sim events -> short-lived effects.
func on_events(events: Array[Dictionary]) -> void:
	for ev: Dictionary in events:
		match str(ev["type"]):
			"skill":
				var kind: String = ev["kind"]
				if kind == "groundSlam":
					_add("ring", ev["x"], ev["z"], ev["radius"], 0.45, Color(0.96, 0.9, 0.78, 0.55))
				elif kind == "headbutt":
					_add("wedge", ev["x"], ev["z"], ev["radius"], 0.35, Color(0.98, 0.86, 0.7, 0.55), ev["facing"], ev["angle"])
			"zoneTick":
				_add("ring", ev["x"], ev["z"], ev["radius"], 0.35, Color(0.85, 0.8, 0.7, 0.35) if ev["kind"] == "dustField" else Color(0.75, 0.62, 0.5, 0.4))
			"windup":
				if ev.has("cone"):
					var c: Array = ev["cone"]
					_add("wedge", ev["x"], ev["z"], float(c[0]), float(ev["ticks"]) / float(SimWorld.TICK_RATE), Color(0.95, 0.45, 0.35, 0.35), ev["facing"], float(c[1]))
			"land":
				_add("ring", ev["x"], ev["z"], 0.9, 0.3, Color(0.9, 0.85, 0.75, 0.5))


func _y(x: float, z: float) -> float:
	return (_terrain.height_at(x, z) if _terrain != null else 0.0) + 0.06


func sync(world: SimWorld, dt: float) -> void:
	if dt <= 0.0:
		_fx.clear()
	var nd: int = 0
	var nw: int = 0
	var dm: MultiMesh = _disc.multimesh
	var wm: MultiMesh = _wedge.multimesh
	# Lasting zones (Taş Tozu follows the golem, Deprem stays): a faint disc while they live.
	for zn: SimWorld.Zone in world.zones:
		if nd >= dm.instance_count:
			break
		dm.set_instance_transform(nd, Transform3D(Basis().scaled(Vector3(zn.r, 1, zn.r)), Vector3(zn.x, _y(zn.x, zn.z), zn.z)))
		dm.set_instance_color(nd, Color(0.86, 0.82, 0.72, 0.22) if zn.kind == "dustField" else Color(0.7, 0.58, 0.46, 0.22))
		nd += 1
	var i: int = 0
	while i < _fx.size():
		var f: Fx = _fx[i]
		f.t += dt
		if f.t >= f.life:
			_fx.remove_at(i)
			continue
		var k: float = f.t / f.life
		var col: Color = f.color
		col.a *= 1.0 - k
		if f.kind == "wedge" and nw < wm.instance_count:
			var s: float = f.r
			# One wedge mesh (_wedge_angle): other cone angles by widening x.
			var sx: float = s * tan(deg_to_rad(f.angle) * 0.5) / tan(deg_to_rad(_wedge_angle) * 0.5)
			wm.set_instance_transform(nw, Transform3D(Basis(Vector3.UP, f.facing) * Basis().scaled(Vector3(sx, 1, s)), Vector3(f.x, _y(f.x, f.z), f.z)))
			wm.set_instance_color(nw, col)
			nw += 1
		elif nd < dm.instance_count:
			var s2: float = f.r * (0.6 + 0.4 * k)
			dm.set_instance_transform(nd, Transform3D(Basis().scaled(Vector3(s2, 1, s2)), Vector3(f.x, _y(f.x, f.z) + 0.01, f.z)))
			dm.set_instance_color(nd, col)
			nd += 1
		i += 1
	dm.visible_instance_count = nd
	wm.visible_instance_count = nw
	# Ground loot.
	var lm: MultiMesh = _loot.multimesh
	if world.pickups.size() > lm.instance_count:
		lm.instance_count = nearest_po2(world.pickups.size())
	var n: int = 0
	for p: Loot.Pickup in world.pickups:
		var sc: float = 0.8 + minf(float(p.count), 6.0) * 0.08
		lm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, float(p.id) * 2.39).scaled(Vector3.ONE * sc), Vector3(p.x, p.y, p.z)))
		lm.set_instance_color(n, _mat_colors.get(p.material, Color(1, 1, 1)).lerp(Color(1, 1, 1), 0.45))
		lm.set_instance_custom_data(n, _loot_glow.get(p.material, Color(0.6, 0.65, 0.7, 2.0)))
		n += 1
	lm.visible_instance_count = n
