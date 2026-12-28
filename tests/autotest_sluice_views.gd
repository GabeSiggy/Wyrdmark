extends Node

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	await get_tree().create_timer(0.35).timeout
	var scene := get_tree().current_scene
	var room := scene.room as SenanRoom
	var growth := room.get_node("SluiceWeathering") as Node3D
	var triangles := 0
	for mi in growth.find_children("*", "MeshInstance3D", true, false):
		triangles += mi.mesh.get_faces().size() / 3
	var walls: Dictionary[MeshInstance3D, Vector4] = {}
	for mi in room.find_children("*", "MeshInstance3D", true, false):
		if mi.material_override is ShaderMaterial and mi.material_override.shader == Sculpt.WALL:
			if mi.get_instance_shader_parameter(&"sluice_fault") is Vector4 and mi.get_instance_shader_parameter(&"sluice_fault").w > 0:
				walls[mi as MeshInstance3D] = mi.get_instance_shader_parameter(&"sluice_fault")
	print("Weathered panels ", walls.size(), " growth triangles ", triangles)
	if walls.size() < 24 or triangles < 1000 or triangles > 30000 or not growth.find_children("*", "CollisionObject3D", true, false).is_empty():
		get_tree().quit(1)
		return
	for enabled: bool in [false, true]:
		for wall in walls:
			var fault: Vector4 = walls[wall] if enabled else Vector4.ZERO
			wall.set_instance_shader_parameter(&"sluice_fault", fault)
			if wall.get_instance_shader_parameter(&"sluice_fault") != fault:
				get_tree().quit(1)
				return
	if "--capture-views" not in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	scene.player.hide()
	scene.player.set_physics_process(false)
	for hud in scene.find_children("*", "CanvasLayer", true, false):
		hud.hide()
	var camera := Camera3D.new()
	scene.add_child(camera)
	camera.make_current()
	camera.fov = 68
	var boss := room.boss as Senan
	boss.set_physics_process(false)
	for view in [
		["01-original", Vector3(0, 4, 16), Vector3(0, 6, -10)],
		["02-entry", Vector3(0, 4, 16), Vector3(0, 6, -10)],
		["03-gallery", Vector3(13, 5, -6), Vector3(-8, 6, -9)],
		["04-outfall", Vector3(8, 5, -10), Vector3(12, 7, -17)],
		["05-stairs", Vector3(3, 2, 10), Vector3(15, 5, -5)],
		["06-gate", Vector3(-10, 5, -4), Vector3(0, 5, 18)],
		["07-west", Vector3(-10, 3, 6), Vector3(-22, 6, 1)],
		["08-swapped", Vector3(-9, 3, 13), Vector3(0, 6, -12)],
	]:
		growth.visible = view[0] != "01-original"
		if view[0] in ["01-original", "02-entry"]:
			for wall in walls:
				wall.set_instance_shader_parameter(&"sluice_fault", walls[wall] if growth.visible else Vector4.ZERO)
		if view[0] == "08-swapped":
			boss._set_wet(0, false, 0.05)
			boss._set_wet(1, true, 0.05)
		camera.position = view[1]
		camera.look_at(view[2])
		for frame in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print("Capturing ", view[0])
		var shot := get_viewport().get_texture().get_image()
		if shot.save_jpg("/tmp/sluice-views/%s.jpg" % view[0], 0.96) != OK:
			get_tree().quit(1)
			return
	get_tree().quit()
