extends RefCounted
## Isolated A2 kit. Coordinates in metres, +Z along the road and y=0 at deck level.
const DIR := "res://debug/bridge_a2/"
var parts: Dictionary = {}
var batches: Dictionary = {}
var level: int
var serial := 0
var beam_center: float


func _init(lod: int) -> void:
	level = lod
	var scene: Node = (load(DIR+"kit"+str(lod)+".glb") as PackedScene).instantiate()
	read_parts(scene,Transform3D.IDENTITY)
	scene.free()
	assert(parts.size()==9)


func read_parts(node: Node, parent: Transform3D) -> void:
	var xf := parent
	if node is Node3D:
		xf = parent*(node as Node3D).transform
	if node is MeshInstance3D:
		var mesh := (node as MeshInstance3D).mesh
		var surfaces: Array = []
		for s: int in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(s)
			var family := mesh.surface_get_material(s).resource_name
			assert(family=="aged_oak" and arrays[Mesh.ARRAY_TANGENT]!=null)
			surfaces.append([xf*arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_INDEX],family])
		parts[str(node.name)] = surfaces
	for child in node.get_children():
		read_parts(child,xf)


func timber(id: String, a: Vector3, b: Vector3, height: float, width: float, tone: float, wet: bool=false) -> void:
	var axis := a.direction_to(b)
	var side := axis.cross(Vector3.UP).normalized() if absf(axis.y)<.99 else Vector3.BACK
	var frame := Basis(axis,side.cross(axis),side)
	var size := Vector3(a.distance_to(b),height,width)
	var offset := Vector2(fposmod(serial*.38197,1.0),fposmod(serial*.71321,1.0))
	serial += 1
	for surface: Array in parts[id]:
		var family: String = surface[2]+("_wet" if wet else "")
		if not batches.has(family):
			var batch := SurfaceTool.new()
			batch.begin(Mesh.PRIMITIVE_TRIANGLES)
			batches[family] = batch
		var st: SurfaceTool = batches[family]
		var v: PackedVector3Array = surface[0]
		var deck := id.begins_with("deck")
		if deck:
			# Constrain even the far panels to the interval allocated to this board.
			v = v.duplicate()
			for i: int in v.size():
				v[i].z = clampf(v[i].z,-.5,.5)
		var idx: PackedInt32Array = surface[1]
		for t: int in range(0,idx.size(),3):
			var p := v[idx[t]]*size
			var q := v[idx[t+1]]*size
			var r := v[idx[t+2]]*size
			var n := (r-p).cross(q-p).normalized()
			var end := absf(n.x)>.84
			var along := (Vector3.UP if end else Vector3.RIGHT).slide(n).normalized()
			var across := n.cross(along)
			var gain := tone*(.67 if end else 1.0)*(.65 if wet else 1.0)
			for pt: Vector3 in [p,q,r]:
				st.set_normal(frame*n)
				st.set_uv(offset+Vector2(pt.dot(along),pt.dot(across))*.5)
				var tint := .09*sin(3.42*serial)
				st.set_color(Color(gain*(1+tint),gain,gain*(1-tint),1.0))
				var detail := Vector2(0,-2)
				if deck and n.y>.55:
					detail = Vector2(pt.x/beam_center,pt.z/width)
					if level==2:
						detail.y = 3.0+(pt.z/width+.5)*3.0
				st.set_uv2(detail)
				st.add_vertex((a+b)*.5+frame*pt)


func assemble(length: float, width: float) -> ArrayMesh:
	assert(length>3.2 and width>1.0)
	serial = 0
	batches.clear()
	var h := length*.5
	var w := width*.5
	beam_center = w-.15
	var rng := RandomNumberGenerator.new()
	rng.seed = 320501
	var count := maxi(2,roundi(length/(.846 if level==2 else .282)))
	var start := -h
	for i: int in count:
		var stop := h if i==count-1 else -h+(i+1+rng.randf_range(-.076,.076))*length/count
		var gap := 0.0 if level==2 else rng.randf_range(.006,.014)
		var z := (start+stop)*.5
		var excess := rng.randf_range(.067,.127)
		var y := -.052+rng.randf_range(-.003,.002)
		timber("deck"+str(i%4),Vector3(-w-excess,y,z),Vector3(w+excess,y,z),.104,stop-start-gap,rng.randf_range(.38,.98))
		start = stop
	# Rail boxes are inset by RAIL_TRIM minus the simulation's 10 cm end allowance.
	var run := h+.1-Colliders.RAIL_TRIM
	for edge: float in [-h+.14,h-.14]:
		timber("beam",Vector3(-w-.07,-.454,edge),Vector3(w+.07,-.454,edge),.256,.268,.95,true)
		if level<2:
			timber("beam",Vector3(-w+.275,-.219,edge),Vector3(w-.275,-.219,edge),.22,.24,.75,true)
	var spans := maxi(1,roundi(2*run/2.36))
	for x: float in [-w+.15,0.0,w-.15]:
		timber("beam",Vector3(x,-.22,-h),Vector3(x,-.22,h),.24,.23,.86,true)
	for j: int in spans+1:
		var z := lerpf(-run+.09,run-.09,float(j)/spans)
		if level<2 or j==0 or j==spans:
			timber("beam",Vector3(-w-.23,-.41,z),Vector3(w+.23,-.41,z),.19,.29,.83,true)
		for sign_x: float in [-1.0,1.0]:
			var x := sign_x*(w+.12)
			var at := Vector3(x,0,z)
			var top := .98+.025*sin(4.0*j+sign_x)
			timber("post",at-Vector3.UP*.325,at+Vector3.UP*top,.18,.18,.89)
			if level==0:
				for y: float in [.38,.81]:
					timber("key",Vector3(x,y,z),Vector3(x+sign_x*.124,y,z),.046,.053,.42)
			if j<spans:
				var next := lerpf(-run+.09,run-.09,float(j+1)/spans)
				for y: float in [.38,.81]:
					var rail_x := x+sign_x*.031
					timber("rail",Vector3(rail_x,y,z+.044),Vector3(rail_x,y,next-.044),.13 if y>.5 else .099,.12,.95)
			if j==0 or j==spans:
				var foot := Vector3(sign_x*(w-.15),-.46,z)
				timber("post",foot-Vector3.UP*1.18,foot,.25,.25,.82,true)
				var reach := minf(1.14,run*.68)*(1 if j==0 else -1)
				timber("brace",foot-Vector3.UP*.69,foot+Vector3(0,.18,reach),.175,.184,.94,true)
	var mesh := ArrayMesh.new()
	for family: String in batches:
		var st: SurfaceTool = batches[family]
		st.generate_tangents()
		st.index()
		st.commit(mesh)
		mesh.surface_set_name(mesh.get_surface_count()-1,family)
	return mesh


static func materials(prefix: String) -> Dictionary:
	var wood := ShaderMaterial.new()
	wood.shader = load(DIR+"timber.gdshader")
	ArtDirector.register(wood,"pbr")
	wood.set_shader_parameter("art_dust_amount",.015)
	var memory := 0
	for key: String in ["albedo","normal","orm"]:
		var tex: Texture2D = load(DIR+prefix+"_"+key+".png")
		memory += tex.get_image().get_data_size()
		wood.set_shader_parameter(key+"_tex",tex)
		print("A2 map ",prefix,key,tex.get_size()," format ",tex.get_image().get_format())
	var damp: ShaderMaterial = wood.duplicate()
	ArtDirector.register(damp,"pbr")
	damp.set_shader_parameter("art_dust_amount",.01)
	damp.set_shader_parameter("rough_add",-.21)
	print("A2 bytes ",prefix," ",memory)
	return {"aged_oak":wood,"aged_oak_wet":damp}
