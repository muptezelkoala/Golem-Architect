extends Node3D
const Kit = preload("kit.gd")
const BANK := "res://debug/bank_a1/"
var camera := IsoCamera.new()
var clock := DayNight.new()
var gen := WorldGen.new()
var folder: String
var center: Vector3
var orient: Basis
var models: Array[MeshInstance3D] = []
var failed := false

# Keep production terrain, water, clutter and original bridge. Skip settlements and actors.
class Reach extends WorldView:
	func _build_art() -> void:
		_art_root = Node3D.new()
		add_child(_art_root)
		_build_bridges()


func _ready() -> void:
	folder = OS.get_cmdline_user_args()[0]
	var art := ArtDirector.new()
	add_child(art)
	art.setup(1)
	add_child(camera)
	add_child(clock)
	DayNight.hour = 12.0
	DayNight.time_scale = 0
	clock.setup(art,null,null,camera,null)
	clock.set_process(false)
	gen.build(Data.json)
	var reach := Reach.new()
	add_child(reach)
	reach.setup(gen,Data.json("themes")[gen.world_def["theme"]],1)
	var b := gen.terrain.bridges[0]
	center = Vector3(b.x,b.deck_y,b.z)
	orient = Basis(Vector3.UP,atan2(b.dx,b.dz))
	reach.load_radius = 2
	reach.update_focus(b.x,b.z,true)
	var old: MeshInstance3D = reach._art_root.get_child(0)
	old.reparent(self)
	old.hide()
	models.append(old)
	check_road(b)
	add_rocks(reach)
	reach.hide()
	var full := Kit.materials("oak")
	var half_set := Kit.materials("half")
	for i: int in [0,1,2,0]:
		var kit := Kit.new(i)
		var mesh := kit.assemble(2*b.half_len,2*b.half_wid)
		failed = failed or absf(mesh.get_aabb().size.z-2*b.half_len)>.001
		var mats := half_set if models.size()==4 else full
		for s: int in mesh.get_surface_count():
			mesh.surface_set_material(s,mats[mesh.surface_get_name(s)])
		var model := MeshInstance3D.new()
		model.mesh = mesh
		model.transform = Transform3D(orient,center)
		add_child(model)
		model.hide()
		models.append(model)
		if models.size()<5:
			for test: Vector2 in [Vector2(10,3.7),Vector2(5.45,2.6),Vector2(14.8,4.3)]:
				var probe := kit.assemble(test.x,test.y)
				validate(probe,str(test)+" L"+str(i),test.y)
				failed = failed or absf(probe.get_aabb().size.z-test.x)>.001
	for i: int in models.size():
		validate(models[i].mesh,str(i),0 if i==0 else b.half_wid*2)
	var plane := MeshInstance3D.new()
	var pad := PlaneMesh.new()
	pad.size = Vector2(85,85)
	plane.mesh = pad
	plane.position = center-Vector3.UP*1.65
	var matte := StandardMaterial3D.new()
	matte.albedo_color = Color("#343536")
	plane.material_override = matte
	add_child(plane)
	set_hour(12)
	pose(.59)
	await capture("compare",[0,1])
	await capture("lod",[1,2,3])
	pose(1.0)
	await capture("game",[0,1])
	await capture("quality",[4,1])
	await capture("game_lod",[1,2,3])
	await performance()
	for dim: Vector2 in [Vector2(5.45,2.6),Vector2(14.8,4.3)]:
		var variant := MeshInstance3D.new()
		var assembly := Kit.new(0)
		var result := assembly.assemble(dim.x,dim.y)
		for s: int in result.get_surface_count():
			result.surface_set_material(s,full[result.surface_get_name(s)])
		variant.mesh = result
		variant.transform = Transform3D(orient,center)
		add_child(variant)
		models.append(variant)
		pose(.46 if dim.x<6 else .99)
		await capture("short" if dim.x<6 else "long",[models.size()-1])
		models.pop_back()
		variant.free()
	pose(.225)
	await capture("grain",[4,1])
	camera.global_position = center+orient*Vector3(13,2,1.2)
	camera.look_at(center,Vector3.UP)
	await capture("side",[1])
	plane.hide()
	camera.global_position = center+orient*Vector3(9,-3.3,-6)
	camera.look_at(center-Vector3.UP*.25,Vector3.UP)
	await capture("under",[1])
	camera.global_position = center+orient*Vector3(7.1,1.9,-4.8)
	camera.look_at(center+orient*Vector3(1,.14,-2),Vector3.UP)
	await capture("joint",[1])
	reach.show()
	for label: String in ["day","dusk","night"]:
		set_hour({"day":12.0,"dusk":18.5,"night":23.0}[label])
		pose(.69)
		await capture(label,[0,1])
		pose(1.0)
		await capture(label+"_game",[1])
	set_hour(12)
	for side: int in [-1,1]:
		camera.global_position = center+orient*Vector3(2.1,3.3,side*9)
		camera.look_at(center+orient*Vector3(0,0,side*2),Vector3.UP)
		await capture("entry"+str(side),[1])
	camera.global_position = center+orient*Vector3(10,6,-7)
	camera.look_at(center,Vector3.UP)
	await capture("bank",[1])
	var golem := GolemView.new()
	add_child(golem)
	golem.transform = Transform3D(orient.rotated(Vector3.UP,PI),center)
	golem.pose(0,-1)
	pose(1.0)
	await capture("scale",[1])
	print("A2 finished failed=",failed)
	get_tree().quit(1 if failed else 0)


func pose(distance: float) -> void:
	camera.debug_zoom = distance
	camera.follow(center)


func set_hour(hour: float) -> void:
	DayNight.hour = hour
	clock.apply_now(true)


func check_road(b: Terrain.Bridge) -> void:
	var t := gen.terrain
	var radius := float(Data.json("port/sim")["playerRadius"])
	print("A2 crossing ",t.bridges.size()," center ",center," direction ",b.dx," ",b.dz," L/W ",2*b.half_len," ",2*b.half_wid," above water ",b.deck_y-t.water_surface_at(b.x,b.z)," radius ",radius)
	print("A2 rails ",Colliders.bridge_rail_boxes(t.bridges))
	for sign_z: int in [-1,1]:
		var blocked := 0
		var lateral := 0
		var max_delta := 0.0
		for i: int in 121:
			var along := sign_z*(i/60.0-1)*(b.half_len+1.6)
			var p := center+orient*Vector3(0,0,along)
			if gen.grid.hits(p.x,p.z,radius) or t.is_water(p.x,p.z):
				blocked += 1
			if absf(along)<=b.half_len:
				for side: int in [-1,1]:
					var test := p+orient*Vector3(side*(b.half_wid-radius-.01),0,0)
					if gen.grid.hits(test.x,test.z,radius) or t.is_water(test.x,test.z):
						lateral += 1
				max_delta = maxf(max_delta,absf(t.height_at(p.x,p.z)-b.deck_y))
		var end := center+orient*Vector3(0,0,sign_z*b.half_len)
		print("A2 path ",sign_z ," blocked ",blocked," lateral ",lateral," max delta ",max_delta," end ",t.height_at(end.x,end.z)-b.deck_y," ground ",t.height_at(end.x,end.z)-t.deck_dip(end.x,end.z)-b.deck_y)
		failed = failed or blocked>0 or lateral>0


func validate(mesh: Mesh, label: String, width: float) -> void:
	var triangles := 0
	var vertices := 0
	var bad := 0
	for s: int in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		triangles += idx.size()/3
		vertices += v.size()
		if width<=0:
			continue
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var tangents: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
		for i: int in v.size():
			var axis := Vector3(tangents[i*4],tangents[i*4+1],tangents[i*4+2])
			if not axis.is_normalized() or not uv[i].is_finite() or absf(normals[i].dot(axis))>.005:
				bad += 1
			if v[i].y>.02 and absf(v[i].x)<width*.5:
				bad += 1
		for j: int in range(0,idx.size(),3):
			for k: int in 3:
				var u := idx[j+k]
				var w := idx[j+(k+1)%3]
				if absf(uv[u].distance_to(uv[w])*2-v[u].distance_to(v[w]))>.001:
					bad += 1
	print("A2 ",label," tri ",triangles," vertices ",vertices," surfaces ",mesh.get_surface_count()," invalid ",bad," box ",mesh.get_aabb())
	failed = failed or bad>0


func add_rocks(reach: WorldView) -> void:
	var scene: Node = (load(BANK+"c3_lod0.glb") as PackedScene).instantiate()
	var rock := ArtAssets._find(scene)
	var mat: ShaderMaterial = ArtDirector.pbr_mat("rock").duplicate()
	for key: String in ["albedo","normal","orm"]:
		mat.set_shader_parameter(key+"_tex",load(BANK+"c3_"+key+".png"))
	for offset: Vector3 in [Vector3(2.9,0,3.2),Vector3(-3.5,0,-3.3),Vector3(3.65,0,-2.65),Vector3(-2.8,0,2.63)]:
		var mi := MeshInstance3D.new()
		mi.mesh = rock.mesh
		mi.material_override = mat
		mi.scale = Vector3.ONE*(.68 if offset.z>0 else .52)
		mi.rotation.y = offset.x
		var p := center+orient*offset
		p.y = gen.terrain.height_grid(p.x,p.z)-.16
		mi.position = p
		reach.add_child(mi)
	scene.free()


func settle(count: int) -> void:
	for j: int in count:
		await RenderingServer.frame_post_draw


func capture(stem: String, ids: Array) -> void:
	var sheet := Image.new()
	for i: int in ids.size():
		var mi := models[ids[i]]
		mi.show()
		await settle(9)
		var img := get_viewport().get_texture().get_image()
		if img.save_png(folder.path_join(stem+str(i)+".png"))!=OK:
			failed = true
		var size := img.get_size()
		if i==0:
			sheet = Image.create_empty(size.x*ids.size(),size.y,false,img.get_format())
		sheet.blit_rect(img,Rect2i(Vector2i.ZERO,size),Vector2i(size.x*i,0))
		mi.hide()
	if ids.size()>1 and sheet.save_png(folder.path_join(stem+".png"))!=OK:
		failed = true


func performance() -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	for i: int in [-1,0,1,2,3,4,4,3,2,1,0,-1]:
		if i>=0:
			models[i].show()
		await settle(15)
		var times: Array[float] = []
		for j: int in 45:
			await settle(1)
			times.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		times.sort()
		print("A2 bench ",i," calls ",get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," shadow ",get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," total ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," median ",times[22])
		if i>=0:
			models[i].hide()
