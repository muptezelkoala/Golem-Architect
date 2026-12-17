extends Node3D
## Isolated A1 inspection. Arguments after -- are the absolute output directory.

const DIR := "res://debug/bank_a1/"
var folder: String
var camera := IsoCamera.new()
var clock := DayNight.new()
var rocks: Array[MeshInstance3D] = []


func _ready() -> void:
	if OS.get_cmdline_user_args().size() != 1:
		get_tree().quit(2)
		return
	folder = OS.get_cmdline_user_args()[0]
	var art := ArtDirector.new()
	add_child(art)
	art.setup(1)
	add_child(camera)
	add_child(clock)
	DayNight.hour = 12.0
	DayNight.time_scale = 0.0
	clock.setup(art, null, null, camera, null)
	clock.set_process(false)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80,80)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#252424")
	mat.roughness = 0.97
	ground.material_override = mat
	add_child(ground)
	var shared := ArtDirector.pbr_mat("rock")
	var unique: ShaderMaterial = shared.duplicate()
	for key: String in ["albedo","normal","orm"]:
		var tex: Texture2D = load(DIR+"bank_"+key+".png")
		print("A1 ",key," shared ",shared.get_shader_parameter(key+"_tex").get_size()," custom ",tex.get_size())
		var original: Texture2D = shared.get_shader_parameter(key+"_tex")
		print("A1 bytes ",key," ",original.get_image().get_data_size()," ",tex.get_image().get_data_size())
		unique.set_shader_parameter(key+"_tex",tex)
	for name_id: String in ["rock_boulder","bank_a","bank_b","lod1","lod2"]:
		var path: String = ArtAssets.path(name_id) if name_id == "rock_boulder" else DIR+name_id+".glb"
		var root: Node = (load(path) as PackedScene).instantiate()
		var src := ArtAssets._find(root)
		var m := src.mesh
		var arr := m.surface_get_arrays(0)
		print("A1 ",name_id," surfaces ",m.get_surface_count()," material ",m.surface_get_material(0).resource_name," aabb ",m.get_aabb()," xf ",src.transform," V/N/T/UV/tri ",[arr[0].size(),arr[1].size(),arr[2].size()/4,arr[4].size(),arr[12].size()/3])
		var rock := MeshInstance3D.new()
		rock.mesh = m
		rock.lod_bias = 128.0
		rock.material_override = unique if name_id=="bank_b" else shared
		add_child(rock)
		rock.transform = src.transform
		if rocks.is_empty():
			var box := rock.transform * m.get_aabb()
			var scale_factor := 2.42/maxf(box.size.x,box.size.z)
			rock.transform = rock.transform.scaled(Vector3.ONE*scale_factor)
			box = rock.transform * m.get_aabb()
			rock.position -= Vector3(box.get_center().x,box.position.y+0.15,box.get_center().z)
		rock.transform = rock.transform.rotated(Vector3.UP,1.19)
		rock.visible = false
		rocks.append(rock)
		root.free()
	for time: String in ["day","dusk","night"]:
		DayNight.hour = {"day":12.0,"dusk":18.5,"night":23.0}[time]
		clock.apply_now(true)
		for distance: String in ["close","game"]:
			camera.debug_zoom = 0.245 if distance=="close" else 1.0
			camera.follow(Vector3(0,0.53,0))
			await settle(16)
			var strip := Image.new()
			for i: int in 3:
				rocks[i].show()
				await settle(6)
				var im := get_viewport().get_texture().get_image()
				var stem := time+"_"+distance
				save(im,stem+str(i))
				var w := im.get_height()
				if i==0:
					strip = Image.create_empty(w*3,w,false,im.get_format())
				strip.blit_rect(im,Rect2i((im.get_width()-w)/2,0,w,w),Vector2i(i*w,0))
				rocks[i].hide()
			save(strip,time+"_"+distance)
	DayNight.hour = 12.0
	clock.apply_now(true)
	camera.debug_zoom = 0.245
	camera.follow(Vector3(0,0.53,0))
	rocks[2].show()
	await settle(16)
	for i: int in 3:
		rocks[2].rotation.y = [1.57,3.14,4.71][i]
		await settle(5)
		save(get_viewport().get_texture().get_image(),"side"+str(i))
	rocks[2].rotation.y = 1.19
	unique.set_shader_parameter("use_normal",false)
	await settle(4)
	save(get_viewport().get_texture().get_image(),"no_normal")
	unique.set_shader_parameter("use_normal",true)
	var orm: Texture2D = unique.get_shader_parameter("orm_tex")
	var img := orm.get_image()
	if img.is_compressed() and img.decompress() != OK:
		get_tree().quit(2)
		return
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGBA8)
	var pixels := img.get_data()
	for offset: int in range(0,pixels.size(),4):
		pixels[offset] = 255
	img.set_data(img.get_width(),img.get_height(),false,Image.FORMAT_RGBA8,pixels)
	img.generate_mipmaps()
	unique.set_shader_parameter("orm_tex",ImageTexture.create_from_image(img))
	await settle(5)
	save(get_viewport().get_texture().get_image(),"no_ao")
	unique.set_shader_parameter("orm_tex",orm)
	rocks[2].hide()
	for i: int in [1,3,4]:
		rocks[i].show()
		await settle(5)
		save(get_viewport().get_texture().get_image(),"level"+str(i))
		rocks[i].hide()
	await benchmark()
	print("A1 FINISHED")
	get_tree().quit()


func save(im: Image, stem: String) -> void:
	if im.save_png(folder.path_join(stem+".png")) != OK:
		push_error("A1 write failure")
		get_tree().quit(2)


func settle(frames: int) -> void:
	for j: int in frames:
		await RenderingServer.frame_post_draw


func benchmark() -> void:
	camera.debug_zoom = 1.0
	camera.follow(Vector3(0,0.53,0))
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	var batch := MultiMeshInstance3D.new()
	add_child(batch)
	batch.lod_bias = 128.0
	for i: int in [0,1,2,2,1,0]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = rocks[i].mesh
		mm.instance_count = 25
		for j: int in 25:
			mm.set_instance_transform(j,rocks[i].transform.translated(Vector3(j%5-2,0,j/5-2)*2.55))
		batch.multimesh = mm
		batch.material_override = rocks[i].material_override
		await settle(16)
		var samples: Array[float] = []
		for frame: int in 60:
			await settle(1)
			samples.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		samples.sort()
		print("A1 median viewport GPU ms ",i," ",samples[30])
