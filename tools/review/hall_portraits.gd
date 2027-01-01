extends Node3D
## Great Sluice trial lighting and room, no studio lights or combat.
func _ready() -> void:
	seed(52)
	Scenery.stage(self, Scenery.mood("saltgrave_cove"))
	var room := SenanRoom.new()
	room.trial = true
	add_child(room)
	room.build()
	room.process_mode = Node.PROCESS_MODE_DISABLED
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = 32
	var models: Array[ClassModel] = []
	for hero: StringName in [&"barrow_knight",&"wreck_captain",&"stormcaller",&"ogham_seer"]:
		var look := CharacterLook.new().model_look(hero,Game.base_class_look(hero),Cosmetics.options,Cosmetics.catalog)
		var model := ClassModel.new().build(hero,look)
		model.head_look.active = false
		add_child(model)
		model.position = Vector3((models.size()-1.5)*1.12,0,7)
		model.rotation_degrees.y = 188
		models.append(model)
	for frame in 32:
		await get_tree().process_frame
	for model in models:
		model.process_mode = Node.PROCESS_MODE_DISABLED
	for view in 6:
		camera.position = Vector3(0,1.58,15 if view==0 else 11.75)
		if view>=2:
			var m := models[view-2]
			var head := m.skeleton.get_bone_global_pose(m.skeleton.find_bone("head"))
			camera.position = m.skeleton.to_global(head.origin)+Vector3(0,0,.76)
		for n in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if get_viewport().get_texture().get_image().save_png("res://.godot/hall-%d.png"%view)!=OK:
			get_tree().quit(1)
			return
	if "--motion" in OS.get_cmdline_user_args():
		var target := Node3D.new()
		add_child(target)
		DirAccess.make_dir_recursive_absolute("res://.godot/hall-turn")
		var captain := "--captain" in OS.get_cmdline_user_args()
		for k in ([1] if captain else [2,3]):
			var m := models[int(k)]
			m.process_mode = Node.PROCESS_MODE_INHERIT
			m.head_look.active = true
			m.watching = target
			m._face.timer = .99
			camera.position = m.skeleton.to_global(m.skeleton.get_bone_global_pose(m.skeleton.find_bone("head")).origin)+(Vector3(0,-.12,1.39) if captain else Vector3(0,0,1.02))
			for frame in 150:
				target.position = m.position+Vector3(2.9 if frame>=30 and frame<105 else -.6,.33,3.)
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("res://.godot/hall-turn/captain-%04d.jpg"%frame if captain else "res://.godot/hall-turn/%04d.jpg"%((k-2)*150+frame),.96)
	get_tree().quit()
