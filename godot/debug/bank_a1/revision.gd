extends Node3D
## Revision. Isolated A1 inspection. Arguments after -- are the absolute output directory.

const DIR := "res://debug/bank_a1/"
var folder: String
var camera := IsoCamera.new()
var clock := DayNight.new()
var rocks: Array[MeshInstance3D] = []


var ground: MeshInstance3D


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
	ground = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80,80)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#252424")
	mat.roughness = 0.97
	ground.material_override = mat
	add_child(ground)
	var shared := ArtDirector.pbr_mat("rock")
	var clay := StandardMaterial3D.new()
	clay.albedo_color = Color("#514e4b")
	clay.roughness = 1
	var materials: Array[Material] = [shared,shared,surface(shared,"bank"),clay,clay,clay]
	var full := surface(shared,"c3")
	materials.append_array([full,full,full,surface(shared,"half")])
	var ids := ["rock_boulder","bank_a","bank_b","c1","c2","c3","c3_lod0","c3_lod1","c3_lod2","c3_lod0"]
	for name_id: String in ids:
		var path: String = ArtAssets.path(name_id) if name_id == "rock_boulder" else DIR+name_id+".glb"
		var root: Node = (load(path) as PackedScene).instantiate()
		var src := ArtAssets._find(root)
		var m := src.mesh
		var arr := m.surface_get_arrays(0)
		print("A1 ",name_id," surfaces ",m.get_surface_count()," material ",m.surface_get_material(0).resource_name," aabb ",m.get_aabb()," xf ",src.transform," V/N/T/UV/tri ",[arr[0].size(),arr[1].size(),arr[2].size()/4,arr[4].size(),arr[12].size()/3])
		var rock := MeshInstance3D.new()
		rock.mesh = m
		rock.lod_bias = 128.0
		rock.material_override = materials[rocks.size()]
		add_child(rock)
		rock.transform = src.transform
		if rocks.is_empty():
			var box := rock.transform * m.get_aabb()
			var scale_factor := 2.436/maxf(box.size.x,box.size.z)
			rock.transform = rock.transform.scaled(Vector3.ONE*scale_factor)
			box = rock.transform * m.get_aabb()
			rock.position -= Vector3(box.get_center().x,box.position.y+0.15,box.get_center().z)
		rock.transform = rock.transform.rotated(Vector3.UP,1.19)
		rock.visible = false
		rocks.append(rock)
		root.free()
	await pose(0.0,0.245)
	await strip([0,1,2],"original")
	await strip([2,6],"before")
	await strip([6,7,8],"levels")
	await strip([9,6],"quality")
	await strip([3,4,5],"neutral")
	for index: int in 3:
		await pose([1.57,3.14,4.71][index],0.245)
		await strip([3,4,5],"clay"+str(index))
		await strip([6],"view"+str(index))
	await angles()
	await pose(0.0,1.0)
	await strip([3,4,5],"clay_game",380)
	await strip([0,1,2,6],"game",380)
	await strip([9,6],"game_quality",380)
	await strip([6,7,8],"game_levels",380)
	for i: int in 12:
		await pose(0.0,[.38,.46,.54,.60,.60,.66,.73,.82,.82,.88,.94,1.0][i])
		await strip([6+i/4],"frame"+str(i),600)
	nature()
	for hour: float in [12.0,18.5]:
		DayNight.hour = hour
		clock.apply_now(true)
		var label := "day" if hour == 12.0 else "dusk"
		await pose(0.0,0.245)
		await strip([2,6],label)
		await pose(0.0,1.0)
		await strip([6],label+"_game")
	print("A1 FINISHED")
	get_tree().quit()


func angles() -> void:
	var sheet := Image.new()
	for i: int in 3:
		var img := Image.load_from_file(folder.path_join("view"+str(i)+".png"))
		if i == 0:
			sheet = Image.create_empty(2700,900,false,img.get_format())
		sheet.blit_rect(img,Rect2i(0,0,900,900),Vector2i(i*900,0))
	save(sheet,"angles")


func surface(shared: ShaderMaterial, prefix: String) -> ShaderMaterial:
	var result: ShaderMaterial = shared.duplicate()
	var total := 0
	for key: String in ["albedo","normal","orm"]:
		var tex: Texture2D = load(DIR+prefix+"_"+key+".png")
		total += tex.get_image().get_data_size()
		print("A1 ",prefix,key,tex.get_size()," format ",tex.get_image().get_format())
		result.set_shader_parameter(key+"_tex",tex)
	print("A1 bytes ",prefix," ",total)
	return result


func pose(angle: float, zoom: float) -> void:
	camera.debug_zoom = zoom
	camera.follow(Vector3(0,0.53,0))
	for rock in rocks:
		rock.rotation.y = angle
	await settle(12)


func strip(indices: Array, stem: String, width: int = 900) -> void:
	var sheet := Image.new()
	for i: int in indices.size():
		var rock := rocks[indices[i]]
		rock.show()
		await settle(5)
		var img := get_viewport().get_texture().get_image()
		save(img,stem+"_"+str(i))
		if i == 0:
			sheet = Image.create_empty(width*indices.size(),width,false,img.get_format())
		sheet.blit_rect(img,Rect2i((img.get_width()-width)/2,(img.get_height()-width)/2,width,width),Vector2i(i*width,0))
		rock.hide()
	save(sheet,stem)


func nature() -> void:
	var soil := ShaderMaterial.new()
	soil.shader = Shader.new()
	soil.shader.code = """shader_type spatial;
	uniform sampler2DArray layers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
	varying vec2 p;
	void vertex(){p=VERTEX.xz;}
	void fragment(){
		vec4 dirt=texture(layers,vec3(p/4.8,0.));
		vec4 gravel=texture(layers,vec3(p/3.5,7.));
		vec4 green=texture(layers,vec3(p/3.8,3.));
		vec4 base=mix(dirt,gravel,smoothstep(.004,.075,gravel.r)*.74);
		base=mix(base,green,smoothstep(.007,.082,dirt.g)*.78);
		ALBEDO=base.rgb*.62;
		ROUGHNESS=base.a;
	}"""
	soil.set_shader_parameter("layers",load("res://assets/materials/biomes/temperate_alb.webp"))
	ground.material_override = soil
	var rng := RandomNumberGenerator.new()
	rng.seed = 320304
	var cards: Array[StandardMaterial3D] = []
	for cell: int in [0,1,3,4,6]:
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load("res://assets/terrain/cover_atlas.png")
		mat.uv1_scale = Vector3(.245,.49,1)
		mat.uv1_offset = Vector3(.0025+.25*(cell%4),.005+.5*(cell/4),0)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.23
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		cards.append(mat)
	for i: int in 260:
		var pos := Vector3(rng.randf_range(-4,4),0,rng.randf_range(-4,4))
		if pos.length() < 1.0:
			continue
		var card := QuadMesh.new()
		card.size = Vector2(.35,.31)*rng.randf_range(.7,1.3)
		for side: int in 2:
			var tuft := MeshInstance3D.new()
			tuft.mesh = card
			tuft.material_override = cards[i%cards.size()]
			tuft.extra_cull_margin = 1.0
			tuft.rotation.y = i+side*PI*.5
			tuft.position = pos+Vector3.UP*card.size.y*.46
			add_child(tuft)


func save(im: Image, stem: String) -> void:
	if im.save_png(folder.path_join(stem+".png")) != OK:
		push_error("A1 write failure")
		get_tree().quit(2)


func settle(frames: int) -> void:
	for j: int in frames:
		await RenderingServer.frame_post_draw
