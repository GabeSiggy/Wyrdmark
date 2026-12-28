extends Node

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	await get_tree().create_timer(0.3).timeout
	if get_tree().current_scene.scene_file_path != Game.RUNEWICK:
		get_tree().change_scene_to_file(Game.RUNEWICK)
		await get_tree().scene_changed
		await get_tree().create_timer(0.3).timeout
	var level := get_tree().current_scene
	var visits := level.get_node("ArrivalPreviews")
	var home := get_viewport().get_camera_3d()
	for i in 4:
		var event := InputEventKey.new()
		event.pressed = true
		event.keycode = KEY_F6 + i
		visits._input(event)
		if not visits.tour or get_viewport().get_camera_3d() == home:
			get_tree().quit(1)
			return
		for j in 13:
			visits._process(1.0)
		if i % 2:
			event.keycode = KEY_ESCAPE
			visits._input(event)
		else:
			visits._process(1.1)
		await get_tree().process_frame
		if visits.tour or get_viewport().get_camera_3d() != home or not level.player.is_physics_processing() or not level.player.action_camera:
			get_tree().quit(2)
			return
		print("PASS Hawmoor arrival ", i)
	get_tree().quit()
