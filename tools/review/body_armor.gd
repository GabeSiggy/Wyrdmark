extends Node3D
## Fixed camera for comparing the same four Wardrobe defaults under matched light.
func _ready() -> void:
	if DisplayServer.get_name()=="headless":
		get_tree().quit(1)
		return
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = 32
	var env := Environment.new()
	camera.environment = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("24292e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bccbde")
	env.ambient_light_energy = .57
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-38,-37,0)
	sun.light_color = Color("ffe4c7")
	sun.light_energy = 2.1
	sun.shadow_enabled = true
	var models: Array[ClassModel] = []
	for hero: StringName in [&"barrow_knight",&"wreck_captain",&"stormcaller",&"ogham_seer"]:
		var look := CharacterLook.new().model_look(hero,Game.base_class_look(hero),Cosmetics.options,Cosmetics.catalog)
		var model := ClassModel.new().build(hero,look)
		model.head_look.active = false
		add_child(model)
		model.position.x = (models.size()-1.5)*1.06
		model.rotation_degrees.y = 193
		models.append(model)
	await get_tree().create_timer(.5).timeout
	if "--officer" in OS.get_cmdline_user_args():
		await _officer(models,camera)
		get_tree().quit()
		return
	for model in models:
		model.process_mode = Node.PROCESS_MODE_DISABLED
	for view in 4:
		camera.position = Vector3(0,.98,7.1 if view==0 else 4.45)
		if view>=2:
			camera.position = Vector3(-1.06 if view==2 else 1.06,1.25,2.28)
		for i in 4:
			models[i].visible = view<2 or (i<2)==(view==2)
		for n in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://.godot/body-%d.png"%view)
	if "--captain" in OS.get_cmdline_user_args():
		var captain := models[1]
		for model in models:
			model.visible = model==captain
		camera.position = captain.skeleton.to_global(captain.skeleton.get_bone_global_pose(captain.skeleton.find_bone("head")).origin)+Vector3(0,.014,1.46)
		for angle in [0,-42,55,140]:
			captain.rotation_degrees.y = 180+angle
			for n in 5:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://.godot/captain-face-%d.png"%angle)
	if "--turntable" in OS.get_cmdline_user_args():
		var knight_only := "--knight-only" in OS.get_cmdline_user_args()
		var moving := "--motion" in OS.get_cmdline_user_args()
		camera.position = Vector3(models[0].position.x,1.43,1.92) if knight_only else Vector3(0,1.03,4.94)
		DirAccess.make_dir_recursive_absolute("res://.godot/body-turn")
		for model in models:
			model.visible = not knight_only or model==models[0]
			if moving:
				model.process_mode = Node.PROCESS_MODE_INHERIT
				model.host = CharacterBody3D.new()
				add_child(model.host)
		for frame in 300:
			for model in models:
				model.rotation_degrees.y = 193+frame*1.2
				if moving:
					(model.host as CharacterBody3D).velocity = -model.global_basis.z.normalized()*3.5 if frame>=20 and frame<235 else Vector3.ZERO
					if frame==65 or frame==240:
						model.play_action(&"swing_a" if model.player_class==&"barrow_knight" else &"hurl")
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("res://.godot/body-turn/%04d.jpg"%frame,.95)
	get_tree().quit()

func _officer(models: Array[ClassModel],camera: Camera3D) -> void:
	var m := models[1]
	for other in models:
		other.visible = other==m
	m.position = Vector3.ZERO
	m.host = CharacterBody3D.new()
	add_child(m.host)
	m.officer.draw_time = 0.
	m._fidget_in = 999.
	var movie := "--movie" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute("res://.godot/officer")
	for frame in 660:
		var turn := smoothstep(84.,296.,frame)
		m.rotation_degrees.y = 193.+360.*turn+smoothstep(302.,344.,frame)*27.
		var close := smoothstep(52.,104.,frame)*(1.-smoothstep(116.,156.,frame))
		camera.position = Vector3(0,1.08,4.48).lerp(Vector3(0,1.61,2.32),close)
		if frame in [345,525]: m.play_action(&"offhand_shot")
		if frame==430: m.play_action(&"swing_a")
		if frame==480: m.play_action(&"swing_b")
		if frame==575: m.play_action(&"swing_c")
		if frame==301: (m.host as CharacterBody3D).velocity = Vector3(0,0,3.6)
		if frame==340: (m.host as CharacterBody3D).velocity = Vector3.ZERO
		await get_tree().process_frame
		if movie or frame in [3,40,125,180,282,353,362,372,405,445,490,594]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("res://.godot/officer/%04d.jpg"%frame,.97)
