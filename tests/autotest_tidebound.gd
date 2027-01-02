extends Node3D
## Inspect both in-game models in motion and check per-slot wardrobe overrides.
func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var world := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("182233")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("b5c5dd")
	e.ambient_light_energy = 1.0
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.glow_enabled = true
	world.environment = e
	add_child(world)
	for l in [[Vector3(-34,155,0),3.0,Color("ffe6c9")],[Vector3(-25,-45,0),2.4,Color("9bdfff")]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = l[0]
		lamp.light_energy = l[1]
		lamp.light_color = l[2]
		lamp.shadow_enabled = true
		add_child(lamp)
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	camera.fov = 31
	var heroes: Array[ClassModel] = []
	for id: StringName in [&"wreck_captain",&"grief_binder"]:
		var look := Game.class_look(id)
		var bare := look.duplicate()
		bare.merge({"head":&"bare","outfit":&"bare","weapon":&"wreck_cleaver" if id == &"wreck_captain" else &"witchbone_staff"},true)
		var stripped := ClassModel.new().build(id, bare)
		add_child(stripped)
		for part in ["SaltTricorn","OfficerRapier","OfficerPistol","ReefGuard","OracleMask","CardHalo","MourningMantle"]:
			if stripped.find_child(part,true,false):
				get_tree().quit(1)
				return
		stripped.free()
		var hero := ClassModel.new().build(id,look)
		var body := CharacterBody3D.new()
		add_child(body)
		hero.host = body
		body.add_child(hero)
		body.position.x = 1.08 if heroes.is_empty() else -1.08
		heroes.append(hero)
		var plinth := Sculpt.new()
		plinth.cyl(1.02,1.0,0.13,body.position + Vector3.DOWN*0.135,Color(0.14,0.19,0.24),32)
		plinth.commit(self)
	for shot in [
		["Pair", Vector3(0,1.3,-4.8),Vector3(0,1.1,0)],
		["Captain",Vector3(1.68,1.67,-1.96),Vector3(1.08,1.5,0)],
		["Binder",Vector3(-1.58,1.67,-2.15),Vector3(-1.08,1.56,0)],
		["Back",Vector3(0,2.4,4.8),Vector3(0,1.1,0)],
		["Side",Vector3(3.7,1.55,-4.7),Vector3(0,1.0,0)],
	]:
		camera.position = shot[1]
		camera.look_at(shot[2])
		for frame in 6:
			await get_tree().process_frame
		if "--portraits" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			if get_viewport().get_texture().get_image().save_jpg("/tmp/portraits/%s.jpg" % shot[0],0.97) != OK:
				get_tree().quit(1)
				return
	var captain := heroes[0]
	var plate := captain.find_child("ReefGuard",true,false) as MeshInstance3D
	var shoulder := plate.get_parent() as BoneAttachment3D
	var resting := shoulder.basis.orthonormalized().get_rotation_quaternion()
	var pose := captain.current_pose
	captain.play_action(&"offhand_shot")
	await get_tree().create_timer(.34).timeout
	var raised := shoulder.basis.orthonormalized().get_rotation_quaternion()
	if resting.angle_to(raised)<.2 or captain.current_pose!=pose:
		push_error("Offhand plate must lift independently of the rapier")
		get_tree().quit(1)
		return
	print("ok  inspected both costumes and offhand shoulder lift")
	get_tree().quit()
